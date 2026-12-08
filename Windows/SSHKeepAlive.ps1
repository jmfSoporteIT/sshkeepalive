#Requires -Version 5.1
<#
  SSH KeepAlive  v1.7.2  (2026-12-08)
  Desarrollado por Juan Manuel Filiberto - https://www.jmf.com.ar - 2026-12-08
  GitHub: https://github.com/jmfSoporteIT/sshkeepalive
  Documentación e historial de versiones: SSHKeepAlive.md

  SSH KeepAlive - Mantiene vivas tus conexiones y túneles SSH.
  Copyright (C) 2026  Juan Manuel Filiberto  <https://www.jmf.com.ar>

  This program is free software: you can redistribute it and/or modify
  it under the terms of the GNU General Public License as published by
  the Free Software Foundation, either version 3 of the License, or
  (at your option) any later version.

  This program is distributed in the hope that it will be useful,
  but WITHOUT ANY WARRANTY; without even the implied warranty of
  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
  GNU General Public License for more details.

  You should have received a copy of the GNU General Public License
  along with this program.  If not, see <https://www.gnu.org/licenses/>.

  Mantiene abiertas tus conexiones SSH (con túneles o sin ellos).
  Keeps your SSH connections (with or without tunnels) alive.

  - Las conexiones se guardan en %APPDATA%\SSHKeepAlive\conexiones.json
  - El usuario y la contraseña se guardan sólo si lo indicás en cada conexión.
  - La contraseña se guarda cifrada con DPAPI (sólo tu usuario de Windows, en esta PC,
    la puede descifrar). Nunca se guarda en texto plano.
  - Idioma: Español / English, desde el menú "Idioma / Language".
#>

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type -AssemblyName System.Security
[System.Windows.Forms.Application]::EnableVisualStyles()
# Evita que PowerShell 5.1 guarde las listas como {"value":[...],"Count":n} en el JSON
Remove-TypeData System.Array -ErrorAction SilentlyContinue

# ---------------------------------------------------------------- Configuración
$AppVersion          = '1.7.2'
$UrlSitio            = 'https://www.jmf.com.ar'
$UrlGitHub           = 'https://github.com/jmfSoporteIT/sshkeepalive'
$UrlLicencia         = 'https://www.gnu.org/licenses/gpl-3.0.html'
$KeepAliveSegundos   = 30      # cada cuánto manda una señal al servidor
$KeepAliveIntentos   = 3       # señales sin respuesta antes de dar la conexión por caída
$EsperaReconexion    = 5       # segundos antes de reconectar
$FallosRapidosMax    = 3       # reconexiones fallidas seguidas antes de rendirse
$DuracionFalloRapido = 15      # si se cae antes de estos segundos, cuenta como fallo

$ConfigDir   = Join-Path $env:APPDATA 'SSHKeepAlive'
$ConfigFile  = Join-Path $ConfigDir 'conexiones.json'
$AjustesFile = Join-Path $ConfigDir 'ajustes.json'
$AskPassExe  = Join-Path $ConfigDir 'askpass.exe'
$Entropia    = [System.Text.Encoding]::UTF8.GetBytes('SSHKeepAlive')

if (-not (Test-Path $ConfigDir)) { New-Item -ItemType Directory -Path $ConfigDir | Out-Null }

# ---------------------------------------------------------------- Textos (es / en)
$script:Textos = @{
es = @{
    err_no_ssh = "No se encontró ssh.exe.`n`nInstalá 'Cliente OpenSSH' desde Configuración > Aplicaciones > Características opcionales."
    err_leer = "No se pudo leer {0}`n{1}"
    cred_titulo = 'Conectar: {0}'
    usuario = 'Usuario'
    contrasena = 'Contraseña'
    nota_pass_vacia = 'Vacía: la pide ssh en su ventana (o usa tu clave SSH).'
    conectar = 'Conectar'
    cancelar = 'Cancelar'
    guardar = 'Guardar'
    falta_usuario = 'Ingresá el usuario.'
    editar_titulo = 'Editar conexión'
    nueva_titulo = 'Nueva conexión'
    nombre = 'Nombre'
    host = 'Host o IP'
    puerto = 'Puerto'
    guardar_usuario = 'Guardar usuario'
    guardar_pass = 'Guardar contraseña (cifrada)'
    pass_guardada = 'Hay una guardada. Dejá vacío para conservarla.'
    pass_no_soportada = 'Tu ssh ({0}) no permite usarla automáticamente.'
    tuneles = 'Túneles'
    tuneles_ayuda = 'Uno por línea: puertoLocal:host:puertoRemoto (ej. 8181:127.0.0.1:81)'
    solo_tunel = 'Sólo túnel (sin terminal, -N)'
    reconexion = 'Reconexión automática'
    usuario_distinto_tit = 'Usuario distinto'
    usuario_distinto_msg = "El usuario escrito en Host ('{0}') no coincide con el del campo Usuario ('{1}').`n`nCorregí uno de los dos (en Host alcanza con dejar sólo la IP o el nombre)."
    err_nombre = 'Falta el nombre.'
    err_host = 'Falta el host.'
    err_puerto = 'El puerto debe ser un número entre 1 y 65535.'
    err_usuario_vacio = 'Marcaste "Guardar usuario" pero el usuario está vacío.'
    err_tunel = 'Túnel inválido: {0}'
    revisar_datos = 'Revisá los datos'
    menu_archivo = 'Archivo'
    menu_exportar = 'Exportar conexiones (JSON)...'
    menu_importar = 'Importar conexiones (JSON)...'
    menu_salir = 'Salir'
    menu_todas = 'Aplicar a todas'
    menu_reco_on = 'Activar reconexión automática'
    menu_reco_off = 'Desactivar reconexión automática'
    menu_user_on = 'Guardar usuario (se pide y guarda al conectar)'
    menu_user_off = 'No guardar usuario (borra los guardados)'
    menu_pass_on = 'Guardar contraseña (se pide y guarda al conectar)'
    menu_pass_off = 'No guardar contraseña (borra las guardadas)'
    col_nombre = 'Nombre'
    col_destino = 'Destino'
    col_tuneles = 'Túneles'
    col_opciones = 'Opciones'
    col_estado = 'Estado'
    col_marca_tip = 'Tildá varias para conectarlas o desconectarlas juntas. Clic aquí: todas / ninguna'
    btn_terminal = 'Terminal'
    btn_agregar = 'Agregar'
    btn_editar = 'Editar'
    btn_eliminar = 'Eliminar'
    btn_desconectar = 'Desconectar'
    btn_conectar_marcadas = 'Conectar marcadas ({0})'
    btn_desconectar_marcadas = 'Desconectar marcadas ({0})'
    datos = 'Datos: {0}'
    datos_tip = 'Clic para abrir la carpeta'
    pedir = '(pedir)'
    op_reconecta = 'Reconecta'
    op_usuario = 'Usuario'
    op_contrasena = 'Contraseña'
    op_solo = 'Sólo túnel'
    estado_activo = 'Activo'
    estado_conectando = 'Conectando'
    estado_inactivo = 'Inactivo'
    estado_reconectando = 'Reconectando ({0} s)'
    av_conectada = "'{0}' conectada."
    av_desconectada = "'{0}' desconectada."
    av_cerrada_ventana = "'{0}' cerrada desde su ventana."
    motivo_255 = 'contraseña incorrecta, puerto ocupado o sin red'
    motivo_codigo = 'código {0}'
    av_fallo_max = "'{0}' falló {1} veces seguidas ({2}). Reconexión detenida."
    av_cortada = "'{0}' se cortó ({1}). Reconectando en {2} s..."
    av_cerrada = "'{0}' se cerró ({1})."
    av_agregada = "Conexión '{0}' agregada."
    av_guardada_reco = "'{0}' guardada. Los cambios se aplican al reconectar."
    av_guardada = "'{0}' guardada."
    eliminar_tit = 'Eliminar'
    eliminar_msg = "¿Eliminar la conexión '{0}'?"
    av_eliminada = "Conexión '{0}' eliminada."
    av_conectando = "Conectando '{0}'..."
    av_conectando_n = 'Conectando {0} conexiones...'
    av_desconectando_n = 'Desconectando {0} conexión(es)...'
    exportar_tit = 'Exportar'
    exportar_pregunta = "¿Incluir las contraseñas guardadas en el archivo?`n`nVan cifradas y sólo se pueden usar en ESTA PC con TU usuario de Windows (sirve como backup).`nEn otra PC o con otro usuario se descartan al importar.`n`nIgual, guardá el archivo en un lugar seguro."
    av_exportadas_pass = 'Exportadas {0} conexiones, con contraseñas cifradas (sólo válidas en esta PC).'
    av_exportadas = 'Exportadas {0} conexiones (sin contraseñas).'
    archivo_export = 'conexiones-ssh.json'
    importar_tit = 'Importar'
    err_json = "El archivo no es un JSON válido.`n{0}"
    av_importadas_desc = 'Importadas {0} conexiones. {1} contraseña(s) descartada(s): fueron cifradas en otra PC o con otro usuario.'
    av_importadas = 'Importadas {0} conexiones.'
    todas_reco_on = 'Reconexión automática activada en todas.'
    todas_reco_off = 'Reconexión automática desactivada en todas.'
    todas_user_on = 'Se guardará el usuario de todas (se pide al conectar si falta).'
    usuarios_tit = 'Usuarios'
    todas_user_off_conf = 'Se borrarán los usuarios guardados de todas las conexiones. ¿Seguir?'
    todas_user_off = 'Usuarios guardados borrados.'
    pass_tit = 'Contraseñas'
    pass_no_soportada_todas = 'Tu versión de ssh ({0}) no permite usar contraseñas guardadas. Hace falta OpenSSH 8.4 o superior.'
    todas_pass_on = 'Se guardará la contraseña de todas (se pide al conectar si falta).'
    todas_pass_off_conf = 'Se borrarán las contraseñas guardadas de todas las conexiones. ¿Seguir?'
    todas_pass_off = 'Contraseñas guardadas borradas.'
    salir_tit = 'Salir'
    salir_msg = "Hay {0} conexión(es) activa(s).`n`nSí: cerrarlas`nNo: dejarlas abiertas (sin reconexión automática)`nCancelar: volver"
    listo_pass = 'Listo. ssh {0}: las contraseñas guardadas se usan automáticamente.'
    listo_sin_pass = 'Listo. ssh {0}: las contraseñas las pide ssh en su ventana (para usarlas guardadas hace falta OpenSSH 8.4+).'
    idioma_cambiado = 'Idioma: Español.'
    menu_ayuda = 'Ayuda'
    menu_acerca = 'Acerca de SSH KeepAlive'
    acerca_tit = 'Acerca de SSH KeepAlive'
    acerca_desc = 'Mantiene vivas tus conexiones y túneles SSH.'
    acerca_version = 'Versión {0}'
    acerca_licencia = 'Este programa es software libre: podés redistribuirlo y/o modificarlo bajo los términos de la Licencia Pública General GNU (GPL) versión 3 o, a tu elección, cualquier versión posterior.'
    acerca_garantia = 'Se distribuye SIN NINGUNA GARANTÍA. Para más detalles, consultá la licencia.'
    acerca_ver_licencia = 'Ver la licencia (GPL v3)'
    acerca_sitio = 'Sitio web:'
    acerca_github = 'GitHub:'
    cerrar = 'Cerrar'
    clave_ssh = 'Clave SSH'
    examinar = 'Examinar...'
    clave_ayuda = 'Opcional. Archivo de la clave privada (ej. C:\Users\vos\.ssh\id_ed25519). Con clave no se pide contraseña.'
    clave_dlg_tit = 'Elegir la clave privada SSH'
    todos_archivos = 'Todos los archivos (*.*)|*.*'
    err_clave = 'No existe el archivo de clave: {0}'
    op_clave = 'Clave'
}
en = @{
    err_no_ssh = "ssh.exe was not found.`n`nInstall 'OpenSSH Client' from Settings > Apps > Optional features."
    err_leer = "Could not read {0}`n{1}"
    cred_titulo = 'Connect: {0}'
    usuario = 'Username'
    contrasena = 'Password'
    nota_pass_vacia = 'Empty: ssh will ask in its window (or use your SSH key).'
    conectar = 'Connect'
    cancelar = 'Cancel'
    guardar = 'Save'
    falta_usuario = 'Enter the username.'
    editar_titulo = 'Edit connection'
    nueva_titulo = 'New connection'
    nombre = 'Name'
    host = 'Host or IP'
    puerto = 'Port'
    guardar_usuario = 'Save username'
    guardar_pass = 'Save password (encrypted)'
    pass_guardada = 'One is saved. Leave empty to keep it.'
    pass_no_soportada = "Your ssh ({0}) can't use it automatically."
    tuneles = 'Tunnels'
    tuneles_ayuda = 'One per line: localPort:host:remotePort (e.g. 8181:127.0.0.1:81)'
    solo_tunel = 'Tunnel only (no terminal, -N)'
    reconexion = 'Auto-reconnect'
    usuario_distinto_tit = 'Different username'
    usuario_distinto_msg = "The username typed in Host ('{0}') doesn't match the Username field ('{1}').`n`nFix one of them (in Host, the IP or name alone is enough)."
    err_nombre = 'Name is missing.'
    err_host = 'Host is missing.'
    err_puerto = 'Port must be a number between 1 and 65535.'
    err_usuario_vacio = '"Save username" is checked but the username is empty.'
    err_tunel = 'Invalid tunnel: {0}'
    revisar_datos = 'Check the data'
    menu_archivo = 'File'
    menu_exportar = 'Export connections (JSON)...'
    menu_importar = 'Import connections (JSON)...'
    menu_salir = 'Exit'
    menu_todas = 'Apply to all'
    menu_reco_on = 'Enable auto-reconnect'
    menu_reco_off = 'Disable auto-reconnect'
    menu_user_on = 'Save username (asked and saved on connect)'
    menu_user_off = "Don't save username (clears saved ones)"
    menu_pass_on = 'Save password (asked and saved on connect)'
    menu_pass_off = "Don't save password (clears saved ones)"
    col_nombre = 'Name'
    col_destino = 'Target'
    col_tuneles = 'Tunnels'
    col_opciones = 'Options'
    col_estado = 'Status'
    col_marca_tip = 'Check several to connect or disconnect them together. Click here: all / none'
    btn_terminal = 'Terminal'
    btn_agregar = 'Add'
    btn_editar = 'Edit'
    btn_eliminar = 'Delete'
    btn_desconectar = 'Disconnect'
    btn_conectar_marcadas = 'Connect checked ({0})'
    btn_desconectar_marcadas = 'Disconnect checked ({0})'
    datos = 'Data: {0}'
    datos_tip = 'Click to open the folder'
    pedir = '(ask)'
    op_reconecta = 'Reconnects'
    op_usuario = 'Username'
    op_contrasena = 'Password'
    op_solo = 'Tunnel only'
    estado_activo = 'Active'
    estado_conectando = 'Connecting'
    estado_inactivo = 'Inactive'
    estado_reconectando = 'Reconnecting ({0} s)'
    av_conectada = "'{0}' connected."
    av_desconectada = "'{0}' disconnected."
    av_cerrada_ventana = "'{0}' closed from its window."
    motivo_255 = 'wrong password, port in use or no network'
    motivo_codigo = 'code {0}'
    av_fallo_max = "'{0}' failed {1} times in a row ({2}). Reconnection stopped."
    av_cortada = "'{0}' dropped ({1}). Reconnecting in {2} s..."
    av_cerrada = "'{0}' closed ({1})."
    av_agregada = "Connection '{0}' added."
    av_guardada_reco = "'{0}' saved. Changes apply on reconnect."
    av_guardada = "'{0}' saved."
    eliminar_tit = 'Delete'
    eliminar_msg = "Delete connection '{0}'?"
    av_eliminada = "Connection '{0}' deleted."
    av_conectando = "Connecting '{0}'..."
    av_conectando_n = 'Connecting {0} connections...'
    av_desconectando_n = 'Disconnecting {0} connection(s)...'
    exportar_tit = 'Export'
    exportar_pregunta = "Include the saved passwords in the file?`n`nThey are encrypted and can only be used on THIS PC with YOUR Windows user (useful as a backup).`nOn another PC or user they are discarded when importing.`n`nStill, keep the file somewhere safe."
    av_exportadas_pass = 'Exported {0} connections, with encrypted passwords (valid on this PC only).'
    av_exportadas = 'Exported {0} connections (without passwords).'
    archivo_export = 'ssh-connections.json'
    importar_tit = 'Import'
    err_json = "The file is not valid JSON.`n{0}"
    av_importadas_desc = 'Imported {0} connections. {1} password(s) discarded: they were encrypted on another PC or user.'
    av_importadas = 'Imported {0} connections.'
    todas_reco_on = 'Auto-reconnect enabled for all.'
    todas_reco_off = 'Auto-reconnect disabled for all.'
    todas_user_on = 'Username will be saved for all (asked on connect if missing).'
    usuarios_tit = 'Usernames'
    todas_user_off_conf = 'Saved usernames will be cleared from all connections. Continue?'
    todas_user_off = 'Saved usernames cleared.'
    pass_tit = 'Passwords'
    pass_no_soportada_todas = 'Your ssh version ({0}) cannot use saved passwords. OpenSSH 8.4 or later is required.'
    todas_pass_on = 'Password will be saved for all (asked on connect if missing).'
    todas_pass_off_conf = 'Saved passwords will be cleared from all connections. Continue?'
    todas_pass_off = 'Saved passwords cleared.'
    salir_tit = 'Exit'
    salir_msg = "There are {0} active connection(s).`n`nYes: close them`nNo: leave them open (without auto-reconnect)`nCancel: go back"
    listo_pass = 'Ready. ssh {0}: saved passwords are used automatically.'
    listo_sin_pass = 'Ready. ssh {0}: ssh asks for passwords in its window (saved passwords need OpenSSH 8.4+).'
    idioma_cambiado = 'Language: English.'
    menu_ayuda = 'Help'
    menu_acerca = 'About SSH KeepAlive'
    acerca_tit = 'About SSH KeepAlive'
    acerca_desc = 'Keeps your SSH connections and tunnels alive.'
    acerca_version = 'Version {0}'
    acerca_licencia = 'This program is free software: you can redistribute it and/or modify it under the terms of the GNU General Public License (GPL) version 3 or, at your option, any later version.'
    acerca_garantia = 'It comes with ABSOLUTELY NO WARRANTY. See the license for details.'
    acerca_ver_licencia = 'View the license (GPL v3)'
    acerca_sitio = 'Website:'
    acerca_github = 'GitHub:'
    cerrar = 'Close'
    clave_ssh = 'SSH key'
    examinar = 'Browse...'
    clave_ayuda = 'Optional. Private key file (e.g. C:\Users\you\.ssh\id_ed25519). With a key, no password is asked.'
    clave_dlg_tit = 'Choose the SSH private key'
    todos_archivos = 'All files (*.*)|*.*'
    err_clave = 'Key file not found: {0}'
    op_clave = 'Key'
}
}

# Idioma: el guardado en ajustes.json; si no hay, el de Windows (español si es "es", si no inglés)
$script:Idioma = 'es'
try {
    if ((Get-Culture).TwoLetterISOLanguageName -ne 'es') { $script:Idioma = 'en' }
    if (Test-Path $AjustesFile) {
        $aj = Get-Content $AjustesFile -Raw -Encoding UTF8 | ConvertFrom-Json
        if ($aj.Idioma -in @('es', 'en')) { $script:Idioma = [string]$aj.Idioma }
    }
} catch { }

function T([string]$clave) {
    $txt = $script:Textos[$script:Idioma][$clave]
    if ($null -eq $txt) { $txt = $script:Textos['es'][$clave] }
    if ($null -eq $txt) { return $clave }
    if ($args.Count) { return ($txt -f $args) }
    return $txt
}

function Guardar-Ajustes {
    ConvertTo-Json -InputObject ([ordered]@{ Idioma = $script:Idioma }) | Set-Content -Path $AjustesFile -Encoding UTF8
}

# ---------------------------------------------------------------- Utilidades
function Mostrar-Mensaje([string]$texto, [string]$titulo = 'SSH KeepAlive', [string]$icono = 'Information') {
    [void][System.Windows.Forms.MessageBox]::Show($texto, $titulo, 'OK', $icono)
}

function Cifrar([string]$texto) {
    $bytes = [System.Text.Encoding]::UTF8.GetBytes($texto)
    $cifrado = [System.Security.Cryptography.ProtectedData]::Protect($bytes, $Entropia, 'CurrentUser')
    return [Convert]::ToBase64String($cifrado)
}

function Es-Descifrable([string]$base64) {
    if (-not $base64) { return $false }
    try {
        [void][System.Security.Cryptography.ProtectedData]::Unprotect([Convert]::FromBase64String($base64), $Entropia, 'CurrentUser')
        return $true
    } catch { return $false }
}

function Comillas([string]$valor) {
    if ($valor -match '[\s"]') { return '"' + ($valor -replace '"', '\"') + '"' }
    return $valor
}

# ---------------------------------------------------------------- ssh.exe y versión
$SshExe = (Get-Command ssh.exe -ErrorAction SilentlyContinue).Source
if (-not $SshExe) {
    Mostrar-Mensaje (T 'err_no_ssh') 'SSH KeepAlive' 'Error'
    exit 1
}

$script:SoportaAskPass = $false
$script:VersionSsh = '?'
try {
    $texto = (& $SshExe -V 2>&1 | Out-String)
    if ($texto -match 'OpenSSH[_\w]*?_(\d+)\.(\d+)') {
        $script:VersionSsh = "$($Matches[1]).$($Matches[2])"
        $may = [int]$Matches[1]; $men = [int]$Matches[2]
        # SSH_ASKPASS_REQUIRE=force existe desde OpenSSH 8.4
        if ($may -gt 8 -or ($may -eq 8 -and $men -ge 4)) { $script:SoportaAskPass = $true }
    }
} catch { }

# ---------------------------------------------------------------- askpass.exe
# Programa mínimo que ssh llama para pedir la contraseña: la descifra (DPAPI) y se la entrega.
# Sólo responde a pedidos de contraseña; a cualquier otra pregunta responde "cancelar".
$CodigoAskPass = @'
using System;
using System.IO;
using System.Text;
using System.Security.Cryptography;
public static class AskPass {
    public static int Main(string[] args) {
        string prompt = args.Length > 0 ? string.Join(" ", args) : "";
        if (prompt.IndexOf("password", StringComparison.OrdinalIgnoreCase) < 0 &&
            prompt.IndexOf("contrase", StringComparison.OrdinalIgnoreCase) < 0) return 1;
        string enc = Environment.GetEnvironmentVariable("SSHKA_PASS");
        if (string.IsNullOrEmpty(enc)) return 1;
        try {
            byte[] data = ProtectedData.Unprotect(Convert.FromBase64String(enc),
                Encoding.UTF8.GetBytes("SSHKeepAlive"), DataProtectionScope.CurrentUser);
            byte[] salida = Encoding.UTF8.GetBytes(Encoding.UTF8.GetString(data) + "\n");
            using (Stream s = Console.OpenStandardOutput()) { s.Write(salida, 0, salida.Length); s.Flush(); }
            return 0;
        } catch { return 1; }
    }
}
'@

$script:AskPassListo = $false
if ($script:SoportaAskPass) {
    if (-not (Test-Path $AskPassExe)) {
        try {
            Add-Type -TypeDefinition $CodigoAskPass -ReferencedAssemblies 'System.Security' `
                     -OutputAssembly $AskPassExe -OutputType ConsoleApplication -ErrorAction Stop
        } catch { }
    }
    $script:AskPassListo = Test-Path $AskPassExe
}

# ---------------------------------------------------------------- Datos
$script:Conexiones = New-Object System.Collections.ArrayList
$script:Procesos   = @{}   # Id -> Process de la conexión mantenida
$script:Inicio     = @{}   # Id -> hora en que se abrió
$script:Manual     = @{}   # Id -> $true si se desconectó a mano
$script:Fallos     = @{}   # Id -> fallos rápidos seguidos
$script:Reintento  = @{}   # Id -> hora programada de reconexión
$script:Sesion     = @{}   # Id -> @{ Usuario; Pass } sólo en memoria, mientras la app está abierta
$script:Marcadas   = @{}   # Id -> $true si está tildada para conectar/desconectar en grupo
$script:UltimoEstado = @{} # Id -> último estado interno, para avisar cuándo queda conectada

function Nueva-Conexion {
    return [pscustomobject]@{
        Id = [guid]::NewGuid().ToString(); Nombre = ''; Host = ''; Puerto = 22
        Usuario = ''; GuardarUsuario = $false
        PasswordCifrada = ''; GuardarPassword = $false
        Tuneles = @(); SoloTunel = $false; Reconectar = $true; ClaveSSH = ''
    }
}

function Normalizar-Conexion($c) {
    $n = Nueva-Conexion
    if ($c.Id)     { $n.Id = [string]$c.Id }
    $n.Nombre = [string]$c.Nombre
    $n.Host   = [string]$c.Host
    if ($c.Puerto) { $n.Puerto = [int]$c.Puerto }
    $n.GuardarUsuario  = [bool]$c.GuardarUsuario
    $n.GuardarPassword = [bool]$c.GuardarPassword
    $n.SoloTunel       = [bool]$c.SoloTunel
    $n.ClaveSSH        = [string]$c.ClaveSSH
    if ($null -ne $c.Reconectar) { $n.Reconectar = [bool]$c.Reconectar }
    if ($n.GuardarUsuario)  { $n.Usuario = [string]$c.Usuario }
    if ($n.GuardarPassword) { $n.PasswordCifrada = [string]$c.PasswordCifrada }
    $n.Tuneles = [string[]]@($c.Tuneles | Where-Object { $_ -and ([string]$_).Trim() } | ForEach-Object { ([string]$_).Trim() })
    return $n
}

function Cargar-Conexiones {
    $script:Conexiones.Clear()
    if (-not (Test-Path $ConfigFile)) { return }
    try {
        $datos = Get-Content $ConfigFile -Raw -Encoding UTF8 | ConvertFrom-Json
        foreach ($c in @($datos)) {
            if ($null -eq $c -or -not $c.Host) { continue }
            [void]$script:Conexiones.Add((Normalizar-Conexion $c))
        }
    } catch {
        Mostrar-Mensaje (T 'err_leer' $ConfigFile $_.Exception.Message) 'SSH KeepAlive' 'Warning'
    }
}

function Convertir-ParaGuardar($c, [bool]$conPassword) {
    $o = [ordered]@{
        Id = $c.Id; Nombre = $c.Nombre; Host = $c.Host; Puerto = $c.Puerto
        GuardarUsuario = $c.GuardarUsuario; Usuario = ''
        GuardarPassword = $c.GuardarPassword; PasswordCifrada = ''
        Tuneles = [string[]]@($c.Tuneles); SoloTunel = $c.SoloTunel; Reconectar = $c.Reconectar; ClaveSSH = $c.ClaveSSH
    }
    if ($c.GuardarUsuario) { $o.Usuario = $c.Usuario }
    if ($c.GuardarPassword -and $conPassword) { $o.PasswordCifrada = $c.PasswordCifrada }
    return $o
}

function Guardar-Conexiones {
    $lista = @($script:Conexiones | ForEach-Object { Convertir-ParaGuardar $_ $true })
    ConvertTo-Json -InputObject $lista -Depth 5 | Set-Content -Path $ConfigFile -Encoding UTF8
}

function Buscar-Conexion([string]$id) {
    foreach ($c in $script:Conexiones) { if ($c.Id -eq $id) { return $c } }
    return $null
}

# ---------------------------------------------------------------- Diálogo de credenciales
# Pide sólo lo que falta. Devuelve @{ Usuario; Pass } o $null si se cancela.
function Pedir-Credenciales($c, [bool]$pedirUsuario, [bool]$pedirPass) {
    $f = New-Object System.Windows.Forms.Form
    $f.Text = T 'cred_titulo' $c.Nombre
    $f.FormBorderStyle = 'FixedDialog'; $f.MaximizeBox = $false; $f.MinimizeBox = $false
    $f.StartPosition = 'CenterParent'; $f.ClientSize = New-Object System.Drawing.Size(360, 170)
    $f.Font = New-Object System.Drawing.Font('Segoe UI', 9)

    $y = 15
    $txtU = $null; $txtP = $null
    if ($pedirUsuario) {
        $l = New-Object System.Windows.Forms.Label; $l.Text = T 'usuario'; $l.Location = "15,$y"; $l.AutoSize = $true; $f.Controls.Add($l)
        $txtU = New-Object System.Windows.Forms.TextBox; $txtU.Location = "120,$($y-3)"; $txtU.Width = 220; $f.Controls.Add($txtU)
        $y += 35
    }
    if ($pedirPass) {
        $l2 = New-Object System.Windows.Forms.Label; $l2.Text = T 'contrasena'; $l2.Location = "15,$y"; $l2.AutoSize = $true; $f.Controls.Add($l2)
        $txtP = New-Object System.Windows.Forms.TextBox; $txtP.Location = "120,$($y-3)"; $txtP.Width = 220; $txtP.UseSystemPasswordChar = $true; $f.Controls.Add($txtP)
        $y += 28
        $nota = New-Object System.Windows.Forms.Label
        $nota.Text = T 'nota_pass_vacia'
        $nota.ForeColor = [System.Drawing.Color]::Gray; $nota.Location = "120,$y"; $nota.Size = '230,30'; $f.Controls.Add($nota)
        $y += 35
    }

    $ok = New-Object System.Windows.Forms.Button; $ok.Text = T 'conectar'; $ok.Location = "175,$y"; $ok.Width = 80; $ok.DialogResult = 'OK'
    $ca = New-Object System.Windows.Forms.Button; $ca.Text = T 'cancelar'; $ca.Location = "260,$y"; $ca.Width = 80; $ca.DialogResult = 'Cancel'
    $f.Controls.AddRange(@($ok, $ca)); $f.AcceptButton = $ok; $f.CancelButton = $ca
    $f.ClientSize = New-Object System.Drawing.Size(360, ($y + 40))

    $ok.Add_Click({
        if ($pedirUsuario -and [string]::IsNullOrWhiteSpace($txtU.Text)) {
            Mostrar-Mensaje (T 'falta_usuario'); $f.DialogResult = 'None'
        }
    })

    if ($f.ShowDialog() -ne 'OK') { return $null }
    $r = @{ Usuario = ''; Pass = '' }
    if ($txtU) { $r.Usuario = $txtU.Text.Trim() }
    if ($txtP -and $txtP.Text) { $r.Pass = Cifrar $txtP.Text; $txtP.Text = '' }
    return $r
}

# ---------------------------------------------------------------- Diálogo de alta / edición
function Editar-Conexion($original) {
    $c = if ($original) { $original } else { Nueva-Conexion }

    $f = New-Object System.Windows.Forms.Form
    $f.Text = if ($original) { T 'editar_titulo' } else { T 'nueva_titulo' }
    $f.FormBorderStyle = 'FixedDialog'; $f.MaximizeBox = $false; $f.MinimizeBox = $false
    $f.StartPosition = 'CenterParent'; $f.ClientSize = New-Object System.Drawing.Size(440, 560)
    $f.Font = New-Object System.Drawing.Font('Segoe UI', 9)

    function Etiqueta($texto, $y) {
        $l = New-Object System.Windows.Forms.Label; $l.Text = $texto; $l.Location = "15,$y"; $l.AutoSize = $true; $f.Controls.Add($l)
    }
    function Caja($y, $ancho = 290) {
        $t = New-Object System.Windows.Forms.TextBox; $t.Location = "130,$($y-3)"; $t.Width = $ancho; $f.Controls.Add($t); return $t
    }

    Etiqueta (T 'nombre') 18;  $txtNombre = Caja 18;  $txtNombre.Text = $c.Nombre
    Etiqueta (T 'host') 53;    $txtHost = Caja 53;    $txtHost.Text = $c.Host
    Etiqueta (T 'puerto') 88;  $txtPuerto = Caja 88 80; $txtPuerto.Text = [string]$c.Puerto

    $chkUsuario = New-Object System.Windows.Forms.CheckBox; $chkUsuario.Text = T 'guardar_usuario'
    $chkUsuario.Location = '15,120'; $chkUsuario.AutoSize = $true; $chkUsuario.Checked = $c.GuardarUsuario; $f.Controls.Add($chkUsuario)
    Etiqueta (T 'usuario') 150; $txtUsuario = Caja 150; $txtUsuario.Text = $c.Usuario

    $chkPass = New-Object System.Windows.Forms.CheckBox; $chkPass.Text = T 'guardar_pass'
    $chkPass.Location = '15,182'; $chkPass.AutoSize = $true; $chkPass.Checked = $c.GuardarPassword; $f.Controls.Add($chkPass)
    Etiqueta (T 'contrasena') 212; $txtPass = Caja 212; $txtPass.UseSystemPasswordChar = $true
    $lblPass = New-Object System.Windows.Forms.Label; $lblPass.ForeColor = [System.Drawing.Color]::Gray
    $lblPass.Location = '130,236'; $lblPass.Size = '290,18'; $f.Controls.Add($lblPass)
    if ($c.PasswordCifrada) { $lblPass.Text = T 'pass_guardada' }
    elseif (-not $script:AskPassListo) { $lblPass.Text = T 'pass_no_soportada' $script:VersionSsh }

    Etiqueta (T 'clave_ssh') 265; $txtClave = Caja 265 205; $txtClave.Text = $c.ClaveSSH
    $btnClave = New-Object System.Windows.Forms.Button; $btnClave.Text = T 'examinar'
    $btnClave.Location = '340,261'; $btnClave.Width = 80; $f.Controls.Add($btnClave)
    $lblClave = New-Object System.Windows.Forms.Label; $lblClave.Text = T 'clave_ayuda'
    $lblClave.ForeColor = [System.Drawing.Color]::Gray; $lblClave.Location = '130,287'; $lblClave.Size = '290,48'; $f.Controls.Add($lblClave)
    $btnClave.Add_Click({
        $d = New-Object System.Windows.Forms.OpenFileDialog
        $d.Title = T 'clave_dlg_tit'; $d.Filter = T 'todos_archivos'
        $dirSsh = Join-Path $env:USERPROFILE '.ssh'
        if (Test-Path $dirSsh) { $d.InitialDirectory = $dirSsh }
        if ($d.ShowDialog() -eq 'OK') { $txtClave.Text = $d.FileName }
    })

    Etiqueta (T 'tuneles') 350
    $txtTuneles = New-Object System.Windows.Forms.TextBox; $txtTuneles.Multiline = $true; $txtTuneles.ScrollBars = 'Vertical'
    $txtTuneles.Location = '130,347'; $txtTuneles.Size = '290,70'; $txtTuneles.Text = ($c.Tuneles -join "`r`n"); $f.Controls.Add($txtTuneles)
    $lblT = New-Object System.Windows.Forms.Label; $lblT.Text = T 'tuneles_ayuda'
    $lblT.ForeColor = [System.Drawing.Color]::Gray; $lblT.Location = '130,420'; $lblT.Size = '290,32'; $f.Controls.Add($lblT)

    $chkSolo = New-Object System.Windows.Forms.CheckBox; $chkSolo.Text = T 'solo_tunel'
    $chkSolo.Location = '15,455'; $chkSolo.AutoSize = $true; $chkSolo.Checked = $c.SoloTunel; $f.Controls.Add($chkSolo)
    $chkReco = New-Object System.Windows.Forms.CheckBox; $chkReco.Text = T 'reconexion'
    $chkReco.Location = '15,480'; $chkReco.AutoSize = $true; $chkReco.Checked = $c.Reconectar; $f.Controls.Add($chkReco)

    $ok = New-Object System.Windows.Forms.Button; $ok.Text = T 'guardar'; $ok.Location = '255,520'; $ok.Width = 80; $ok.DialogResult = 'OK'
    $ca = New-Object System.Windows.Forms.Button; $ca.Text = T 'cancelar'; $ca.Location = '340,520'; $ca.Width = 80; $ca.DialogResult = 'Cancel'
    $f.Controls.AddRange(@($ok, $ca)); $f.AcceptButton = $null; $f.CancelButton = $ca

    $actualizar = {
        $txtUsuario.Enabled = $chkUsuario.Checked
        $txtPass.Enabled = $chkPass.Checked
    }

    $colorNormal = [System.Drawing.SystemColors]::Window
    $colorError  = [System.Drawing.Color]::MistyRose
    $limpiarColor = { $txtHost.BackColor = $colorNormal; $txtUsuario.BackColor = $colorNormal }
    $txtHost.Add_TextChanged($limpiarColor); $txtUsuario.Add_TextChanged($limpiarColor)

    # Si en Host se escribe usuario@host, separa el usuario. Devuelve $false si choca con el campo Usuario.
    $separarHost = {
        $texto = $txtHost.Text.Trim()
        if ($texto -notmatch '^([^@\s]+)@([^@\s]+)$') { return $true }
        $uHost = $Matches[1]; $soloHost = $Matches[2]
        $uCampo = $txtUsuario.Text.Trim()
        if ($uCampo -and $uCampo -ne $uHost) {
            $txtHost.BackColor = $colorError; $txtUsuario.BackColor = $colorError
            Mostrar-Mensaje (T 'usuario_distinto_msg' $uHost $uCampo) (T 'usuario_distinto_tit') 'Warning'
            $txtHost.Focus()
            return $false
        }
        $txtHost.Text = $soloHost
        $chkUsuario.Checked = $true
        $txtUsuario.Text = $uHost
        $txtHost.BackColor = $colorNormal; $txtUsuario.BackColor = $colorNormal
        return $true
    }
    $txtHost.Add_Leave({ [void](& $separarHost) })
    $chkUsuario.Add_CheckedChanged($actualizar); $chkPass.Add_CheckedChanged($actualizar); & $actualizar

    $ok.Add_Click({
        if (-not (& $separarHost)) { $f.DialogResult = 'None'; return }
        $errores = @()
        if ([string]::IsNullOrWhiteSpace($txtNombre.Text)) { $errores += T 'err_nombre' }
        if ([string]::IsNullOrWhiteSpace($txtHost.Text))   { $errores += T 'err_host' }
        $p = 0
        if (-not [int]::TryParse($txtPuerto.Text, [ref]$p) -or $p -lt 1 -or $p -gt 65535) { $errores += T 'err_puerto' }
        if ($chkUsuario.Checked -and [string]::IsNullOrWhiteSpace($txtUsuario.Text)) { $errores += T 'err_usuario_vacio' }
        $clave = $txtClave.Text.Trim().Trim('"')
        if ($clave -and -not (Test-Path -LiteralPath $clave -PathType Leaf)) { $errores += T 'err_clave' $clave }
        foreach ($t in ($txtTuneles.Lines | Where-Object { $_.Trim() })) {
            if ($t.Trim() -notmatch '^\d{1,5}:[^:\s]+:\d{1,5}$') { $errores += T 'err_tunel' $t }
        }
        if ($errores.Count) { Mostrar-Mensaje ($errores -join "`n") (T 'revisar_datos') 'Warning'; $f.DialogResult = 'None' }
    })

    if ($f.ShowDialog() -ne 'OK') { $txtPass.Text = ''; return $null }

    $c.Nombre = $txtNombre.Text.Trim()
    $c.Host = $txtHost.Text.Trim()
    $c.Puerto = [int]$txtPuerto.Text
    $c.GuardarUsuario = $chkUsuario.Checked
    $c.Usuario = if ($chkUsuario.Checked) { $txtUsuario.Text.Trim() } else { '' }
    $c.GuardarPassword = $chkPass.Checked
    if (-not $chkPass.Checked) { $c.PasswordCifrada = '' }
    elseif ($txtPass.Text) { $c.PasswordCifrada = Cifrar $txtPass.Text }
    $txtPass.Text = ''
    $c.Tuneles = [string[]]@($txtTuneles.Lines | Where-Object { $_.Trim() } | ForEach-Object { $_.Trim() })
    $c.SoloTunel = $chkSolo.Checked
    $c.Reconectar = $chkReco.Checked
    $c.ClaveSSH = $txtClave.Text.Trim().Trim('"')
    return $c
}

# ---------------------------------------------------------------- Conexión
# Devuelve @{ Usuario; Pass } listos para usar, pidiendo lo que falte.
function Resolver-Credenciales($c, [bool]$sinDialogo) {
    $ses = $script:Sesion[$c.Id]
    $usuario = $c.Usuario
    if (-not $usuario -and $ses) { $usuario = $ses.Usuario }
    $pass = $c.PasswordCifrada
    if (-not $pass -and $ses) { $pass = $ses.Pass }

    $faltaU = -not $usuario
    $faltaP = (-not $pass) -and (-not $ses) -and $script:AskPassListo -and (-not $c.ClaveSSH)
    if (($faltaU -or $faltaP) -and -not $sinDialogo) {
        $r = Pedir-Credenciales $c $faltaU $faltaP
        if ($null -eq $r) { return $null }
        if ($faltaU) {
            $usuario = $r.Usuario
            if ($c.GuardarUsuario) { $c.Usuario = $usuario; Guardar-Conexiones }
        }
        if ($faltaP) {
            $pass = $r.Pass
            if ($pass -and $c.GuardarPassword) { $c.PasswordCifrada = $pass; Guardar-Conexiones }
        }
    }
    if (-not $usuario) { return $null }
    $script:Sesion[$c.Id] = @{ Usuario = $usuario; Pass = $pass }
    return @{ Usuario = $usuario; Pass = $pass }
}

function Lanzar-Ssh($c, $cred, [bool]$conTuneles, [string]$titulo) {
    $a = New-Object System.Collections.Generic.List[string]
    $a.AddRange([string[]]@(
        '-o', "ServerAliveInterval=$KeepAliveSegundos",
        '-o', "ServerAliveCountMax=$KeepAliveIntentos",
        '-p', [string]$c.Puerto))
    $usarAskPass = $script:AskPassListo -and $cred.Pass
    if ($c.ClaveSSH) { $a.Add('-i'); $a.Add($c.ClaveSSH) }
    if ($usarAskPass) { $a.AddRange([string[]]@('-o', 'NumberOfPasswordPrompts=1', '-o', 'StrictHostKeyChecking=accept-new')) }
    if ($conTuneles) {
        if ($c.Tuneles.Count) { $a.AddRange([string[]]@('-o', 'ExitOnForwardFailure=yes')) }
        foreach ($t in $c.Tuneles) { $a.Add('-L'); $a.Add($t) }
        if ($c.SoloTunel) { $a.Add('-N') }
    }
    $a.Add("$($cred.Usuario)@$($c.Host)")

    $titulo = $titulo -replace '[&|<>^"%]', ''
    $lineaSsh = (Comillas $SshExe) + ' ' + (($a | ForEach-Object { Comillas $_ }) -join ' ')
    $cmd = "/s /c `"title $titulo && $lineaSsh`""

    try {
        if ($usarAskPass) {
            $env:SSH_ASKPASS = $AskPassExe
            $env:SSH_ASKPASS_REQUIRE = 'force'
            $env:DISPLAY = 'localhost:0'
            $env:SSHKA_PASS = $cred.Pass
        }
        # Sólo túnel con contraseña guardada o clave: no hay nada que escribir, se abre minimizada
        $estilo = 'Normal'
        if ($conTuneles -and $c.SoloTunel -and ($usarAskPass -or $c.ClaveSSH)) { $estilo = 'Minimized' }
        $p = Start-Process -FilePath "$env:SystemRoot\System32\cmd.exe" -ArgumentList $cmd -WindowStyle $estilo -PassThru
        $null = $p.Handle   # necesario para poder leer el código de salida después
        return $p
    } finally {
        Remove-Item Env:SSH_ASKPASS, Env:SSH_ASKPASS_REQUIRE, Env:DISPLAY, Env:SSHKA_PASS -ErrorAction SilentlyContinue
    }
}

function Conectar($c, [bool]$sinDialogo = $false) {
    $cred = Resolver-Credenciales $c $sinDialogo
    if ($null -eq $cred) { return }
    $p = Lanzar-Ssh $c $cred $true "SSH - $($c.Nombre)"
    $script:Procesos[$c.Id] = $p
    $script:Inicio[$c.Id] = Get-Date
    $script:Manual.Remove($c.Id)
    $script:Reintento.Remove($c.Id)
}

function Matar-Arbol($p) {
    if ($p -and -not $p.HasExited) {
        & "$env:SystemRoot\System32\taskkill.exe" /PID $p.Id /T /F 2>$null | Out-Null
    }
}

function Desconectar($c) {
    $script:Manual[$c.Id] = $true
    $script:Reintento.Remove($c.Id)
    $script:Fallos.Remove($c.Id)
    Matar-Arbol $script:Procesos[$c.Id]
}

function Abrir-Terminal($c) {
    $cred = Resolver-Credenciales $c $false
    if ($null -eq $cred) { return }
    [void](Lanzar-Ssh $c $cred $false "Terminal - $($c.Nombre)")
}

function Esta-Activa($c) {
    $p = $script:Procesos[$c.Id]
    return ($p -and -not $p.HasExited)
}

# ---------------------------------------------------------------- Ventana principal
$form = New-Object System.Windows.Forms.Form
$form.Text = "SSH KeepAlive v$AppVersion"
$form.Size = New-Object System.Drawing.Size(880, 440)
$form.MinimumSize = New-Object System.Drawing.Size(720, 300)
$form.StartPosition = 'CenterScreen'
$form.Font = New-Object System.Drawing.Font('Segoe UI', 9)

# Menú (los textos se ponen en Aplicar-Idioma)
$menu = New-Object System.Windows.Forms.MenuStrip
$mArchivo  = New-Object System.Windows.Forms.ToolStripMenuItem
$mExportar = New-Object System.Windows.Forms.ToolStripMenuItem
$mImportar = New-Object System.Windows.Forms.ToolStripMenuItem
$mSalir    = New-Object System.Windows.Forms.ToolStripMenuItem
[void]$mArchivo.DropDownItems.AddRange(@($mExportar, $mImportar, (New-Object System.Windows.Forms.ToolStripSeparator), $mSalir))

$mTodas   = New-Object System.Windows.Forms.ToolStripMenuItem
$mRecoOn  = New-Object System.Windows.Forms.ToolStripMenuItem
$mRecoOff = New-Object System.Windows.Forms.ToolStripMenuItem
$mUserOn  = New-Object System.Windows.Forms.ToolStripMenuItem
$mUserOff = New-Object System.Windows.Forms.ToolStripMenuItem
$mPassOn  = New-Object System.Windows.Forms.ToolStripMenuItem
$mPassOff = New-Object System.Windows.Forms.ToolStripMenuItem
[void]$mTodas.DropDownItems.AddRange(@($mRecoOn, $mRecoOff, (New-Object System.Windows.Forms.ToolStripSeparator),
    $mUserOn, $mUserOff, (New-Object System.Windows.Forms.ToolStripSeparator), $mPassOn, $mPassOff))

# El menú de idioma se muestra siempre en los dos idiomas, para encontrarlo aunque no se entienda el actual
$mIdioma = New-Object System.Windows.Forms.ToolStripMenuItem('Idioma / Language')
$mEs = New-Object System.Windows.Forms.ToolStripMenuItem('Español')
$mEn = New-Object System.Windows.Forms.ToolStripMenuItem('English')
[void]$mIdioma.DropDownItems.AddRange(@($mEs, $mEn))
$mAyuda  = New-Object System.Windows.Forms.ToolStripMenuItem
$mAcerca = New-Object System.Windows.Forms.ToolStripMenuItem
[void]$mAyuda.DropDownItems.Add($mAcerca)
[void]$menu.Items.AddRange(@($mArchivo, $mTodas, $mIdioma, $mAyuda))
$form.MainMenuStrip = $menu

# Grilla
$grid = New-Object System.Windows.Forms.DataGridView
$grid.Dock = 'Fill'
$grid.ReadOnly = $true; $grid.AllowUserToAddRows = $false; $grid.AllowUserToDeleteRows = $false
$grid.AllowUserToResizeRows = $false; $grid.RowHeadersVisible = $false
$grid.SelectionMode = 'FullRowSelect'; $grid.MultiSelect = $false
$grid.AutoSizeColumnsMode = 'Fill'; $grid.BackgroundColor = [System.Drawing.SystemColors]::Window
$grid.BorderStyle = 'None'
# Selección celeste claro, para que se sigan leyendo los colores de estado
$grid.DefaultCellStyle.SelectionBackColor = [System.Drawing.Color]::FromArgb(214, 234, 252)
$grid.DefaultCellStyle.SelectionForeColor = [System.Drawing.Color]::Black

$chkCol = New-Object System.Windows.Forms.DataGridViewCheckBoxColumn
$chkCol.Name = 'Marca'; $chkCol.HeaderText = '✓'; $chkCol.FillWeight = 4
[void]$grid.Columns.Add($chkCol)

foreach ($col in @(@('Nombre', 22), @('Destino', 26), @('Tuneles', 18), @('Opciones', 16), @('Estado', 14))) {
    $dc = New-Object System.Windows.Forms.DataGridViewTextBoxColumn
    $dc.Name = $col[0]; $dc.FillWeight = $col[1]
    [void]$grid.Columns.Add($dc)
}
$btnCol = New-Object System.Windows.Forms.DataGridViewButtonColumn
$btnCol.Name = 'Terminal'; $btnCol.HeaderText = ''
$btnCol.UseColumnTextForButtonValue = $true; $btnCol.FillWeight = 10
[void]$grid.Columns.Add($btnCol)

# Botones
$panel = New-Object System.Windows.Forms.FlowLayoutPanel
$panel.Dock = 'Bottom'; $panel.Height = 44; $panel.Padding = New-Object System.Windows.Forms.Padding(8, 6, 8, 6)
function Boton($ancho = 95) {
    $b = New-Object System.Windows.Forms.Button; $b.Width = $ancho; $b.Height = 28
    $panel.Controls.Add($b); return $b
}
$btnAgregar  = Boton
$btnEditar   = Boton
$btnEliminar = Boton
$btnConectar = Boton 175
$btnDesconMarcadas = Boton 175
$btnDesconMarcadas.Visible = $false

# Barra de estado
$barra = New-Object System.Windows.Forms.StatusStrip
$lblEstado = New-Object System.Windows.Forms.ToolStripStatusLabel
$lblEstado.Spring = $true; $lblEstado.TextAlign = 'MiddleLeft'
[void]$barra.Items.Add($lblEstado)
# Ruta del archivo de datos, siempre visible; con clic abre la carpeta y lo selecciona
$lblDatos = New-Object System.Windows.Forms.ToolStripStatusLabel
$lblDatos.ForeColor = [System.Drawing.Color]::DimGray
$lblDatos.IsLink = $true
$lblDatos.Add_Click({
    if (Test-Path $ConfigFile) { Start-Process explorer.exe "/select,`"$ConfigFile`"" }
    else { Start-Process explorer.exe "`"$ConfigDir`"" }
})
[void]$barra.Items.Add($lblDatos)

$form.Controls.Add($grid)
$form.Controls.Add($panel)
$form.Controls.Add($barra)
$form.Controls.Add($menu)
$grid.BringToFront()

function Avisar([string]$texto) { $lblEstado.Text = "$(Get-Date -Format 'HH:mm:ss')  $texto" }

# ---------------------------------------------------------------- Idioma
function Aplicar-Idioma {
    $mArchivo.Text  = T 'menu_archivo'
    $mExportar.Text = T 'menu_exportar'
    $mImportar.Text = T 'menu_importar'
    $mSalir.Text    = T 'menu_salir'
    $mTodas.Text    = T 'menu_todas'
    $mRecoOn.Text   = T 'menu_reco_on'
    $mRecoOff.Text  = T 'menu_reco_off'
    $mUserOn.Text   = T 'menu_user_on'
    $mUserOff.Text  = T 'menu_user_off'
    $mPassOn.Text   = T 'menu_pass_on'
    $mPassOff.Text  = T 'menu_pass_off'
    $mAyuda.Text    = T 'menu_ayuda'
    $mAcerca.Text   = T 'menu_acerca'
    $mEs.Checked = ($script:Idioma -eq 'es')
    $mEn.Checked = ($script:Idioma -eq 'en')

    $grid.Columns['Nombre'].HeaderText   = T 'col_nombre'
    $grid.Columns['Destino'].HeaderText  = T 'col_destino'
    $grid.Columns['Tuneles'].HeaderText  = T 'col_tuneles'
    $grid.Columns['Opciones'].HeaderText = T 'col_opciones'
    $grid.Columns['Estado'].HeaderText   = T 'col_estado'
    $chkCol.ToolTipText = T 'col_marca_tip'
    $btnCol.Text = T 'btn_terminal'

    $btnAgregar.Text  = T 'btn_agregar'
    $btnEditar.Text   = T 'btn_editar'
    $btnEliminar.Text = T 'btn_eliminar'

    $lblDatos.Text = T 'datos' $ConfigFile
    $lblDatos.ToolTipText = T 'datos_tip'

    Recargar-Grilla
    $grid.Invalidate()
}

function Cambiar-Idioma([string]$idioma) {
    $script:Idioma = $idioma
    Guardar-Ajustes
    Aplicar-Idioma
    Avisar (T 'idioma_cambiado')
}

# ---------------------------------------------------------------- Refresco de la grilla
function Texto-Destino($c) {
    $u = $c.Usuario
    if (-not $u -and $script:Sesion[$c.Id]) { $u = $script:Sesion[$c.Id].Usuario }
    if (-not $u) { $u = T 'pedir' }
    return "$u@$($c.Host):$($c.Puerto)"
}

function Texto-Opciones($c) {
    $o = @()
    if ($c.Reconectar)      { $o += T 'op_reconecta' }
    if ($c.GuardarUsuario)  { $o += T 'op_usuario' }
    if ($c.ClaveSSH)        { $o += T 'op_clave' }
    if ($c.GuardarPassword) { $o += T 'op_contrasena' }
    if ($c.SoloTunel)       { $o += T 'op_solo' }
    if ($o.Count) { return ($o -join ', ') } else { return '—' }
}

function Recargar-Grilla {
    $idSel = $null
    if ($grid.SelectedRows.Count) { $idSel = $grid.SelectedRows[0].Tag }
    $grid.Rows.Clear()
    foreach ($c in $script:Conexiones) {
        $tun = if ($c.Tuneles.Count) { ($c.Tuneles | ForEach-Object { $_.Split(':')[0] }) -join ', ' } else { '—' }
        $i = $grid.Rows.Add([bool]$script:Marcadas[$c.Id], $c.Nombre, (Texto-Destino $c), $tun, (Texto-Opciones $c), '')
        $grid.Rows[$i].Tag = $c.Id
    }
    # Las tildes sólo tienen sentido con más de una conexión
    $grid.Columns['Marca'].Visible = ($script:Conexiones.Count -gt 1)
    if ($script:Conexiones.Count -le 1) { $script:Marcadas.Clear() }
    foreach ($id in @($script:Marcadas.Keys)) { if (-not (Buscar-Conexion $id)) { $script:Marcadas.Remove($id) } }
    $grid.ClearSelection()
    if ($idSel) { foreach ($r in $grid.Rows) { if ($r.Tag -eq $idSel) { $r.Selected = $true } } }
    Actualizar-Estados
}

function Conexion-Seleccionada {
    if (-not $grid.SelectedRows.Count) { return $null }
    return Buscar-Conexion ([string]$grid.SelectedRows[0].Tag)
}

function Esta-EnCurso($c) { return (Esta-Activa $c) -or $script:Reintento.ContainsKey($c.Id) }

function Conexiones-Marcadas { return @($script:Conexiones | Where-Object { $script:Marcadas[$_.Id] }) }

function Actualizar-Boton {
    $c = Conexion-Seleccionada
    $hay = $null -ne $c
    $btnEditar.Enabled = $hay; $btnEliminar.Enabled = $hay
    $marcadas = Conexiones-Marcadas
    if ($marcadas.Count) {
        # Con tildes, los botones actúan sobre las tildadas
        $enCurso = @($marcadas | Where-Object { Esta-EnCurso $_ }).Count
        $libres = $marcadas.Count - $enCurso
        $btnConectar.Text = T 'btn_conectar_marcadas' $libres; $btnConectar.Enabled = ($libres -gt 0)
        $btnDesconMarcadas.Text = T 'btn_desconectar_marcadas' $enCurso; $btnDesconMarcadas.Enabled = ($enCurso -gt 0)
        $btnDesconMarcadas.Visible = $true
    } else {
        $btnDesconMarcadas.Visible = $false
        $btnConectar.Enabled = $hay
        if ($hay -and (Esta-EnCurso $c)) { $btnConectar.Text = T 'btn_desconectar' } else { $btnConectar.Text = T 'conectar' }
    }
}

$script:FuenteEstado = New-Object System.Drawing.Font('Segoe UI', 9, [System.Drawing.FontStyle]::Bold)

function Actualizar-Estados {
    $escuchando = $null
    foreach ($row in $grid.Rows) {
        $c = Buscar-Conexion ([string]$row.Tag)
        if (-not $c) { continue }
        # Estado interno (no depende del idioma) y texto a mostrar
        $estado = 'inactivo'; $texto = T 'estado_inactivo'; $color = [System.Drawing.Color]::Gray
        if (Esta-Activa $c) {
            $estado = 'activo'; $texto = T 'estado_activo'; $color = [System.Drawing.Color]::SeaGreen
            if ($c.Tuneles.Count) {
                if ($null -eq $escuchando) {
                    $escuchando = @([System.Net.NetworkInformation.IPGlobalProperties]::GetIPGlobalProperties().GetActiveTcpListeners() | ForEach-Object { $_.Port })
                }
                $alguno = $false
                foreach ($t in $c.Tuneles) { if ($escuchando -contains [int]$t.Split(':')[0]) { $alguno = $true; break } }
                if (-not $alguno) { $estado = 'conectando'; $texto = T 'estado_conectando'; $color = [System.Drawing.Color]::DarkOrange }
            }
        } elseif ($script:Reintento.ContainsKey($c.Id)) {
            $seg = [math]::Max(0, [int]($script:Reintento[$c.Id] - (Get-Date)).TotalSeconds)
            $estado = 'reconectando'; $texto = T 'estado_reconectando' $seg; $color = [System.Drawing.Color]::DarkOrange
        }
        $previo = $script:UltimoEstado[$c.Id]
        if ($estado -eq 'activo' -and $previo -and $previo -ne 'activo') {
            Avisar (T 'av_conectada' $c.Nombre)
            if ($row.Selected) { $row.Selected = $false }   # una vez conectada, se libera la selección
        }
        $script:UltimoEstado[$c.Id] = $estado
        $celda = $row.Cells['Estado']
        if ($celda.Value -ne $texto) { $celda.Value = $texto }
        $celda.Style.ForeColor = $color
        $celda.Style.SelectionForeColor = $color
        $celda.Style.Font = $script:FuenteEstado
        $row.Cells['Destino'].Value = Texto-Destino $c
    }
    Actualizar-Boton
}

# ---------------------------------------------------------------- Vigilancia (cada segundo)
function Revisar-Conexiones {
    foreach ($id in @($script:Procesos.Keys)) {
        $p = $script:Procesos[$id]
        if (-not $p.HasExited) { continue }
        $c = Buscar-Conexion $id
        $script:Procesos.Remove($id)
        if (-not $c) { continue }
        if ($script:Manual[$id]) { $script:Manual.Remove($id); Avisar (T 'av_desconectada' $c.Nombre); continue }

        $codigo = $null; try { $codigo = $p.ExitCode } catch { }
        # 0 = se escribió 'exit'; -1073741510 = se cerró la ventana a mano: no se reconecta
        if ($codigo -eq 0 -or $codigo -eq -1073741510) { Avisar (T 'av_cerrada_ventana' $c.Nombre); continue }
        $duro = ((Get-Date) - $script:Inicio[$id]).TotalSeconds
        $motivo = if ($codigo -eq 255) { T 'motivo_255' } else { T 'motivo_codigo' $codigo }

        if ($c.Reconectar) {
            if ($duro -lt $DuracionFalloRapido) { $script:Fallos[$id] = 1 + [int]$script:Fallos[$id] } else { $script:Fallos[$id] = 0 }
            if ($script:Fallos[$id] -ge $FallosRapidosMax) {
                $script:Fallos.Remove($id)
                Avisar (T 'av_fallo_max' $c.Nombre $FallosRapidosMax $motivo)
            } else {
                $script:Reintento[$id] = (Get-Date).AddSeconds($EsperaReconexion)
                Avisar (T 'av_cortada' $c.Nombre $motivo $EsperaReconexion)
            }
        } else {
            Avisar (T 'av_cerrada' $c.Nombre $motivo)
        }
    }
    foreach ($id in @($script:Reintento.Keys)) {
        if ((Get-Date) -ge $script:Reintento[$id]) {
            $script:Reintento.Remove($id)
            $c = Buscar-Conexion $id
            if ($c) { Conectar $c $true }
        }
    }
    Actualizar-Estados
}

$timer = New-Object System.Windows.Forms.Timer
$timer.Interval = 1000
$timer.Add_Tick({ Revisar-Conexiones })

# ---------------------------------------------------------------- Eventos
$grid.Add_SelectionChanged({ Actualizar-Boton })
$grid.Add_CellContentClick({
    param($s, $e)
    if ($e.RowIndex -ge 0 -and $grid.Columns[$e.ColumnIndex].Name -eq 'Marca') {
        $id = [string]$grid.Rows[$e.RowIndex].Tag
        if ($script:Marcadas[$id]) { $script:Marcadas.Remove($id) } else { $script:Marcadas[$id] = $true }
        $grid.Rows[$e.RowIndex].Cells['Marca'].Value = [bool]$script:Marcadas[$id]
        Actualizar-Boton
        return
    }
    if ($e.RowIndex -ge 0 -and $grid.Columns[$e.ColumnIndex].Name -eq 'Terminal') {
        $c = Buscar-Conexion ([string]$grid.Rows[$e.RowIndex].Tag)
        if ($c) { Abrir-Terminal $c; Recargar-Grilla }
    }
})
$grid.Add_ColumnHeaderMouseClick({
    param($s, $e)
    if ($grid.Columns[$e.ColumnIndex].Name -ne 'Marca') { return }
    $todas = ((Conexiones-Marcadas).Count -eq $script:Conexiones.Count)
    $script:Marcadas.Clear()
    if (-not $todas) { foreach ($c in $script:Conexiones) { $script:Marcadas[$c.Id] = $true } }
    foreach ($r in $grid.Rows) { $r.Cells['Marca'].Value = [bool]$script:Marcadas[[string]$r.Tag] }
    Actualizar-Boton
})

# Clic en una zona vacía (de la grilla o de la barra de botones): quita la selección
$quitarSeleccion = { param($s, $e)
    if ($s -eq $grid -and $grid.HitTest($e.X, $e.Y).Type -ne 'None') { return }
    $grid.ClearSelection(); Actualizar-Boton
}
$grid.Add_MouseDown($quitarSeleccion)
$panel.Add_MouseDown($quitarSeleccion)
$form.Add_Shown({ $grid.ClearSelection(); Actualizar-Boton })

$grid.Add_CellDoubleClick({
    param($s, $e)
    if ($e.RowIndex -ge 0 -and $grid.Columns[$e.ColumnIndex].Name -notin @('Terminal', 'Marca')) { $btnEditar.PerformClick() }
})

$btnAgregar.Add_Click({
    $n = Editar-Conexion $null
    if ($n) { [void]$script:Conexiones.Add($n); Guardar-Conexiones; Recargar-Grilla; Avisar (T 'av_agregada' $n.Nombre) }
})

$btnEditar.Add_Click({
    $c = Conexion-Seleccionada
    if (-not $c) { return }
    if (Editar-Conexion $c) {
        $script:Sesion.Remove($c.Id)
        Guardar-Conexiones; Recargar-Grilla
        if (Esta-Activa $c) { Avisar (T 'av_guardada_reco' $c.Nombre) }
        else { Avisar (T 'av_guardada' $c.Nombre) }
    }
})

$btnEliminar.Add_Click({
    $c = Conexion-Seleccionada
    if (-not $c) { return }
    $r = [System.Windows.Forms.MessageBox]::Show((T 'eliminar_msg' $c.Nombre), (T 'eliminar_tit'), 'YesNo', 'Question')
    if ($r -ne 'Yes') { return }
    if (Esta-Activa $c) { Desconectar $c }
    $script:Sesion.Remove($c.Id); $script:Reintento.Remove($c.Id)
    $script:Conexiones.Remove($c); Guardar-Conexiones; Recargar-Grilla
    Avisar (T 'av_eliminada' $c.Nombre)
})

$btnConectar.Add_Click({
    $marcadas = Conexiones-Marcadas
    if ($marcadas.Count) {
        $n = 0
        foreach ($c in $marcadas) {
            if (-not (Esta-EnCurso $c)) { $script:Fallos.Remove($c.Id); Avisar (T 'av_conectando' $c.Nombre); Conectar $c; $n++ }
        }
        if ($n -gt 1) { Avisar (T 'av_conectando_n' $n) }
    } else {
        $c = Conexion-Seleccionada
        if (-not $c) { return }
        if (Esta-EnCurso $c) { Desconectar $c }
        else { $script:Fallos.Remove($c.Id); Avisar (T 'av_conectando' $c.Nombre); Conectar $c }
    }
    $grid.ClearSelection()
    Actualizar-Estados
})

$btnDesconMarcadas.Add_Click({
    $n = 0
    foreach ($c in (Conexiones-Marcadas)) { if (Esta-EnCurso $c) { Desconectar $c; $n++ } }
    Avisar (T 'av_desconectando_n' $n)
    $grid.ClearSelection()
    Actualizar-Estados
})

# Exportar / importar
$mExportar.Add_Click({
    $d = New-Object System.Windows.Forms.SaveFileDialog
    $d.Filter = 'JSON (*.json)|*.json'; $d.FileName = T 'archivo_export'
    $hayPass = @($script:Conexiones | Where-Object { $_.PasswordCifrada }).Count -gt 0
    $conPass = $false
    if ($hayPass) {
        $r = [System.Windows.Forms.MessageBox]::Show((T 'exportar_pregunta'), (T 'exportar_tit'), 'YesNoCancel', 'Question')
        if ($r -eq 'Cancel') { return }
        $conPass = ($r -eq 'Yes')
    }
    if ($d.ShowDialog() -ne 'OK') { return }
    $lista = @($script:Conexiones | ForEach-Object { Convertir-ParaGuardar $_ $conPass })
    ConvertTo-Json -InputObject $lista -Depth 5 | Set-Content -Path $d.FileName -Encoding UTF8
    if ($conPass) { Avisar (T 'av_exportadas_pass' $lista.Count) }
    else { Avisar (T 'av_exportadas' $lista.Count) }
})

$mImportar.Add_Click({
    $d = New-Object System.Windows.Forms.OpenFileDialog
    $d.Filter = 'JSON (*.json)|*.json'
    if ($d.ShowDialog() -ne 'OK') { return }
    try { $datos = Get-Content $d.FileName -Raw -Encoding UTF8 | ConvertFrom-Json }
    catch { Mostrar-Mensaje (T 'err_json' $_.Exception.Message) (T 'importar_tit') 'Warning'; return }
    $cant = 0; $descartadas = 0
    foreach ($c in @($datos)) {
        if ($null -eq $c -or -not $c.Host -or -not $c.Nombre) { continue }
        $n = Normalizar-Conexion $c
        $n.Id = [guid]::NewGuid().ToString()
        if ($n.PasswordCifrada -and -not (Es-Descifrable $n.PasswordCifrada)) {
            $n.PasswordCifrada = ''       # cifrada en otra PC u otro usuario: no sirve acá
            $descartadas++
        }
        $base = $n.Nombre; $k = 2
        while ($script:Conexiones | Where-Object { $_.Nombre -eq $n.Nombre }) { $n.Nombre = "$base ($k)"; $k++ }
        [void]$script:Conexiones.Add($n); $cant++
    }
    Guardar-Conexiones; Recargar-Grilla
    if ($descartadas) { Avisar (T 'av_importadas_desc' $cant $descartadas) }
    else { Avisar (T 'av_importadas' $cant) }
})

$mSalir.Add_Click({ $form.Close() })

# Acerca de: autor, versión, enlaces y aviso de licencia (GPL v3)
function Mostrar-AcercaDe {
    $f = New-Object System.Windows.Forms.Form
    $f.Text = T 'acerca_tit'
    $f.FormBorderStyle = 'FixedDialog'; $f.MaximizeBox = $false; $f.MinimizeBox = $false
    $f.StartPosition = 'CenterParent'; $f.ClientSize = New-Object System.Drawing.Size(460, 370)
    $f.Font = New-Object System.Drawing.Font('Segoe UI', 9)

    $titulo = New-Object System.Windows.Forms.Label; $titulo.Text = 'SSH KeepAlive'
    $titulo.Font = New-Object System.Drawing.Font('Segoe UI', 14, [System.Drawing.FontStyle]::Bold)
    $titulo.Location = '20,15'; $titulo.AutoSize = $true; $f.Controls.Add($titulo)

    $ver = New-Object System.Windows.Forms.Label; $ver.Text = (T 'acerca_version' $AppVersion) + "  ·  Windows"
    $ver.ForeColor = [System.Drawing.Color]::DimGray; $ver.Location = '22,48'; $ver.AutoSize = $true; $f.Controls.Add($ver)

    $desc = New-Object System.Windows.Forms.Label; $desc.Text = T 'acerca_desc'
    $desc.Location = '22,75'; $desc.AutoSize = $true; $f.Controls.Add($desc)

    $copy = New-Object System.Windows.Forms.Label; $copy.Text = 'Copyright © 2026 Juan Manuel Filiberto'
    $copy.Location = '22,100'; $copy.AutoSize = $true; $f.Controls.Add($copy)

    function Enlace($etiqueta, $url, $y) {
        $l = New-Object System.Windows.Forms.Label; $l.Text = $etiqueta; $l.Location = "22,$y"; $l.AutoSize = $true; $f.Controls.Add($l)
        $k = New-Object System.Windows.Forms.LinkLabel; $k.Text = $url; $k.Location = "100,$y"; $k.AutoSize = $true
        $k.Tag = $url; $k.Add_LinkClicked({ param($s, $e) Start-Process $s.Tag }); $f.Controls.Add($k)
    }
    Enlace (T 'acerca_sitio') $UrlSitio 125
    Enlace (T 'acerca_github') $UrlGitHub 147

    $lic = New-Object System.Windows.Forms.Label; $lic.Text = (T 'acerca_licencia') + "`n`n" + (T 'acerca_garantia')
    $lic.Location = '22,180'; $lic.Size = '420,120'; $f.Controls.Add($lic)

    $vl = New-Object System.Windows.Forms.LinkLabel; $vl.Text = T 'acerca_ver_licencia'
    $vl.Location = '22,305'; $vl.AutoSize = $true; $vl.Add_LinkClicked({ Start-Process $UrlLicencia }); $f.Controls.Add($vl)

    $ok = New-Object System.Windows.Forms.Button; $ok.Text = T 'cerrar'; $ok.Location = '360,330'; $ok.Width = 80; $ok.DialogResult = 'OK'
    $f.Controls.Add($ok); $f.AcceptButton = $ok; $f.CancelButton = $ok
    [void]$f.ShowDialog()
}
$mAcerca.Add_Click({ Mostrar-AcercaDe })

# Idioma
$mEs.Add_Click({ Cambiar-Idioma 'es' })
$mEn.Add_Click({ Cambiar-Idioma 'en' })

# Aplicar a todas
function Aplicar-Todas([scriptblock]$cambio, [string]$texto) {
    foreach ($c in $script:Conexiones) { & $cambio $c }
    Guardar-Conexiones; Recargar-Grilla; Avisar $texto
}
$mRecoOn.Add_Click({  Aplicar-Todas { param($c) $c.Reconectar = $true }  (T 'todas_reco_on') })
$mRecoOff.Add_Click({ Aplicar-Todas { param($c) $c.Reconectar = $false } (T 'todas_reco_off') })
$mUserOn.Add_Click({  Aplicar-Todas { param($c) $c.GuardarUsuario = $true } (T 'todas_user_on') })
$mUserOff.Add_Click({
    if ([System.Windows.Forms.MessageBox]::Show((T 'todas_user_off_conf'), (T 'usuarios_tit'), 'YesNo', 'Warning') -ne 'Yes') { return }
    Aplicar-Todas { param($c) $c.GuardarUsuario = $false; $c.Usuario = '' } (T 'todas_user_off')
})
$mPassOn.Add_Click({
    if (-not $script:AskPassListo) { Mostrar-Mensaje (T 'pass_no_soportada_todas' $script:VersionSsh) (T 'pass_tit') 'Warning' }
    Aplicar-Todas { param($c) $c.GuardarPassword = $true } (T 'todas_pass_on')
})
$mPassOff.Add_Click({
    if ([System.Windows.Forms.MessageBox]::Show((T 'todas_pass_off_conf'), (T 'pass_tit'), 'YesNo', 'Warning') -ne 'Yes') { return }
    Aplicar-Todas { param($c) $c.GuardarPassword = $false; $c.PasswordCifrada = '' } (T 'todas_pass_off')
})

# Al cerrar
$form.Add_FormClosing({
    param($s, $e)
    $activas = @($script:Conexiones | Where-Object { Esta-Activa $_ })
    if ($activas.Count) {
        $r = [System.Windows.Forms.MessageBox]::Show((T 'salir_msg' $activas.Count), (T 'salir_tit'), 'YesNoCancel', 'Question')
        if ($r -eq 'Cancel') { $e.Cancel = $true; return }
        if ($r -eq 'Yes') { foreach ($c in $activas) { Desconectar $c } }
    }
    $timer.Stop()
})

# ---------------------------------------------------------------- Inicio
Cargar-Conexiones
Aplicar-Idioma
if ($script:AskPassListo) { Avisar (T 'listo_pass' $script:VersionSsh) }
else { Avisar (T 'listo_sin_pass' $script:VersionSsh) }
$timer.Start()
[void]$form.ShowDialog()
$timer.Dispose()
$form.Dispose()
