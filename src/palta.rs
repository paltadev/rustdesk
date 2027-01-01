//! Palta PC Remoto: lo propio que no existe en RustDesk.
//!
//! El mismo programa tiene dos modos. El de cliente es el de fábrica: solo recibe conexiones.
//! El de técnico se prende con un archivo que deja su instalador (palta/instalar-tecnico.ps1 en Windows;
//! a mano en Linux) y habilita conectarse a otras PC. El archivo vive fuera de la carpeta del programa
//! para que las actualizaciones no lo borren.

use crate::server::ServerPtr;
use base::config::keys;
use hbb_common::{allow_err, config, log};
use std::{path::PathBuf, sync::Mutex, time::Instant};

/// Versión de Palta PC, la que se compara para actualizar. Es la de RustDesk con el último número por diez
/// (1.5.5 -> 1.5.50, 1.5.51...), así una versión propia siempre es mayor que la anterior aunque la base no cambie.
/// Tiene que coincidir con la etiqueta (v1.5.51): palta/publicar.sh lo controla antes de publicar.
pub const VERSION: &str = "1.5.51";
pub const GITHUB_OWNER: &str = "paltadev";
pub const LATEST_RELEASE_URL: &str = "https://github.com/paltadev/rustdesk/releases/latest";
/// Comienzo del nombre del archivo que baja la actualización automática.
#[cfg(windows)]
pub const ARCHIVO_ACTUALIZACION: &str = "PaltaPC-Remoto-";

/// Con la ventana abierta, el cliente puede estar por dictarnos la contraseña: no se actualiza en ese rato.
const ESPERA_CON_VENTANA: std::time::Duration = std::time::Duration::from_secs(60 * 60);

/// El nombre que ve el cliente cuando se conecta el técnico. Se cambia en los ajustes.
pub const OPCION_NOMBRE: &str = "palta-nombre";

fn marca_tecnico() -> Option<PathBuf> {
    #[cfg(windows)]
    return std::env::var_os("ProgramData")
        .map(|dir| PathBuf::from(dir).join("PaltaPC-Remoto").join("tecnico"));
    #[cfg(not(windows))]
    return Some(PathBuf::from("/etc/paltapc-remoto/tecnico"));
}

pub fn es_tecnico() -> bool {
    marca_tecnico().map_or(false, |marca| marca.is_file())
}

/// Se llama al arrancar cada proceso, antes de leer cualquier opción.
pub fn ajustes_de_fabrica() {
    if !es_tecnico() {
        config::HARD_SETTINGS
            .write()
            .unwrap()
            .insert("conn-type".to_owned(), "incoming".to_owned());
    }
    config::DEFAULT_SETTINGS.write().unwrap().insert(
        keys::OPTION_ALLOW_NUMERNIC_ONE_TIME_PASSWORD.to_owned(),
        "Y".to_owned(),
    );
    config::OVERWRITE_SETTINGS
        .write()
        .unwrap()
        .insert(keys::OPTION_ALLOW_AUTO_UPDATE.to_owned(), "Y".to_owned());
    // Las pantallas propias son claras: por defecto, el resto del programa también.
    // Y están en castellano: las ventanas originales también, aunque el sistema esté en otro idioma.
    config::DEFAULT_LOCAL_SETTINGS.write().unwrap().extend([
        ("theme".to_owned(), "light".to_owned()),
        (keys::OPTION_LANGUAGE.to_owned(), "es".to_owned()),
        (OPCION_NOMBRE.to_owned(), "Pedro - Palta PC".to_owned()),
    ]);
}

static SERVIDOR: Mutex<Option<ServerPtr>> = Mutex::new(None);

/// El proceso que atiende las conexiones guarda acá su lista para poder cortarlas.
pub fn guardar_servidor(servidor: ServerPtr) {
    *SERVIDOR.lock().unwrap() = Some(servidor);
}

static RECORDAR: Mutex<String> = Mutex::new(String::new());

/// Si en «Conectar con…» se pidió recordar la contraseña de este ID. Vale para una sola conexión.
/// La contraseña se guarda recién cuando la otra PC la acepta.
pub fn recordar_clave(id: &str) -> bool {
    std::mem::take(&mut *RECORDAR.lock().unwrap()) == id
}

/// Deja guardada una PC a la que nunca se conectó, para poder tenerla en favoritos.
/// RustDesk borra las que no tienen sistema: hasta la primera conexión, que trae el verdadero, va Windows.
fn agregar_pc(id: &str) {
    let mut pc = config::PeerConfig::load(id);
    if pc.info.platform.is_empty() {
        pc.info.platform = "Windows".to_owned();
        pc.store(id);
    }
}

/// Corta a todos los que estén conectados, como si se apagara el acceso, y sin que reintenten solos.
pub fn cortar_conexiones() {
    if let Some(servidor) = SERVIDOR.lock().unwrap().as_ref() {
        servidor.write().unwrap().close_connections();
    }
}

/// Si ahora conviene instalar una actualización, según hace cuánto arrancó el servicio.
/// Que no haya nadie conectado se controla aparte.
pub fn se_puede_actualizar(servicio_desde: Instant) -> bool {
    servicio_desde.elapsed() >= ESPERA_CON_VENTANA || !ventana_abierta()
}

#[cfg(windows)]
fn ventana_abierta() -> bool {
    let exe = format!("{}.exe", crate::get_app_name());
    !crate::platform::get_pids_of_process_with_args::<_, &str>(&exe, &[]).is_empty()
}

#[cfg(not(windows))]
fn ventana_abierta() -> bool {
    false
}

/// Consultas de la interfaz (`mainGetCommon`).
pub fn leer(clave: &str) -> Option<String> {
    match clave {
        "palta-version" => Some(VERSION.to_owned()),
        // "" = no corresponde: no está instalado o no es Windows.
        "palta-inicio-windows" => {
            #[cfg(windows)]
            return Some(
                crate::platform::windows::arranca_con_windows()
                    .map_or(String::new(), |si| si.to_string()),
            );
            #[cfg(not(windows))]
            return Some(String::new());
        }
        _ => None,
    }
}

/// Órdenes de la interfaz (`mainSetCommon`). Devuelve `true` si la clave era propia.
/// Cada una va en su propio hilo para no trabar la ventana.
pub fn escribir(clave: &str, valor: &str) -> bool {
    match clave {
        "palta-inicio-windows" => {
            let _si = valor == "true";
            #[cfg(windows)]
            std::thread::spawn(move || {
                if let Err(e) = crate::platform::windows::arrancar_con_windows(_si) {
                    log::error!("No se cambió el inicio con Windows: {e:#}");
                }
            });
        }
        "palta-agregar" => agregar_pc(valor),
        "palta-recordar" => *RECORDAR.lock().unwrap() = valor.to_owned(),
        "palta-cortar" => {
            std::thread::spawn(|| {
                allow_err!(crate::ipc::set_config("palta-cortar", "Y".to_owned()));
            });
        }
        // Vuelve a conectarse al servidor sin esperar al próximo reintento.
        "palta-reintentar" => {
            std::thread::spawn(|| {
                allow_err!(crate::ipc::notify_deployed());
            });
        }
        _ => return false,
    }
    true
}
