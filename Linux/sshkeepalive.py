#!/usr/bin/env python3
# -*- coding: utf-8 -*-
# SSH KeepAlive - Mantiene vivas tus conexiones y túneles SSH.
# Copyright (C) 2026  Juan Manuel Filiberto  <https://www.jmf.com.ar>
#
# This program is free software: you can redistribute it and/or modify
# it under the terms of the GNU General Public License as published by
# the Free Software Foundation, either version 3 of the License, or
# (at your option) any later version.
#
# This program is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
# GNU General Public License for more details.
#
# You should have received a copy of the GNU General Public License
# along with this program.  If not, see <https://www.gnu.org/licenses/>.
"""
SSH KeepAlive para Linux  v1.5.1  (2026-12-08)
Desarrollado por Juan Manuel Filiberto - https://www.jmf.com.ar - 2026-12-08
GitHub: https://github.com/jmfSoporteIT/sshkeepalive
Documentación e historial de versiones: SSHKeepAlive-Linux.md

Mantiene abiertas tus conexiones SSH (con túneles o sin ellos).
- Las conexiones se guardan en ~/.config/sshkeepalive/conexiones.json
- El usuario y la contraseña se guardan sólo si lo indicás en cada conexión.
- Las contraseñas se guardan cifradas (AES-256 con openssl). La clave de cifrado
  vive en el llavero del sistema (GNOME Keyring / KWallet, vía secret-tool), así
  que sólo tu usuario, en esta PC, las puede descifrar.

Idioma: Español / English, desde el menú "Idioma / Language".

Requisitos: python3, python3-tk, openssh-client. Para contraseñas guardadas:
libsecret-tools (secret-tool) y openssl.
"""

import json
import os
import re
import secrets
import shlex
import shutil
import signal
import subprocess
import sys
import time
import uuid
import webbrowser

APP_VERSION = "1.5.1"
URL_SITIO = "https://www.jmf.com.ar"
URL_GITHUB = "https://github.com/jmfSoporteIT/sshkeepalive"
URL_LICENCIA = "https://www.gnu.org/licenses/gpl-3.0.html"
APP_ID = "sshkeepalive"

# ---------------------------------------------------------------- Configuración
KEEPALIVE_SEGUNDOS = 30       # cada cuánto manda una señal al servidor
KEEPALIVE_INTENTOS = 3        # señales sin respuesta antes de dar la conexión por caída
ESPERA_RECONEXION = 5         # segundos antes de reconectar
FALLOS_RAPIDOS_MAX = 3        # reconexiones fallidas seguidas antes de rendirse
DURACION_FALLO_RAPIDO = 15    # si se cae antes de estos segundos, cuenta como fallo

CONFIG_DIR = os.path.join(os.environ.get("XDG_CONFIG_HOME") or os.path.expanduser("~/.config"), APP_ID)
CONFIG_FILE = os.path.join(CONFIG_DIR, "conexiones.json")
AJUSTES_FILE = os.path.join(CONFIG_DIR, "ajustes.json")
ASKPASS_SH = os.path.join(CONFIG_DIR, "askpass.sh")
RUNTIME_DIR = os.path.join(os.environ.get("XDG_RUNTIME_DIR") or "/tmp", f"{APP_ID}-{os.getuid()}")
SCRIPT = os.path.abspath(__file__)

TERMINALES = [
    # (ejecutable, prefijo de argumentos, el comando va como un solo texto)
    ("x-terminal-emulator", ["-e"], False),
    ("gnome-terminal", ["--"], False),
    ("konsole", ["-e"], False),
    ("xfce4-terminal", ["-x"], False),
    ("qterminal", ["-e"], True),
    ("mate-terminal", ["-x"], False),
    ("tilix", ["-e"], True),
    ("terminator", ["-x"], False),
    ("alacritty", ["-e"], False),
    ("kitty", [], False),
    ("xterm", ["-e"], False),
]


# ---------------------------------------------------------------- Textos (es / en)
TEXTOS = {
    "es": {
        'archivo_export': 'conexiones-ssh.json',
        'av_agregada': "Conexión '{0}' agregada.",
        'av_cerrada': "'{0}' se cerró ({1}).",
        'av_cerrada_ventana': "'{0}' cerrada desde su ventana.",
        'av_conectada': "'{0}' conectada.",
        'av_conectando': "Conectando '{0}'...",
        'av_conectando_n': 'Conectando {0} conexiones...',
        'av_cortada': "'{0}' se cortó ({1}). Reconectando en {2} s...",
        'av_desconectada': "'{0}' desconectada.",
        'av_desconectando_n': 'Desconectando {0} conexión(es)...',
        'av_eliminada': "Conexión '{0}' eliminada.",
        'av_exportadas': 'Exportadas {0} conexiones (sin contraseñas).',
        'av_exportadas_pass': 'Exportadas {0} conexiones, con contraseñas cifradas (sólo válidas en esta PC).',
        'av_fallo_max': "'{0}' falló {1} veces seguidas ({2}). Reconexión detenida.",
        'av_guardada': "'{0}' guardada.",
        'av_guardada_reco': "'{0}' guardada. Los cambios se aplican al reconectar.",
        'av_importadas': 'Importadas {0} conexiones.',
        'av_importadas_desc': 'Importadas {0} conexiones. {1} contraseña(s) descartada(s): fueron cifradas en otra PC o con otro usuario.',
        'av_terminal': 'Terminal: {0}.',
        'btn_agregar': 'Agregar',
        'btn_conectar_marcadas': 'Conectar marcadas ({0})',
        'btn_desconectar': 'Desconectar',
        'btn_desconectar_marcadas': 'Desconectar marcadas ({0})',
        'btn_editar': 'Editar',
        'btn_eliminar': 'Eliminar',
        'btn_terminal': 'Terminal',
        'cancelar': 'Cancelar',
        'col_destino': 'Destino',
        'col_estado': 'Estado',
        'col_marca_tip': 'Tildá varias para conectarlas o desconectarlas juntas. Clic aquí: todas / ninguna',
        'col_nombre': 'Nombre',
        'col_opciones': 'Opciones',
        'col_tuneles': 'Túneles',
        'conectar': 'Conectar',
        'contrasena': 'Contraseña',
        'cred_titulo': 'Conectar: {0}',
        'datos': 'Datos: {0}',
        'datos_tip': 'Clic para abrir la carpeta',
        'editar_titulo': 'Editar conexión',
        'eliminar_msg': "¿Eliminar la conexión '{0}'?",
        'eliminar_tit': 'Eliminar',
        'err_cifrar': 'No se pudo cifrar: {0}',
        'err_host': 'Falta el host.',
        'err_interno': 'Error interno: {0}',
        'err_json': 'El archivo no es un JSON válido.\n{0}',
        'err_leer': 'No se pudo leer {0}\n{1}',
        'err_no_ssh': 'No se encontró ssh.\n\nInstalalo con:  sudo apt install openssh-client',
        'err_no_terminal': 'No se encontró ninguna terminal gráfica (gnome-terminal, konsole, xfce4-terminal, xterm...).',
        'err_nombre': 'Falta el nombre.',
        'err_puerto': 'El puerto debe ser un número entre 1 y 65535.',
        'err_run': 'No se pudo leer la conexión: {0}',
        'err_tunel': 'Túnel inválido: {0}',
        'err_usuario_vacio': 'Marcaste "Guardar usuario" pero el usuario está vacío.',
        'estado_activo': 'Activo',
        'estado_conectando': 'Conectando',
        'estado_inactivo': 'Inactivo',
        'estado_reconectando': 'Reconectando ({0} s)',
        'exportar_dlg_tit': 'Exportar conexiones',
        'exportar_pregunta': '¿Incluir las contraseñas guardadas en el archivo?\n\nVan cifradas y sólo se pueden usar en ESTA PC con TU usuario (sirve como backup).\nEn otra PC o con otro usuario se descartan al importar.\n\nIgual, guardá el archivo en un lugar seguro.',
        'exportar_tit': 'Exportar',
        'falta_tk': 'Falta Tkinter. Instalalo con:  sudo apt install python3-tk',
        'falta_usuario': 'Ingresá el usuario.',
        'guardar': 'Guardar',
        'guardar_pass': 'Guardar contraseña (cifrada)',
        'guardar_usuario': 'Guardar usuario',
        'host': 'Host o IP',
        'idioma_cambiado': 'Idioma: Español.',
        'menu_ayuda': 'Ayuda',
        'menu_acerca': 'Acerca de SSH KeepAlive',
        'acerca_tit': 'Acerca de SSH KeepAlive',
        'acerca_desc': 'Mantiene vivas tus conexiones y túneles SSH.',
        'acerca_version': 'Versión {0}',
        'acerca_licencia': 'Este programa es software libre: podés redistribuirlo y/o modificarlo bajo los términos de la Licencia Pública General GNU (GPL) versión 3 o, a tu elección, cualquier versión posterior.',
        'acerca_garantia': 'Se distribuye SIN NINGUNA GARANTÍA. Para más detalles, consultá la licencia.',
        'acerca_ver_licencia': 'Ver la licencia (GPL v3)',
        'acerca_sitio': 'Sitio web:',
        'acerca_github': 'GitHub:',
        'cerrar': 'Cerrar',
        'clave_ssh': 'Clave SSH',
        'examinar': 'Examinar...',
        'clave_ayuda': 'Opcional. Archivo de la clave privada (ej. ~/.ssh/id_ed25519). Con clave no se pide contraseña.',
        'clave_dlg_tit': 'Elegir la clave privada SSH',
        'err_clave': 'No existe el archivo de clave: {0}',
        'op_clave': 'Clave',
        'importar_dlg_tit': 'Importar conexiones',
        'importar_tit': 'Importar',
        'listo_pass': 'Listo. ssh {0}: las contraseñas guardadas se usan automáticamente.',
        'listo_sin_llavero': 'Listo. Sin llavero (secret-tool) u openssl: las contraseñas las pide ssh en su ventana.',
        'listo_sin_pass': 'Listo. ssh {0}: las contraseñas las pide ssh en su ventana (para usarlas guardadas hace falta OpenSSH 8.4+).',
        'menu_archivo': 'Archivo',
        'menu_elegir_terminal': 'Elegir terminal...',
        'menu_exportar': 'Exportar conexiones (JSON)...',
        'menu_importar': 'Importar conexiones (JSON)...',
        'menu_opciones': 'Opciones',
        'menu_pass_off': 'No guardar contraseña (borra las guardadas)',
        'menu_pass_on': 'Guardar contraseña (se pide y guarda al conectar)',
        'menu_reco_off': 'Desactivar reconexión automática',
        'menu_reco_on': 'Activar reconexión automática',
        'menu_salir': 'Salir',
        'menu_todas': 'Aplicar a todas',
        'menu_user_off': 'No guardar usuario (borra los guardados)',
        'menu_user_on': 'Guardar usuario (se pide y guarda al conectar)',
        'motivo_255': 'contraseña incorrecta, puerto ocupado o sin red',
        'motivo_codigo': 'código {0}',
        'nombre': 'Nombre',
        'nota_pass_vacia': 'Vacía: la pide ssh en su ventana (o usa tu clave SSH).',
        'nueva_titulo': 'Nueva conexión',
        'op_contrasena': 'Contraseña',
        'op_reconecta': 'Reconecta',
        'op_solo': 'Sólo túnel',
        'op_usuario': 'Usuario',
        'pass_guardada': 'Hay una guardada. Dejá vacío para conservarla.',
        'pass_no_disponible': 'No disponible: falta secret-tool/openssl o OpenSSH 8.4+.',
        'pass_no_soportada': 'Tu ssh ({0}) no permite usarla automáticamente.',
        'pass_no_soportada_todas': 'Tu versión de ssh ({0}) no permite usar contraseñas guardadas. Hace falta OpenSSH 8.4 o superior.',
        'pass_requisitos': 'Para usar contraseñas guardadas hace falta OpenSSH 8.4+, secret-tool (sudo apt install libsecret-tools) y openssl.',
        'pass_tit': 'Contraseñas',
        'pedir': '(pedir)',
        'puerto': 'Puerto',
        'reconexion': 'Reconexión automática',
        'revisar_datos': 'Revisá los datos',
        'salir_msg': 'Hay {0} conexión(es) activa(s).\n\nSí: cerrarlas\nNo: dejarlas abiertas (sin reconexión automática)\nCancelar: volver',
        'salir_tit': 'Salir',
        'solo_tunel': 'Sólo túnel (sin terminal, -N)',
        'terminal_auto': 'Automática',
        'terminal_elegir_msg': 'Terminal que se usa para abrir las conexiones:',
        'terminal_tit': 'Terminal',
        'todas_pass_off': 'Contraseñas guardadas borradas.',
        'todas_pass_off_conf': 'Se borrarán las contraseñas guardadas de todas las conexiones. ¿Seguir?',
        'todas_pass_on': 'Se guardará la contraseña de todas (se pide al conectar si falta).',
        'todas_reco_off': 'Reconexión automática desactivada en todas.',
        'todas_reco_on': 'Reconexión automática activada en todas.',
        'todas_user_off': 'Usuarios guardados borrados.',
        'todas_user_off_conf': 'Se borrarán los usuarios guardados de todas las conexiones. ¿Seguir?',
        'todas_user_on': 'Se guardará el usuario de todas (se pide al conectar si falta).',
        'tuneles': 'Túneles',
        'tuneles_ayuda': 'Uno por línea: puertoLocal:host:puertoRemoto (ej. 8181:127.0.0.1:81)',
        'usuario': 'Usuario',
        'usuario_distinto_msg': "El usuario escrito en Host ('{0}') no coincide con el del campo Usuario ('{1}').\n\nCorregí uno de los dos (en Host alcanza con dejar sólo la IP o el nombre).",
        'usuario_distinto_tit': 'Usuario distinto',
        'usuarios_tit': 'Usuarios',
    },
    "en": {
        'archivo_export': 'ssh-connections.json',
        'av_agregada': "Connection '{0}' added.",
        'av_cerrada': "'{0}' closed ({1}).",
        'av_cerrada_ventana': "'{0}' closed from its window.",
        'av_conectada': "'{0}' connected.",
        'av_conectando': "Connecting '{0}'...",
        'av_conectando_n': 'Connecting {0} connections...',
        'av_cortada': "'{0}' dropped ({1}). Reconnecting in {2} s...",
        'av_desconectada': "'{0}' disconnected.",
        'av_desconectando_n': 'Disconnecting {0} connection(s)...',
        'av_eliminada': "Connection '{0}' deleted.",
        'av_exportadas': 'Exported {0} connections (without passwords).',
        'av_exportadas_pass': 'Exported {0} connections, with encrypted passwords (valid on this PC only).',
        'av_fallo_max': "'{0}' failed {1} times in a row ({2}). Reconnection stopped.",
        'av_guardada': "'{0}' saved.",
        'av_guardada_reco': "'{0}' saved. Changes apply on reconnect.",
        'av_importadas': 'Imported {0} connections.',
        'av_importadas_desc': 'Imported {0} connections. {1} password(s) discarded: they were encrypted on another PC or user.',
        'av_terminal': 'Terminal: {0}.',
        'btn_agregar': 'Add',
        'btn_conectar_marcadas': 'Connect checked ({0})',
        'btn_desconectar': 'Disconnect',
        'btn_desconectar_marcadas': 'Disconnect checked ({0})',
        'btn_editar': 'Edit',
        'btn_eliminar': 'Delete',
        'btn_terminal': 'Terminal',
        'cancelar': 'Cancel',
        'col_destino': 'Target',
        'col_estado': 'Status',
        'col_marca_tip': 'Check several to connect or disconnect them together. Click here: all / none',
        'col_nombre': 'Name',
        'col_opciones': 'Options',
        'col_tuneles': 'Tunnels',
        'conectar': 'Connect',
        'contrasena': 'Password',
        'cred_titulo': 'Connect: {0}',
        'datos': 'Data: {0}',
        'datos_tip': 'Click to open the folder',
        'editar_titulo': 'Edit connection',
        'eliminar_msg': "Delete connection '{0}'?",
        'eliminar_tit': 'Delete',
        'err_cifrar': 'Could not encrypt: {0}',
        'err_host': 'Host is missing.',
        'err_interno': 'Internal error: {0}',
        'err_json': 'The file is not valid JSON.\n{0}',
        'err_leer': 'Could not read {0}\n{1}',
        'err_no_ssh': 'ssh was not found.\n\nInstall it with:  sudo apt install openssh-client',
        'err_no_terminal': 'No graphical terminal was found (gnome-terminal, konsole, xfce4-terminal, xterm...).',
        'err_nombre': 'Name is missing.',
        'err_puerto': 'Port must be a number between 1 and 65535.',
        'err_run': 'Could not read the connection: {0}',
        'err_tunel': 'Invalid tunnel: {0}',
        'err_usuario_vacio': '"Save username" is checked but the username is empty.',
        'estado_activo': 'Active',
        'estado_conectando': 'Connecting',
        'estado_inactivo': 'Inactive',
        'estado_reconectando': 'Reconnecting ({0} s)',
        'exportar_dlg_tit': 'Export connections',
        'exportar_pregunta': 'Include the saved passwords in the file?\n\nThey are encrypted and can only be used on THIS PC with YOUR user (useful as a backup).\nOn another PC or user they are discarded when importing.\n\nStill, keep the file somewhere safe.',
        'exportar_tit': 'Export',
        'falta_tk': 'Tkinter is missing. Install it with:  sudo apt install python3-tk',
        'falta_usuario': 'Enter the username.',
        'guardar': 'Save',
        'guardar_pass': 'Save password (encrypted)',
        'guardar_usuario': 'Save username',
        'host': 'Host or IP',
        'idioma_cambiado': 'Language: English.',
        'menu_ayuda': 'Help',
        'menu_acerca': 'About SSH KeepAlive',
        'acerca_tit': 'About SSH KeepAlive',
        'acerca_desc': 'Keeps your SSH connections and tunnels alive.',
        'acerca_version': 'Version {0}',
        'acerca_licencia': 'This program is free software: you can redistribute it and/or modify it under the terms of the GNU General Public License (GPL) version 3 or, at your option, any later version.',
        'acerca_garantia': 'It comes with ABSOLUTELY NO WARRANTY. See the license for details.',
        'acerca_ver_licencia': 'View the license (GPL v3)',
        'acerca_sitio': 'Website:',
        'acerca_github': 'GitHub:',
        'cerrar': 'Close',
        'clave_ssh': 'SSH key',
        'examinar': 'Browse...',
        'clave_ayuda': 'Optional. Private key file (e.g. ~/.ssh/id_ed25519). With a key, no password is asked.',
        'clave_dlg_tit': 'Choose the SSH private key',
        'err_clave': 'Key file not found: {0}',
        'op_clave': 'Key',
        'importar_dlg_tit': 'Import connections',
        'importar_tit': 'Import',
        'listo_pass': 'Ready. ssh {0}: saved passwords are used automatically.',
        'listo_sin_llavero': 'Ready. No keyring (secret-tool) or openssl: ssh asks for passwords in its window.',
        'listo_sin_pass': 'Ready. ssh {0}: ssh asks for passwords in its window (saved passwords need OpenSSH 8.4+).',
        'menu_archivo': 'File',
        'menu_elegir_terminal': 'Choose terminal...',
        'menu_exportar': 'Export connections (JSON)...',
        'menu_importar': 'Import connections (JSON)...',
        'menu_opciones': 'Options',
        'menu_pass_off': "Don't save password (clears saved ones)",
        'menu_pass_on': 'Save password (asked and saved on connect)',
        'menu_reco_off': 'Disable auto-reconnect',
        'menu_reco_on': 'Enable auto-reconnect',
        'menu_salir': 'Exit',
        'menu_todas': 'Apply to all',
        'menu_user_off': "Don't save username (clears saved ones)",
        'menu_user_on': 'Save username (asked and saved on connect)',
        'motivo_255': 'wrong password, port in use or no network',
        'motivo_codigo': 'code {0}',
        'nombre': 'Name',
        'nota_pass_vacia': 'Empty: ssh will ask in its window (or use your SSH key).',
        'nueva_titulo': 'New connection',
        'op_contrasena': 'Password',
        'op_reconecta': 'Reconnects',
        'op_solo': 'Tunnel only',
        'op_usuario': 'Username',
        'pass_guardada': 'One is saved. Leave empty to keep it.',
        'pass_no_disponible': 'Not available: secret-tool/openssl or OpenSSH 8.4+ is missing.',
        'pass_no_soportada': "Your ssh ({0}) can't use it automatically.",
        'pass_no_soportada_todas': 'Your ssh version ({0}) cannot use saved passwords. OpenSSH 8.4 or later is required.',
        'pass_requisitos': 'Saved passwords need OpenSSH 8.4+, secret-tool (sudo apt install libsecret-tools) and openssl.',
        'pass_tit': 'Passwords',
        'pedir': '(ask)',
        'puerto': 'Port',
        'reconexion': 'Auto-reconnect',
        'revisar_datos': 'Check the data',
        'salir_msg': 'There are {0} active connection(s).\n\nYes: close them\nNo: leave them open (without auto-reconnect)\nCancel: go back',
        'salir_tit': 'Exit',
        'solo_tunel': 'Tunnel only (no terminal, -N)',
        'terminal_auto': 'Automatic',
        'terminal_elegir_msg': 'Terminal used to open the connections:',
        'terminal_tit': 'Terminal',
        'todas_pass_off': 'Saved passwords cleared.',
        'todas_pass_off_conf': 'Saved passwords will be cleared from all connections. Continue?',
        'todas_pass_on': 'Password will be saved for all (asked on connect if missing).',
        'todas_reco_off': 'Auto-reconnect disabled for all.',
        'todas_reco_on': 'Auto-reconnect enabled for all.',
        'todas_user_off': 'Saved usernames cleared.',
        'todas_user_off_conf': 'Saved usernames will be cleared from all connections. Continue?',
        'todas_user_on': 'Username will be saved for all (asked on connect if missing).',
        'tuneles': 'Tunnels',
        'tuneles_ayuda': 'One per line: localPort:host:remotePort (e.g. 8181:127.0.0.1:81)',
        'usuario': 'Username',
        'usuario_distinto_msg': "The username typed in Host ('{0}') doesn't match the Username field ('{1}').\n\nFix one of them (in Host, the IP or name alone is enough).",
        'usuario_distinto_tit': 'Different username',
        'usuarios_tit': 'Usernames',
    },
}

IDIOMA = "es"


def idioma_inicial():
    """El idioma guardado en ajustes.json; si no hay, el del sistema (español si es "es", si no inglés)."""
    try:
        with open(AJUSTES_FILE, encoding="utf-8") as f:
            i = json.load(f).get("idioma")
        if i in TEXTOS:
            return i
    except Exception:
        pass
    lang = os.environ.get("LC_ALL") or os.environ.get("LC_MESSAGES") or os.environ.get("LANG") or ""
    return "es" if lang.lower().startswith("es") else "en"


def t(clave, *args):
    txt = TEXTOS[IDIOMA].get(clave) or TEXTOS["es"].get(clave) or clave
    return txt.format(*args) if args else txt


IDIOMA = idioma_inicial()


def asegurar_dir(ruta):
    os.makedirs(ruta, mode=0o700, exist_ok=True)


# ---------------------------------------------------------------- Cifrado (llavero + openssl)
def secret_tool():
    return shutil.which("secret-tool")


def clave_maestra(crear=False):
    """Devuelve la clave maestra guardada en el llavero; la crea si se pide."""
    st = secret_tool()
    if not st:
        return None
    try:
        r = subprocess.run([st, "lookup", "app", APP_ID, "key", "master"],
                           capture_output=True, text=True, timeout=15)
        if r.returncode == 0 and r.stdout.strip():
            return r.stdout.strip()
        if not crear:
            return None
        nueva = secrets.token_hex(32)
        r = subprocess.run([st, "store", "--label=SSH KeepAlive", "app", APP_ID, "key", "master"],
                           input=nueva, text=True, capture_output=True, timeout=30)
        return nueva if r.returncode == 0 else None
    except Exception:
        return None


def _openssl(datos, descifrar, clave):
    env = dict(os.environ, SSHKA_K=clave)
    cmd = ["openssl", "enc", "-aes-256-cbc", "-pbkdf2", "-iter", "200000", "-a", "-A", "-pass", "env:SSHKA_K"]
    if descifrar:
        cmd.insert(2, "-d")
    else:
        cmd.insert(2, "-salt")
    r = subprocess.run(cmd, input=datos.encode(), capture_output=True, env=env, timeout=15)
    if r.returncode != 0:
        raise ValueError("openssl falló")
    return r.stdout.decode()


def cifrar(texto):
    clave = clave_maestra(crear=True)
    if not clave:
        raise RuntimeError("No hay llavero disponible")
    return _openssl(texto, False, clave).strip()


def descifrar(cifrado, clave=None):
    clave = clave or clave_maestra()
    if not clave:
        raise RuntimeError("No hay llavero disponible")
    return _openssl(cifrado + "\n", True, clave)


def es_descifrable(cifrado):
    if not cifrado:
        return False
    try:
        descifrar(cifrado)
        return True
    except Exception:
        return False


# ---------------------------------------------------------------- Modo askpass (lo llama ssh)
def modo_askpass(args):
    prompt = " ".join(args).lower()
    if "password" not in prompt and "contrase" not in prompt:
        return 1
    enc = os.environ.get("SSHKA_PASS")
    if not enc:
        return 1
    try:
        sys.stdout.write(descifrar(enc) + "\n")
        sys.stdout.flush()
        return 0
    except Exception:
        return 1


# ---------------------------------------------------------------- Modo runner (corre dentro de la terminal)
def modo_run(spec_path):
    """Lee la especificación, lanza ssh y registra pid y código de salida."""
    try:
        with open(spec_path, encoding="utf-8") as f:
            spec = json.load(f)
    except Exception as e:
        print(t("err_run", e))
        time.sleep(5)
        return 1
    estado_path = spec["estado"]
    pass_enc = spec.pop("pass", "")
    with open(spec_path, "w", encoding="utf-8") as f:   # borra la contraseña del archivo
        json.dump(spec, f)
    try:
        os.remove(spec_path)
    except OSError:
        pass

    sys.stdout.write(f"\033]0;{spec['titulo']}\007")   # título de la ventana
    sys.stdout.flush()

    env = dict(os.environ)
    if pass_enc:
        env.update(SSH_ASKPASS=ASKPASS_SH, SSH_ASKPASS_REQUIRE="force",
                   DISPLAY=os.environ.get("DISPLAY", ":0"), SSHKA_PASS=pass_enc)

    def escribir_estado(rc):
        try:
            with open(estado_path, "w", encoding="utf-8") as f:
                json.dump({"pid": os.getpid(), "rc": rc}, f)
        except OSError:
            pass

    escribir_estado(None)
    hijo = subprocess.Popen(spec["args"], env=env)

    def terminar(signum, _frame):
        try:
            hijo.terminate()
            hijo.wait(timeout=5)
        except Exception:
            hijo.kill()
        escribir_estado("manual" if signum == signal.SIGTERM else "cerrada")
        os._exit(0)

    signal.signal(signal.SIGTERM, terminar)
    signal.signal(signal.SIGHUP, terminar)
    rc = hijo.wait()
    escribir_estado(rc)
    return rc


# ---------------------------------------------------------------- A partir de acá, la interfaz
def main_gui():
    global IDIOMA
    IDIOMA = idioma_inicial()
    try:
        import tkinter as tk
        from tkinter import ttk, messagebox, filedialog
    except ImportError:
        print(t("falta_tk"))
        return 1

    asegurar_dir(CONFIG_DIR)
    asegurar_dir(RUNTIME_DIR)

    ssh_exe = shutil.which("ssh")
    root = tk.Tk()
    root.withdraw()
    if not ssh_exe:
        messagebox.showerror("SSH KeepAlive", t("err_no_ssh"))
        return 1

    # Versión de ssh: SSH_ASKPASS_REQUIRE=force existe desde OpenSSH 8.4
    version_ssh = "?"
    soporta_askpass = False
    try:
        r = subprocess.run([ssh_exe, "-V"], capture_output=True, text=True)
        m = re.search(r"OpenSSH_(\d+)\.(\d+)", r.stderr + r.stdout)
        if m:
            may, men = int(m.group(1)), int(m.group(2))
            version_ssh = f"{may}.{men}"
            soporta_askpass = may > 8 or (may == 8 and men >= 4)
    except Exception:
        pass

    tiene_llavero = bool(secret_tool()) and bool(shutil.which("openssl"))
    passwords_ok = soporta_askpass and tiene_llavero
    if passwords_ok:
        with open(ASKPASS_SH, "w", encoding="utf-8") as f:
            f.write(f"#!/bin/sh\nexec {shlex.quote(sys.executable)} {shlex.quote(SCRIPT)} --askpass \"$@\"\n")
        os.chmod(ASKPASS_SH, 0o700)

    # ---------------- Datos
    conexiones = []
    estado = {
        "proc": {},      # id -> {"pid", "estado_path", "inicio"}
        "marcadas": set(),   # ids tildados para conectar/desconectar en grupo
        "ultimo": {},        # id -> último estado mostrado (para avisar al quedar conectada)
        "manual": set(),
        "fallos": {},
        "reintento": {},
        "sesion": {},    # id -> {"usuario", "pass"} sólo en memoria
    }

    def ajustes_cargar():
        try:
            with open(AJUSTES_FILE, encoding="utf-8") as f:
                return json.load(f)
        except Exception:
            return {}

    ajustes = ajustes_cargar()

    def ajustes_guardar():
        with open(AJUSTES_FILE, "w", encoding="utf-8") as f:
            json.dump(ajustes, f, ensure_ascii=False, indent=2)

    def nueva_conexion():
        return {"Id": str(uuid.uuid4()), "Nombre": "", "Host": "", "Puerto": 22,
                "Usuario": "", "GuardarUsuario": False,
                "PasswordCifrada": "", "GuardarPassword": False,
                "Tuneles": [], "SoloTunel": False, "Reconectar": True, "ClaveSSH": ""}

    def normalizar(c):
        n = nueva_conexion()
        if c.get("Id"):
            n["Id"] = str(c["Id"])
        n["Nombre"] = str(c.get("Nombre") or "")
        n["Host"] = str(c.get("Host") or "")
        try:
            n["Puerto"] = int(c.get("Puerto") or 22)
        except (TypeError, ValueError):
            n["Puerto"] = 22
        n["GuardarUsuario"] = bool(c.get("GuardarUsuario"))
        n["GuardarPassword"] = bool(c.get("GuardarPassword"))
        n["SoloTunel"] = bool(c.get("SoloTunel"))
        n["ClaveSSH"] = str(c.get("ClaveSSH") or "")
        if c.get("Reconectar") is not None:
            n["Reconectar"] = bool(c.get("Reconectar"))
        if n["GuardarUsuario"]:
            n["Usuario"] = str(c.get("Usuario") or "")
        if n["GuardarPassword"]:
            n["PasswordCifrada"] = str(c.get("PasswordCifrada") or "")
        n["Tuneles"] = [str(x).strip() for x in (c.get("Tuneles") or []) if str(x).strip()]
        return n

    def para_guardar(c, con_pass):
        o = dict(c)
        if not c["GuardarUsuario"]:
            o["Usuario"] = ""
        if not (c["GuardarPassword"] and con_pass):
            o["PasswordCifrada"] = ""
        return o

    def cargar():
        conexiones.clear()
        if not os.path.exists(CONFIG_FILE):
            return
        try:
            with open(CONFIG_FILE, encoding="utf-8") as f:
                datos = json.load(f)
            for c in datos if isinstance(datos, list) else [datos]:
                if isinstance(c, dict) and c.get("Host"):
                    conexiones.append(normalizar(c))
        except Exception as e:
            messagebox.showwarning("SSH KeepAlive", t("err_leer", CONFIG_FILE, e))

    def guardar():
        tmp = CONFIG_FILE + ".tmp"
        with open(tmp, "w", encoding="utf-8") as f:
            json.dump([para_guardar(c, True) for c in conexiones], f, ensure_ascii=False, indent=2)
        os.chmod(tmp, 0o600)
        os.replace(tmp, CONFIG_FILE)

    def buscar(cid):
        for c in conexiones:
            if c["Id"] == cid:
                return c
        return None

    # ---------------- Ventana principal
    root.title(f"SSH KeepAlive v{APP_VERSION}")
    root.geometry("980x440")
    root.minsize(720, 300)

    menubar = tk.Menu(root)       # los menús se arman en construir_menus()
    root.config(menu=menubar)
    v_idioma = tk.StringVar(value=IDIOMA)

    marco = ttk.Frame(root)
    marco.pack(fill="both", expand=True)
    columnas = ("marca", "nombre", "destino", "tuneles", "opciones", "estado", "terminal")
    tree = ttk.Treeview(marco, columns=columnas, show="headings", selectmode="browse")
    for col, titulo, ancho in (("marca", "✓", 34), ("nombre", "", 160), ("destino", "", 200), ("tuneles", "", 120),
                               ("opciones", "", 160), ("estado", "", 150), ("terminal", "", 90)):
        tree.heading(col, text=titulo)
        tree.column(col, width=ancho, stretch=(col != "marca"),
                    anchor="center" if col in ("marca", "estado", "terminal") else "w")
    # Selección celeste claro, para que se sigan leyendo los estados
    estilo = ttk.Style(root)
    estilo.map("Treeview", background=[("selected", "#d6eafc")], foreground=[("selected", "black")])
    sb = ttk.Scrollbar(marco, orient="vertical", command=tree.yview)
    tree.configure(yscrollcommand=sb.set)
    tree.pack(side="left", fill="both", expand=True)
    sb.pack(side="right", fill="y")
    tree.tag_configure("activo", foreground="#2e8b57")
    tree.tag_configure("conectando", foreground="#d2691e")
    tree.tag_configure("reconectando", foreground="#d2691e")
    tree.tag_configure("inactivo", foreground="#808080")

    botones = ttk.Frame(root, padding=(8, 6))
    botones.pack(fill="x")
    b_agregar = ttk.Button(botones)
    b_editar = ttk.Button(botones)
    b_eliminar = ttk.Button(botones)
    b_conectar = ttk.Button(botones, width=26)
    b_desc_marcadas = ttk.Button(botones, width=26)
    b_terminal = ttk.Button(botones)
    for b in (b_agregar, b_editar, b_eliminar, b_conectar, b_terminal):
        b.pack(side="left", padx=3)

    # Pie: avisos a la izquierda, ruta del archivo de datos a la derecha
    pie = ttk.Frame(root, relief="sunken", padding=(6, 2))
    pie.pack(fill="x", side="bottom")
    # La ruta se empaqueta primero para que nunca quede tapada por un aviso largo
    lbl_datos = tk.Label(pie, fg="#1a5fb4", cursor="hand2")
    lbl_datos.pack(side="right")
    lbl_aviso = ttk.Label(pie, text="", anchor="w")
    lbl_aviso.pack(side="left", fill="x", expand=True)

    def abrir_carpeta(_e=None):
        if shutil.which("xdg-open"):
            subprocess.Popen(["xdg-open", CONFIG_DIR], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

    lbl_datos.bind("<Button-1>", abrir_carpeta)

    def avisar(texto):
        lbl_aviso.config(text=f"{time.strftime('%H:%M:%S')}  {texto}")

    # ---------------- Utilidades de estado
    def pid_vivo(pid):
        try:
            os.kill(pid, 0)
            return True
        except ProcessLookupError:
            return False
        except PermissionError:
            return True

    def esta_activa(c):
        p = estado["proc"].get(c["Id"])
        if not p:
            return False
        if p["pid"] is None:          # la terminal se está abriendo
            return True
        return p["pid"] > 0 and pid_vivo(p["pid"])

    def puertos_escuchando():
        puertos = set()
        for archivo in ("/proc/net/tcp", "/proc/net/tcp6"):
            try:
                with open(archivo) as f:
                    next(f)
                    for linea in f:
                        partes = linea.split()
                        if len(partes) > 3 and partes[3] == "0A":   # LISTEN
                            puertos.add(int(partes[1].rsplit(":", 1)[1], 16))
            except OSError:
                pass
        return puertos

    def texto_destino(c):
        u = c["Usuario"] or (estado["sesion"].get(c["Id"]) or {}).get("usuario") or t("pedir")
        return f"{u}@{c['Host']}:{c['Puerto']}"

    def texto_opciones(c):
        o = []
        if c["Reconectar"]:
            o.append(t("op_reconecta"))
        if c["GuardarUsuario"]:
            o.append(t("op_usuario"))
        if c["ClaveSSH"]:
            o.append(t("op_clave"))
        if c["GuardarPassword"]:
            o.append(t("op_contrasena"))
        if c["SoloTunel"]:
            o.append(t("op_solo"))
        return ", ".join(o) or "—"

    def seleccionada():
        sel = tree.selection()
        return buscar(sel[0]) if sel else None

    def recargar():
        sel = tree.selection()
        tree.delete(*tree.get_children())
        ids = {c["Id"] for c in conexiones}
        estado["marcadas"] &= ids
        if len(conexiones) <= 1:
            estado["marcadas"].clear()
        for c in conexiones:
            tun = ", ".join(x.split(":")[0] for x in c["Tuneles"]) or "—"
            marca = "☑" if c["Id"] in estado["marcadas"] else "☐"
            tree.insert("", "end", iid=c["Id"], values=(marca, c["Nombre"], texto_destino(c), tun,
                                                        texto_opciones(c), "", "▶ " + t("btn_terminal")))
        # Las tildes sólo tienen sentido con más de una conexión
        tree.configure(displaycolumns=columnas if len(conexiones) > 1 else columnas[1:])
        if sel and tree.exists(sel[0]):
            tree.selection_set(sel[0])
        actualizar_estados()

    def en_curso(c):
        return esta_activa(c) or c["Id"] in estado["reintento"] or c["Id"] in estado["proc"]

    def marcadas():
        return [c for c in conexiones if c["Id"] in estado["marcadas"]]

    def quitar_seleccion(_e=None):
        if tree.selection():
            tree.selection_remove(*tree.selection())
        actualizar_boton()

    def actualizar_boton():
        c = seleccionada()
        hay = c is not None
        for b in (b_editar, b_eliminar, b_terminal):
            b.state(["!disabled"] if hay else ["disabled"])
        m = marcadas()
        if m:
            # Con tildes, los botones actúan sobre las tildadas
            curso = sum(1 for x in m if en_curso(x))
            libres = len(m) - curso
            b_conectar.config(text=t("btn_conectar_marcadas", libres))
            b_conectar.state(["!disabled"] if libres else ["disabled"])
            b_desc_marcadas.config(text=t("btn_desconectar_marcadas", curso))
            b_desc_marcadas.state(["!disabled"] if curso else ["disabled"])
            if not b_desc_marcadas.winfo_ismapped():
                b_desc_marcadas.pack(side="left", padx=3, after=b_conectar)
        else:
            b_desc_marcadas.pack_forget()
            b_conectar.state(["!disabled"] if hay else ["disabled"])
            b_conectar.config(text=t("btn_desconectar") if hay and en_curso(c) else t("conectar"))

    def actualizar_estados():
        escuchando = None
        for c in conexiones:
            if not tree.exists(c["Id"]):
                continue
            texto, tag = t("estado_inactivo"), "inactivo"
            if esta_activa(c):
                texto, tag = t("estado_activo"), "activo"
                if c["Tuneles"]:
                    if escuchando is None:
                        escuchando = puertos_escuchando()
                    if not any(int(x.split(":")[0]) in escuchando for x in c["Tuneles"]):
                        texto, tag = t("estado_conectando"), "conectando"
            elif c["Id"] in estado["reintento"]:
                seg = max(0, int(estado["reintento"][c["Id"]] - time.time()))
                texto, tag = t("estado_reconectando", seg), "reconectando"
            previo = estado["ultimo"].get(c["Id"])
            if tag == "activo" and previo and previo != "activo":
                avisar(t("av_conectada", c["Nombre"]))
                if c["Id"] in tree.selection():      # una vez conectada, se libera la selección
                    tree.selection_remove(c["Id"])
            estado["ultimo"][c["Id"]] = tag
            tree.set(c["Id"], "estado", texto)
            tree.set(c["Id"], "destino", texto_destino(c))
            tree.item(c["Id"], tags=(tag,))
        actualizar_boton()

    # ---------------- Terminal
    def detectar_terminal():
        elegida = ajustes.get("terminal")
        for nombre, pre, junto in TERMINALES:
            if elegida and nombre != elegida:
                continue
            if shutil.which(nombre):
                return nombre, pre, junto
        if elegida:   # la elegida ya no está instalada: buscar otra
            ajustes.pop("terminal", None)
            return detectar_terminal()
        return None

    def minimizar_ventana(titulo):
        """Minimiza la ventana de la terminal por su título (X11, con xdotool)."""
        if os.environ.get("WAYLAND_DISPLAY") or not shutil.which("xdotool"):
            return
        subprocess.Popen(["xdotool", "search", "--name", "^" + re.escape(titulo) + "$", "windowminimize", "%@"],
                         stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

    def abrir_en_terminal(argv, minimizada=False, titulo=""):
        term = detectar_terminal()
        if not term:
            messagebox.showerror("SSH KeepAlive", t("err_no_terminal"))
            return False
        nombre, pre, junto = term
        extra = []
        if minimizada and nombre == "xterm":
            extra = ["-iconic"]
        elif minimizada and nombre == "xfce4-terminal":
            extra = ["--minimize"]
        cmd = [nombre] + extra + pre + ([shlex.join(argv)] if junto else argv)
        subprocess.Popen(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
        if minimizada and not extra:
            # Las demás terminales no tienen opción para abrir minimizadas: se minimiza cuando aparece la ventana
            for espera in (1500, 3500):
                root.after(espera, lambda: minimizar_ventana(titulo))
        return True

    # ---------------- Diálogos
    def dialogo_base(titulo):
        d = tk.Toplevel(root)
        d.title(titulo)
        d.transient(root)
        d.resizable(False, False)
        d.grab_set()
        cuerpo = ttk.Frame(d, padding=14)
        cuerpo.pack(fill="both", expand=True)
        return d, cuerpo

    def pedir_credenciales(c, pedir_usuario, pedir_pass):
        d, f = dialogo_base(t("cred_titulo", c["Nombre"]))
        resultado = {}
        e_u = e_p = None
        fila = 0
        if pedir_usuario:
            ttk.Label(f, text=t("usuario")).grid(row=fila, column=0, sticky="w", pady=4)
            e_u = ttk.Entry(f, width=30)
            e_u.grid(row=fila, column=1, pady=4)
            fila += 1
        if pedir_pass:
            ttk.Label(f, text=t("contrasena")).grid(row=fila, column=0, sticky="w", pady=4)
            e_p = ttk.Entry(f, width=30, show="•")
            e_p.grid(row=fila, column=1, pady=4)
            fila += 1
            ttk.Label(f, text=t("nota_pass_vacia"),
                      foreground="gray").grid(row=fila, column=1, sticky="w")
            fila += 1

        def ok(_e=None):
            if pedir_usuario and not e_u.get().strip():
                messagebox.showwarning(t("conectar"), t("falta_usuario"), parent=d)
                return
            resultado["usuario"] = e_u.get().strip() if e_u else ""
            resultado["pass"] = cifrar(e_p.get()) if (e_p and e_p.get()) else ""
            d.destroy()

        bf = ttk.Frame(f)
        bf.grid(row=fila, column=0, columnspan=2, sticky="e", pady=(10, 0))
        ttk.Button(bf, text=t("conectar"), command=ok).pack(side="left", padx=3)
        ttk.Button(bf, text=t("cancelar"), command=d.destroy).pack(side="left")
        d.bind("<Return>", ok)
        d.bind("<Escape>", lambda _e: d.destroy())
        (e_u or e_p).focus_set()
        root.wait_window(d)
        return resultado or None

    def editar_conexion(original):
        c = dict(original) if original else nueva_conexion()
        d, f = dialogo_base(t("editar_titulo") if original else t("nueva_titulo"))
        resultado = {}

        v_nombre = tk.StringVar(value=c["Nombre"])
        v_host = tk.StringVar(value=c["Host"])
        v_puerto = tk.StringVar(value=str(c["Puerto"]))
        v_gu = tk.BooleanVar(value=c["GuardarUsuario"])
        v_usuario = tk.StringVar(value=c["Usuario"])
        v_gp = tk.BooleanVar(value=c["GuardarPassword"])
        v_pass = tk.StringVar()
        v_solo = tk.BooleanVar(value=c["SoloTunel"])
        v_reco = tk.BooleanVar(value=c["Reconectar"])
        v_clave = tk.StringVar(value=c["ClaveSSH"])

        def fila_entry(fila, texto, var, ancho=40, **kw):
            ttk.Label(f, text=texto).grid(row=fila, column=0, sticky="w", pady=3)
            e = tk.Entry(f, textvariable=var, width=ancho, **kw)
            e.grid(row=fila, column=1, sticky="w", pady=3)
            return e

        fila_entry(0, t("nombre"), v_nombre)
        e_host = fila_entry(1, t("host"), v_host)
        fila_entry(2, t("puerto"), v_puerto, ancho=8)
        ttk.Checkbutton(f, text=t("guardar_usuario"), variable=v_gu).grid(row=3, column=0, columnspan=2, sticky="w", pady=(8, 0))
        e_usuario = fila_entry(4, t("usuario"), v_usuario)
        ttk.Checkbutton(f, text=t("guardar_pass"), variable=v_gp).grid(row=5, column=0, columnspan=2, sticky="w", pady=(8, 0))
        e_pass = fila_entry(6, t("contrasena"), v_pass, show="•")
        nota = ""
        if c["PasswordCifrada"]:
            nota = t("pass_guardada")
        elif not passwords_ok:
            nota = t("pass_no_disponible")
        ttk.Label(f, text=nota, foreground="gray").grid(row=7, column=1, sticky="w")

        ttk.Label(f, text=t("clave_ssh")).grid(row=8, column=0, sticky="w", pady=3)
        fila_clave = ttk.Frame(f)
        fila_clave.grid(row=8, column=1, sticky="w", pady=3)
        tk.Entry(fila_clave, textvariable=v_clave, width=29).pack(side="left")

        def elegir_clave():
            dir_ssh = os.path.expanduser("~/.ssh")
            ruta = filedialog.askopenfilename(parent=d, title=t("clave_dlg_tit"),
                                              initialdir=dir_ssh if os.path.isdir(dir_ssh) else os.path.expanduser("~"))
            if ruta:
                v_clave.set(ruta)

        ttk.Button(fila_clave, text=t("examinar"), command=elegir_clave).pack(side="left", padx=(4, 0))
        ttk.Label(f, text=t("clave_ayuda"), foreground="gray", wraplength=330).grid(row=9, column=1, sticky="w")

        ttk.Label(f, text=t("tuneles")).grid(row=10, column=0, sticky="nw", pady=3)
        t_tun = tk.Text(f, width=40, height=4)
        t_tun.insert("1.0", "\n".join(c["Tuneles"]))
        t_tun.grid(row=10, column=1, sticky="w", pady=3)
        ttk.Label(f, text=t("tuneles_ayuda"),
                  foreground="gray").grid(row=11, column=1, sticky="w")
        ttk.Checkbutton(f, text=t("solo_tunel"), variable=v_solo).grid(row=12, column=0, columnspan=2, sticky="w", pady=(8, 0))
        ttk.Checkbutton(f, text=t("reconexion"), variable=v_reco).grid(row=13, column=0, columnspan=2, sticky="w")

        color_normal = e_host.cget("background")
        color_error = "#ffe4e1"

        def act_estados(*_):
            e_usuario.config(state="normal" if v_gu.get() else "disabled")
            e_pass.config(state="normal" if (v_gp.get() and passwords_ok) else "disabled")

        def limpiar_color(*_):
            e_host.config(background=color_normal)
            e_usuario.config(background=color_normal, disabledbackground=color_normal)

        v_gu.trace_add("write", act_estados)
        v_gp.trace_add("write", act_estados)
        v_host.trace_add("write", limpiar_color)
        v_usuario.trace_add("write", limpiar_color)
        act_estados()

        def separar_host():
            """Si en Host se escribe usuario@host, separa el usuario. False si choca con el campo Usuario."""
            m = re.match(r"^([^@\s]+)@([^@\s]+)$", v_host.get().strip())
            if not m:
                return True
            u_host, solo_host = m.group(1), m.group(2)
            u_campo = v_usuario.get().strip()
            if u_campo and u_campo != u_host:
                e_host.config(background=color_error)
                e_usuario.config(background=color_error, disabledbackground=color_error)
                messagebox.showwarning(t("usuario_distinto_tit"), t("usuario_distinto_msg", u_host, u_campo), parent=d)
                e_host.focus_set()
                return False
            v_host.set(solo_host)
            v_gu.set(True)
            v_usuario.set(u_host)
            limpiar_color()
            return True

        e_host.bind("<FocusOut>", lambda _e: separar_host())

        def ok():
            if not separar_host():
                return
            errores = []
            if not v_nombre.get().strip():
                errores.append(t("err_nombre"))
            if not v_host.get().strip():
                errores.append(t("err_host"))
            try:
                p = int(v_puerto.get())
                if not 1 <= p <= 65535:
                    raise ValueError
            except ValueError:
                errores.append(t("err_puerto"))
            if v_gu.get() and not v_usuario.get().strip():
                errores.append(t("err_usuario_vacio"))
            tuneles = [x.strip() for x in t_tun.get("1.0", "end").splitlines() if x.strip()]
            clave = os.path.expanduser(v_clave.get().strip().strip('"'))
            if clave and not os.path.isfile(clave):
                errores.append(t("err_clave", clave))
            for tun in tuneles:
                if not re.match(r"^\d{1,5}:[^:\s]+:\d{1,5}$", tun):
                    errores.append(t("err_tunel", tun))
            if errores:
                messagebox.showwarning(t("revisar_datos"), "\n".join(errores), parent=d)
                return
            c["Nombre"] = v_nombre.get().strip()
            c["Host"] = v_host.get().strip()
            c["Puerto"] = int(v_puerto.get())
            c["GuardarUsuario"] = v_gu.get()
            c["Usuario"] = v_usuario.get().strip() if v_gu.get() else ""
            c["GuardarPassword"] = v_gp.get()
            if not v_gp.get():
                c["PasswordCifrada"] = ""
            elif v_pass.get():
                try:
                    c["PasswordCifrada"] = cifrar(v_pass.get())
                except Exception as e:
                    messagebox.showerror(t("contrasena"), t("err_cifrar", e), parent=d)
                    return
            v_pass.set("")
            c["Tuneles"] = tuneles
            c["SoloTunel"] = v_solo.get()
            c["Reconectar"] = v_reco.get()
            c["ClaveSSH"] = clave
            resultado["c"] = c
            d.destroy()

        bf = ttk.Frame(f)
        bf.grid(row=14, column=0, columnspan=2, sticky="e", pady=(12, 0))
        ttk.Button(bf, text=t("guardar"), command=ok).pack(side="left", padx=3)
        ttk.Button(bf, text=t("cancelar"), command=d.destroy).pack(side="left")
        d.bind("<Escape>", lambda _e: d.destroy())
        root.wait_window(d)
        return resultado.get("c")

    # ---------------- Conexión
    def resolver_credenciales(c, sin_dialogo=False):
        ses = estado["sesion"].get(c["Id"])
        usuario = c["Usuario"] or (ses or {}).get("usuario", "")
        pw = c["PasswordCifrada"] or (ses or {}).get("pass", "")
        falta_u = not usuario
        falta_p = (not pw) and (ses is None) and passwords_ok and not c["ClaveSSH"]
        if (falta_u or falta_p) and not sin_dialogo:
            r = pedir_credenciales(c, falta_u, falta_p)
            if r is None:
                return None
            if falta_u:
                usuario = r["usuario"]
                if c["GuardarUsuario"]:
                    c["Usuario"] = usuario
                    guardar()
            if falta_p:
                pw = r["pass"]
                if pw and c["GuardarPassword"]:
                    c["PasswordCifrada"] = pw
                    guardar()
        if not usuario:
            return None
        estado["sesion"][c["Id"]] = {"usuario": usuario, "pass": pw}
        return {"usuario": usuario, "pass": pw}

    def lanzar_ssh(c, cred, con_tuneles, titulo, id_estado):
        a = [ssh_exe, "-o", f"ServerAliveInterval={KEEPALIVE_SEGUNDOS}",
             "-o", f"ServerAliveCountMax={KEEPALIVE_INTENTOS}", "-p", str(c["Puerto"])]
        usar_askpass = passwords_ok and bool(cred["pass"])
        if c["ClaveSSH"]:
            a += ["-i", c["ClaveSSH"]]
        if usar_askpass:
            a += ["-o", "NumberOfPasswordPrompts=1", "-o", "StrictHostKeyChecking=accept-new"]
        if con_tuneles:
            if c["Tuneles"]:
                a += ["-o", "ExitOnForwardFailure=yes"]
            for tun in c["Tuneles"]:
                a += ["-L", tun]
            if c["SoloTunel"]:
                a.append("-N")
        a.append(f"{cred['usuario']}@{c['Host']}")

        estado_path = os.path.join(RUNTIME_DIR, f"{id_estado}.estado")
        spec_path = os.path.join(RUNTIME_DIR, f"{id_estado}.{uuid.uuid4().hex}.spec")
        try:
            os.remove(estado_path)
        except OSError:
            pass
        fd = os.open(spec_path, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
        with os.fdopen(fd, "w", encoding="utf-8") as f:
            json.dump({"args": a, "titulo": titulo, "estado": estado_path,
                       "pass": cred["pass"] if usar_askpass else ""}, f)
        # Sólo túnel con contraseña guardada o clave: no hay nada que escribir, se abre minimizada
        minimizada = con_tuneles and c["SoloTunel"] and (usar_askpass or bool(c["ClaveSSH"]))
        if not abrir_en_terminal([sys.executable, SCRIPT, "--run", spec_path], minimizada, titulo):
            os.remove(spec_path)
            return None
        return estado_path

    def conectar(c, sin_dialogo=False):
        try:
            cred = resolver_credenciales(c, sin_dialogo)
        except Exception as e:
            messagebox.showerror(t("conectar"), str(e))
            return
        if cred is None:
            return
        estado_path = lanzar_ssh(c, cred, True, f"SSH - {c['Nombre']}", c["Id"])
        if not estado_path:
            return
        estado["proc"][c["Id"]] = {"pid": None, "estado_path": estado_path, "inicio": time.time()}
        estado["manual"].discard(c["Id"])
        estado["reintento"].pop(c["Id"], None)

    def desconectar(c):
        estado["manual"].add(c["Id"])
        estado["reintento"].pop(c["Id"], None)
        estado["fallos"].pop(c["Id"], None)
        p = estado["proc"].get(c["Id"])
        if p and p["pid"]:
            try:
                os.kill(p["pid"], signal.SIGTERM)
            except ProcessLookupError:
                pass

    def abrir_terminal(c):
        try:
            cred = resolver_credenciales(c)
        except Exception as e:
            messagebox.showerror("Terminal", str(e))
            return
        if cred:
            lanzar_ssh(c, cred, False, f"Terminal - {c['Nombre']}", f"term-{uuid.uuid4().hex}")
            recargar()

    def leer_estado(path):
        try:
            with open(path, encoding="utf-8") as f:
                return json.load(f)
        except Exception:
            return None

    # ---------------- Vigilancia (cada segundo)
    def revisar():
        try:
            revisar_una_vez()
        except Exception as e:      # nunca cortar la vigilancia por un error puntual
            avisar(t("err_interno", e))
        root.after(1000, revisar)

    def revisar_una_vez():
        ahora = time.time()
        for cid in list(estado["proc"].keys()):
            p = estado["proc"][cid]
            info = leer_estado(p["estado_path"])
            if p["pid"] is None:
                if info and info.get("pid"):
                    p["pid"] = info["pid"]
                elif ahora - p["inicio"] > 30:     # la terminal nunca arrancó
                    p["pid"] = -1
                else:
                    continue
            if p["pid"] > 0 and pid_vivo(p["pid"]):
                continue
            c = buscar(cid)
            del estado["proc"][cid]
            if not c:
                continue
            rc = info.get("rc") if info else None
            if cid in estado["manual"] or rc == "manual":
                estado["manual"].discard(cid)
                avisar(t("av_desconectada", c["Nombre"]))
                continue
            if rc in (0, "cerrada"):    # 'exit' o ventana cerrada a mano: no se reconecta
                avisar(t("av_cerrada_ventana", c["Nombre"]))
                continue
            motivo = t("motivo_255") if rc == 255 else t("motivo_codigo", rc)
            if c["Reconectar"]:
                if ahora - p["inicio"] < DURACION_FALLO_RAPIDO:
                    estado["fallos"][cid] = estado["fallos"].get(cid, 0) + 1
                else:
                    estado["fallos"][cid] = 0
                if estado["fallos"][cid] >= FALLOS_RAPIDOS_MAX:
                    estado["fallos"].pop(cid, None)
                    avisar(t("av_fallo_max", c["Nombre"], FALLOS_RAPIDOS_MAX, motivo))
                else:
                    estado["reintento"][cid] = ahora + ESPERA_RECONEXION
                    avisar(t("av_cortada", c["Nombre"], motivo, ESPERA_RECONEXION))
            else:
                avisar(t("av_cerrada", c["Nombre"], motivo))
        for cid in list(estado["reintento"].keys()):
            if ahora >= estado["reintento"][cid]:
                estado["reintento"].pop(cid, None)
                c = buscar(cid)
                if c:
                    conectar(c, sin_dialogo=True)
        actualizar_estados()

    # ---------------- Acciones
    def accion_agregar():
        n = editar_conexion(None)
        if n:
            conexiones.append(n)
            guardar()
            recargar()
            avisar(t("av_agregada", n["Nombre"]))

    def accion_editar(_e=None):
        c = seleccionada()
        if not c:
            return
        n = editar_conexion(c)
        if n:
            c.update(n)
            estado["sesion"].pop(c["Id"], None)
            guardar()
            recargar()
            avisar(t("av_guardada_reco", c["Nombre"]) if esta_activa(c) else t("av_guardada", c["Nombre"]))

    def accion_eliminar():
        c = seleccionada()
        if not c or not messagebox.askyesno(t("eliminar_tit"), t("eliminar_msg", c["Nombre"])):
            return
        if esta_activa(c):
            desconectar(c)
        estado["sesion"].pop(c["Id"], None)
        estado["reintento"].pop(c["Id"], None)
        conexiones.remove(c)
        guardar()
        recargar()
        avisar(t("av_eliminada", c["Nombre"]))

    def accion_conectar():
        m = marcadas()
        if m:
            n = 0
            for c in m:
                if not en_curso(c):
                    estado["fallos"].pop(c["Id"], None)
                    avisar(t("av_conectando", c["Nombre"]))
                    conectar(c)
                    n += 1
            if n > 1:
                avisar(t("av_conectando_n", n))
        else:
            c = seleccionada()
            if not c:
                return
            if en_curso(c):
                desconectar(c)
            else:
                estado["fallos"].pop(c["Id"], None)
                avisar(t("av_conectando", c["Nombre"]))
                conectar(c)
        quitar_seleccion()
        actualizar_estados()

    def accion_desconectar_marcadas():
        n = 0
        for c in marcadas():
            if en_curso(c):
                desconectar(c)
                n += 1
        avisar(t("av_desconectando_n", n))
        quitar_seleccion()
        actualizar_estados()

    def alternar_todas():
        if len(estado["marcadas"]) == len(conexiones):
            estado["marcadas"].clear()
        else:
            estado["marcadas"] = {c["Id"] for c in conexiones}
        for c in conexiones:
            tree.set(c["Id"], "marca", "☑" if c["Id"] in estado["marcadas"] else "☐")
        actualizar_boton()

    def accion_terminal():
        c = seleccionada()
        if c:
            abrir_terminal(c)

    def clic_tabla(e):
        fila = tree.identify_row(e.y)
        if not fila:
            if tree.identify_region(e.x, e.y) != "heading":
                quitar_seleccion()          # clic en una zona vacía
            return
        col = tree.column(tree.identify_column(e.x), "id")
        if col == "marca":
            estado["marcadas"].symmetric_difference_update({fila})
            tree.set(fila, "marca", "☑" if fila in estado["marcadas"] else "☐")
            actualizar_boton()
            return "break"                  # tildar no cambia la selección
        if col == "terminal":
            c = buscar(fila)
            if c:
                abrir_terminal(c)

    def exportar():
        hay_pass = any(c["PasswordCifrada"] for c in conexiones)
        con_pass = False
        if hay_pass:
            r = messagebox.askyesnocancel(t("exportar_tit"), t("exportar_pregunta"))
            if r is None:
                return
            con_pass = r
        ruta = filedialog.asksaveasfilename(title=t("exportar_dlg_tit"), defaultextension=".json",
                                            initialfile=t("archivo_export"), filetypes=[("JSON", "*.json")])
        if not ruta:
            return
        lista = [para_guardar(c, con_pass) for c in conexiones]
        with open(ruta, "w", encoding="utf-8") as f:
            json.dump(lista, f, ensure_ascii=False, indent=2)
        if con_pass:
            os.chmod(ruta, 0o600)
            avisar(t("av_exportadas_pass", len(lista)))
        else:
            avisar(t("av_exportadas", len(lista)))

    def importar():
        ruta = filedialog.askopenfilename(title=t("importar_dlg_tit"), filetypes=[("JSON", "*.json")])
        if not ruta:
            return
        try:
            with open(ruta, encoding="utf-8-sig") as f:
                datos = json.load(f)
        except Exception as e:
            messagebox.showwarning(t("importar_tit"), t("err_json", e))
            return
        cant = descartadas = 0
        for c in datos if isinstance(datos, list) else [datos]:
            if not isinstance(c, dict) or not c.get("Host") or not c.get("Nombre"):
                continue
            n = normalizar(c)
            n["Id"] = str(uuid.uuid4())
            if n["PasswordCifrada"] and not es_descifrable(n["PasswordCifrada"]):
                n["PasswordCifrada"] = ""          # cifrada en otra PC u otro usuario
                descartadas += 1
            base, k = n["Nombre"], 2
            while any(x["Nombre"] == n["Nombre"] for x in conexiones):
                n["Nombre"] = f"{base} ({k})"
                k += 1
            conexiones.append(n)
            cant += 1
        guardar()
        recargar()
        if descartadas:
            avisar(t("av_importadas_desc", cant, descartadas))
        else:
            avisar(t("av_importadas", cant))

    def aplicar_todas(cambio, texto, confirmar=None):
        if confirmar and not messagebox.askyesno(t("menu_todas"), confirmar):
            return
        for c in conexiones:
            cambio(c)
        guardar()
        recargar()
        avisar(texto)

    def pass_on():
        if not passwords_ok:
            messagebox.showwarning(t("pass_tit"), t("pass_requisitos"))
        aplicar_todas(lambda c: c.update(GuardarPassword=True),
                      t("todas_pass_on"))

    def elegir_terminal():
        disponibles = [n for n, _, _ in TERMINALES if shutil.which(n)]
        if not disponibles:
            messagebox.showerror(t("terminal_tit"), t("err_no_terminal"))
            return
        d, f = dialogo_base(t("terminal_tit"))
        ttk.Label(f, text=t("terminal_elegir_msg")).pack(anchor="w")
        v = tk.StringVar(value=ajustes.get("terminal", "auto"))
        ttk.Radiobutton(f, text=t("terminal_auto"), value="auto", variable=v).pack(anchor="w")
        for n in disponibles:
            ttk.Radiobutton(f, text=n, value=n, variable=v).pack(anchor="w")

        def ok():
            if v.get() == "auto":
                ajustes.pop("terminal", None)
            else:
                ajustes["terminal"] = v.get()
            ajustes_guardar()
            avisar(t("av_terminal", v.get()))
            d.destroy()

        ttk.Button(f, text=t("guardar"), command=ok).pack(anchor="e", pady=(10, 0))
        root.wait_window(d)

    def salir():
        activas = [c for c in conexiones if esta_activa(c)]
        if activas:
            r = messagebox.askyesnocancel(t("salir_tit"), t("salir_msg", len(activas)))
            if r is None:
                return
            if r:
                for c in activas:
                    desconectar(c)
        root.destroy()

    # ---------------- Menús e idioma
    def construir_menus():
        menubar.delete(0, "end")
        m_archivo = tk.Menu(menubar, tearoff=False)
        m_archivo.add_command(label=t("menu_exportar"), command=exportar)
        m_archivo.add_command(label=t("menu_importar"), command=importar)
        m_archivo.add_separator()
        m_archivo.add_command(label=t("menu_salir"), command=salir)

        m_todas = tk.Menu(menubar, tearoff=False)
        m_todas.add_command(label=t("menu_reco_on"),
                            command=lambda: aplicar_todas(lambda c: c.update(Reconectar=True), t("todas_reco_on")))
        m_todas.add_command(label=t("menu_reco_off"),
                            command=lambda: aplicar_todas(lambda c: c.update(Reconectar=False), t("todas_reco_off")))
        m_todas.add_separator()
        m_todas.add_command(label=t("menu_user_on"),
                            command=lambda: aplicar_todas(lambda c: c.update(GuardarUsuario=True), t("todas_user_on")))
        m_todas.add_command(label=t("menu_user_off"),
                            command=lambda: aplicar_todas(lambda c: c.update(GuardarUsuario=False, Usuario=""),
                                                          t("todas_user_off"), t("todas_user_off_conf")))
        m_todas.add_separator()
        m_todas.add_command(label=t("menu_pass_on"), command=pass_on)
        m_todas.add_command(label=t("menu_pass_off"),
                            command=lambda: aplicar_todas(lambda c: c.update(GuardarPassword=False, PasswordCifrada=""),
                                                          t("todas_pass_off"), t("todas_pass_off_conf")))

        m_opciones = tk.Menu(menubar, tearoff=False)
        m_opciones.add_command(label=t("menu_elegir_terminal"), command=elegir_terminal)

        # El menú de idioma se muestra siempre en los dos idiomas, para encontrarlo aunque no se entienda el actual
        m_idioma = tk.Menu(menubar, tearoff=False)
        m_idioma.add_radiobutton(label="Español", value="es", variable=v_idioma, command=lambda: cambiar_idioma("es"))
        m_idioma.add_radiobutton(label="English", value="en", variable=v_idioma, command=lambda: cambiar_idioma("en"))

        menubar.add_cascade(label=t("menu_archivo"), menu=m_archivo)
        menubar.add_cascade(label=t("menu_todas"), menu=m_todas)
        menubar.add_cascade(label=t("menu_opciones"), menu=m_opciones)
        menubar.add_cascade(label="Idioma / Language", menu=m_idioma)

        m_ayuda = tk.Menu(menubar, tearoff=False)
        m_ayuda.add_command(label=t("menu_acerca"), command=mostrar_acerca)
        menubar.add_cascade(label=t("menu_ayuda"), menu=m_ayuda)

    def mostrar_acerca():
        """Autor, versión, enlaces y aviso de licencia (GPL v3)."""
        d, f = dialogo_base(t("acerca_tit"))
        ttk.Label(f, text="SSH KeepAlive", font=("TkDefaultFont", 15, "bold")).pack(anchor="w")
        ttk.Label(f, text=t("acerca_version", APP_VERSION) + "  ·  Linux", foreground="gray").pack(anchor="w", pady=(0, 8))
        ttk.Label(f, text=t("acerca_desc")).pack(anchor="w")
        ttk.Label(f, text="Copyright © 2026 Juan Manuel Filiberto").pack(anchor="w", pady=(4, 6))

        def enlace(padre, texto, url):
            e = tk.Label(padre, text=texto, fg="#1a5fb4", cursor="hand2")
            e.bind("<Button-1>", lambda _e: webbrowser.open(url))
            return e

        for etiqueta, url in ((t("acerca_sitio"), URL_SITIO), (t("acerca_github"), URL_GITHUB)):
            fila = ttk.Frame(f)
            fila.pack(anchor="w")
            ttk.Label(fila, text=etiqueta, width=11).pack(side="left")
            enlace(fila, url, url).pack(side="left")

        ttk.Label(f, text=t("acerca_licencia") + "\n\n" + t("acerca_garantia"),
                  wraplength=420, justify="left").pack(anchor="w", pady=(10, 4))
        enlace(f, t("acerca_ver_licencia"), URL_LICENCIA).pack(anchor="w")
        ttk.Button(f, text=t("cerrar"), command=d.destroy).pack(anchor="e", pady=(10, 0))
        d.bind("<Escape>", lambda _e: d.destroy())
        root.wait_window(d)

    def aplicar_idioma():
        construir_menus()
        for col, clave in (("nombre", "col_nombre"), ("destino", "col_destino"), ("tuneles", "col_tuneles"),
                           ("opciones", "col_opciones"), ("estado", "col_estado")):
            tree.heading(col, text=t(clave))
        b_agregar.config(text=t("btn_agregar"))
        b_editar.config(text=t("btn_editar"))
        b_eliminar.config(text=t("btn_eliminar"))
        b_terminal.config(text=t("btn_terminal"))
        lbl_datos.config(text=t("datos", CONFIG_FILE))
        recargar()

    def cambiar_idioma(idioma):
        global IDIOMA
        IDIOMA = idioma
        v_idioma.set(idioma)
        ajustes["idioma"] = idioma
        ajustes_guardar()
        aplicar_idioma()
        avisar(t("idioma_cambiado"))

    b_agregar.config(command=accion_agregar)
    b_editar.config(command=accion_editar)
    b_eliminar.config(command=accion_eliminar)
    b_conectar.config(command=accion_conectar)
    b_terminal.config(command=accion_terminal)
    tree.bind("<<TreeviewSelect>>", lambda _e: actualizar_boton())
    tree.bind("<Double-1>", lambda e: accion_editar()
              if tree.identify_row(e.y) and tree.column(tree.identify_column(e.x), "id") not in ("terminal", "marca") else None)
    tree.bind("<Button-1>", clic_tabla)
    tree.heading("marca", command=alternar_todas)
    botones.bind("<Button-1>", quitar_seleccion)
    b_desc_marcadas.config(command=accion_desconectar_marcadas)
    root.protocol("WM_DELETE_WINDOW", salir)

    # ---------------- Inicio
    cargar()
    aplicar_idioma()
    if passwords_ok:
        avisar(t("listo_pass", version_ssh))
    elif not soporta_askpass:
        avisar(t("listo_sin_pass", version_ssh))
    else:
        avisar(t("listo_sin_llavero"))
    root.deiconify()
    root.after(1000, revisar)
    root.mainloop()
    return 0


def instalar_acceso():
    """Crea el acceso en el menú de aplicaciones del escritorio."""
    destino = os.path.expanduser("~/.local/share/applications/sshkeepalive.desktop")
    os.makedirs(os.path.dirname(destino), exist_ok=True)
    with open(destino, "w", encoding="utf-8") as f:
        f.write("[Desktop Entry]\nType=Application\nName=SSH KeepAlive\n"
                "Comment=Mantiene abiertas tus conexiones SSH\n"
                f"Exec={shlex.quote(sys.executable)} {shlex.quote(SCRIPT)}\n"
                "Icon=utilities-terminal\nTerminal=false\nCategories=Network;Utility;\n")
    print(f"Acceso creado: {destino}")
    return 0


if __name__ == "__main__":
    if len(sys.argv) > 1 and sys.argv[1] == "--askpass":
        sys.exit(modo_askpass(sys.argv[2:]))
    if len(sys.argv) > 2 and sys.argv[1] == "--run":
        sys.exit(modo_run(sys.argv[2]))
    if len(sys.argv) > 1 and sys.argv[1] == "--instalar-acceso":
        sys.exit(instalar_acceso())
    if len(sys.argv) > 1 and sys.argv[1] in ("--version", "-V"):
        print(f"SSH KeepAlive {APP_VERSION}")
        sys.exit(0)
    sys.exit(main_gui())
