# Palta PC Remoto Tecnico - instalador de la version para los tecnicos de Palta PC
# Uso (PowerShell):
#   irm https://github.com/paltadev/rustdesk/releases/latest/download/instalar-tecnico.ps1 | iex
#
# Es el mismo programa que instalan los clientes. Lo unico que cambia es un archivo marca, que habilita
# conectarse a otras PC y la libreta. Las actualizaciones no lo tocan.
# Para volver a la version de cliente: borrar C:\ProgramData\PaltaPC-Remoto\tecnico y reiniciar la PC.
#
# Solo ASCII a proposito, igual que instalar.ps1. Las letras con tilde salen de [char].

& {
    $ErrorActionPreference = 'Stop'
    $ProgressPreference = 'SilentlyContinue'
    $BASE    = 'https://github.com/paltadev/rustdesk/releases/latest/download'
    $COMANDO = "irm $BASE/instalar-tecnico.ps1 | iex"
    $a = [char]0xE1; $e = [char]0xE9; $i = [char]0xED; $o = [char]0xF3

    $yo = [Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()
    if (-not $yo.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
        Write-Host "  > Windows va a pedir permiso para instalar. Toc${a} ""S${i}""." -ForegroundColor Cyan
        try {
            Start-Process powershell.exe -Verb RunAs -ArgumentList @(
                '-NoProfile', '-ExecutionPolicy', 'Bypass', '-NoExit', '-Command', $COMANDO)
        } catch {
            Write-Host "  No se dieron los permisos. Volv${e} a pegar el comando y toc${a} ""S${i}""." -ForegroundColor Red
        }
        return
    }

    # GitHub exige TLS 1.2; Windows 10 viejos usan TLS 1.0 por defecto.
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor 3072

    # Primero la descarga: si falla, la PC queda como estaba.
    $instalar = Invoke-RestMethod "$BASE/instalar.ps1"

    # La marca va antes de instalar, asi el programa ya arranca en modo tecnico.
    $carpeta = Join-Path $env:ProgramData 'PaltaPC-Remoto'
    New-Item -ItemType Directory -Force -Path $carpeta | Out-Null
    New-Item -ItemType File -Force -Path (Join-Path $carpeta 'tecnico') | Out-Null
    Write-Host "  > Versi${o}n para t${e}cnicos." -ForegroundColor Cyan

    Invoke-Expression $instalar
}
