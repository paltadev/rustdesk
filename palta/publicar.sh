#!/usr/bin/env bash
# Publica un Release ya compilado por GitHub Actions como la versión que bajan los clientes.
# Uso (en la PC, con gh logueado como paltadev):  palta/publicar.sh v1.5.50
#
# Ojo: al marcarlo como «Latest», las PC con Windows que ya tienen la 1.5.50 o posterior se actualizan solas.
#
# 1. Baja el instalador de Windows que dejó el build (rustdesk-<versión de RustDesk>-x86_64.exe).
# 2. Lo sube con dos nombres: PaltaPC-Remoto.exe (fijo, el del comando de instalación, con su .sha256) y
#    PaltaPC-Remoto-<versión>-x86_64.exe (el de la actualización automática, con sus datos firmados).
#    Suben también los dos instaladores: instalar.ps1 (clientes) e instalar-tecnico.ps1.
# 3. Saca el Release de pre-release y lo marca como «Latest».
# Así https://github.com/paltadev/rustdesk/releases/latest/download/... siempre apunta a lo último
# y el comando de los clientes (irm https://paltapc.com/remoto | iex) nunca cambia.
#
# La clave que firma está en ~/.config/paltapc/firma-remoto.seed (va en el backup nocturno). Nunca se sube:
# quien la tenga, y pueda publicar en GitHub, decide qué se instala en las PC de los clientes.
set -euo pipefail

REPO=paltadev/rustdesk
TAG=${1:?Uso: $0 vX.Y.Z}
CLAVE=${PALTA_FIRMA:-$HOME/.config/paltapc/firma-remoto.seed}
AQUI=$(cd "$(dirname "$0")" && pwd)
RAIZ=$(dirname "$AQUI")
FIRMAR="$RAIZ/res/update/generate_update_metadata.py"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
no() { echo "$*: no se publica" >&2; exit 1; }
del_tag() { git -C "$RAIZ" show "$TAG:$1"; }

# La versión y la clave que quedaron adentro del programa compilado son las del código de esa etiqueta.
VERSION=$(del_tag src/palta.rs | sed -n 's/^pub const VERSION: &str = "\(.*\)";$/\1/p')
[ "v$VERSION" = "$TAG" ] || no "La etiqueta es $TAG pero el programa dice ser la «$VERSION» (src/palta.rs)"
BASE_RUSTDESK=$(del_tag .github/workflows/flutter-build.yml | sed -n 's/^  VERSION: "\(.*\)"$/\1/p')
[ -n "$BASE_RUSTDESK" ] || no "No se encontró la versión de RustDesk en flutter-build.yml"
[ -s "$CLAVE" ] || no "Falta la clave de firma ($CLAVE)"
PUBLICA=$(del_tag src/update_metadata.rs | python3 -I -c '
import base64, re, sys
print(base64.b64encode(bytes(map(int, re.findall(r"\d+", re.search(r"public_key: \[(.*?)\]", sys.stdin.read(), re.S)[1])))).decode())')

# Una versión que no es mayor que la publicada no le llegaría a nadie.
ACTUAL=$(gh release view -R "$REPO" --json tagName -q .tagName || true)
[ "$ACTUAL" = "$TAG" ] || [ "$(printf '%s\n' "$ACTUAL" "$TAG" | sort -V | tail -1)" = "$TAG" ] ||
  no "La publicada ($ACTUAL) es más nueva que $TAG"

echo "> Bajando rustdesk-$BASE_RUSTDESK-x86_64.exe de $TAG..."
gh release download "$TAG" -R "$REPO" -p "rustdesk-$BASE_RUSTDESK-x86_64.exe" -D "$TMP"
FIJO=PaltaPC-Remoto.exe
AUTO=PaltaPC-Remoto-$VERSION-x86_64.exe
mv "$TMP/rustdesk-$BASE_RUSTDESK-x86_64.exe" "$TMP/$FIJO"
cp "$TMP/$FIJO" "$TMP/$AUTO"

# Controles mínimos: que sea un ejecutable de Windows y que traiga la marca Palta PC.
[ "$(head -c2 "$TMP/$FIJO")" = MZ ] || no "No es un .exe de Windows"
TAM=$(stat -c %s "$TMP/$FIJO")
[ "$TAM" -gt 10000000 ] || no "El .exe es demasiado chico ($TAM bytes)"
# El paquete lleva adentro el nombre del programa: con otro (v1.5.3 y v1.5.3-1 decían rustdesk.exe) no se instala como PaltaPC-Remoto
LC_ALL=C grep -aqF 'PaltaPC-Remoto.exe' "$TMP/$FIJO" || no "El .exe no trae la marca Palta PC"
for ps in instalar.ps1 instalar-tecnico.ps1; do
  cp "$AQUI/$ps" "$TMP/$ps"
  if LC_ALL=C grep -qP '[^\x00-\x7F]' "$TMP/$ps"; then no "$ps tiene caracteres no ASCII"; fi
done
(cd "$TMP" && sha256sum "$FIJO" > "$FIJO.sha256")

echo "> Firmando la actualización automática..."
DATOS=(--version "$VERSION" --release-id "$TAG" --package-id rustdesk
       --release-base-url "https://github.com/$REPO/releases/download")
RUSTDESK_UPDATE_ED25519_SEED=$(<"$CLAVE") RUSTDESK_UPDATE_ED25519_PUBLIC_KEY=$PUBLICA \
  python3 "$FIRMAR" sign --artifact windows x86_64 exe "$TMP/$AUTO" "${DATOS[@]}" \
  --published-at "$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
  --metadata-out "$TMP/rustdesk-update.json" --signature-out "$TMP/rustdesk-update.json.sig"
RUSTDESK_UPDATE_ED25519_PUBLIC_KEY=$PUBLICA \
  python3 "$FIRMAR" verify --artifact "$TMP/$AUTO" "${DATOS[@]}" \
  --metadata "$TMP/rustdesk-update.json" --signature "$TMP/rustdesk-update.json.sig"

ARCHIVOS=("$FIJO" "$FIJO.sha256" "$AUTO" rustdesk-update.json rustdesk-update.json.sig instalar.ps1 instalar-tecnico.ps1)
echo "> Subiendo ${ARCHIVOS[*]}..."
gh release upload "$TAG" -R "$REPO" --clobber "${ARCHIVOS[@]/#/$TMP/}"

echo "> Marcando $TAG como Latest..."
gh release edit "$TAG" -R "$REPO" --prerelease=false --latest

echo "> Comprobando la descarga pública..."
mkdir "$TMP/bajado"
for f in "${ARCHIVOS[@]}"; do
  curl -fsSL "https://github.com/$REPO/releases/latest/download/$f" -o "$TMP/bajado/$f"
  cmp "$TMP/$f" "$TMP/bajado/$f" || { echo "Lo publicado no coincide con lo que se subió: $f" >&2; exit 1; }
done
echo "OK: latest = $TAG y los ${#ARCHIVOS[@]} archivos coinciden."
