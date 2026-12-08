# SSH KeepAlive para Linux

**Versión actual:** 1.5.1 (2026-12-08)

Desarrollado por **Juan Manuel Filiberto** · [www.jmf.com.ar](https://www.jmf.com.ar) · 2026-12-08 · GitHub: [jmfSoporteIT/sshkeepalive](https://github.com/jmfSoporteIT/sshkeepalive)

Versión para Linux de [SSH KeepAlive](../Windows/SSHKeepAlive.md). Abre y **mantiene vivas** varias conexiones SSH (con túneles o sin ellos), muestra su estado y las reconecta si se caen. Pensada para usuarios y sysadmins que prefieren una ventana antes que recordar comandos.

Tiene las mismas funciones que la versión de Windows 1.7.2. Las diferencias están en la sección [Diferencias con la versión de Windows](#diferencias-con-la-versión-de-windows).

---

## Archivos

| Archivo | Para qué |
|---|---|
| `sshkeepalive.py` | El programa (un solo archivo) |
| `SSHKeepAlive-Linux.md` | Esta documentación |

Archivos que crea el programa:

| Ruta | Contenido |
|---|---|
| `~/.config/sshkeepalive/conexiones.json` | Las conexiones guardadas (permisos `600`) |
| `~/.config/sshkeepalive/ajustes.json` | El idioma y la terminal elegidos |
| `~/.config/sshkeepalive/askpass.sh` | Ayudante que le entrega a `ssh` la contraseña guardada |
| `$XDG_RUNTIME_DIR/sshkeepalive-<uid>/` | Estado de las conexiones abiertas (temporal, se borra al apagar) |
| Llavero del sistema | La **clave maestra** que cifra las contraseñas (entrada "SSH KeepAlive") |

Si está definida la variable `XDG_CONFIG_HOME`, se usa esa carpeta en lugar de `~/.config`.

## Requisitos

- Linux con **entorno gráfico** (GNOME, KDE, XFCE, MATE, Cinnamon…), en X11 o Wayland.
- **Python 3.8+** con **Tkinter**.
- **Cliente OpenSSH**.
- Una **terminal gráfica** (se detecta sola).
- Para **contraseñas guardadas**: OpenSSH **8.4+**, **secret-tool** y **openssl**. Sin esto todo funciona igual, pero la contraseña la pide `ssh` en su ventana.

Instalación de dependencias:

```bash
# Debian, Ubuntu, Kali, Mint
sudo apt install python3 python3-tk openssh-client libsecret-tools openssl xdotool

# Fedora
sudo dnf install python3 python3-tkinter openssh-clients libsecret openssl

# Arch
sudo pacman -S python tk openssh libsecret openssl
```

## Cómo abrirlo

```bash
chmod +x sshkeepalive.py
./sshkeepalive.py
```

Para agregarlo al menú de aplicaciones del escritorio:

```bash
./sshkeepalive.py --instalar-acceso
```

Crea `~/.local/share/applications/sshkeepalive.desktop`, que apunta a la ubicación actual del script. Si después lo movés de carpeta, volvé a ejecutar el comando.

Otras opciones de línea de comandos:

| Opción | Uso |
|---|---|
| `--version` | Muestra la versión |
| `--instalar-acceso` | Crea el acceso en el menú |
| `--run`, `--askpass` | Uso interno del programa |

---

## Idioma / Language

La aplicación está en **español e inglés**. Se cambia desde el menú **Idioma / Language**, que siempre aparece en los dos idiomas para encontrarlo aunque no se entienda el actual.

- El cambio se aplica al instante (menús, columnas, botones, avisos y diálogos) y queda guardado en `ajustes.json`, junto a `conexiones.json`.
- La primera vez usa el idioma del sistema (variable `LANG`): español si es español; si no, inglés.

---

## Ventana principal

| Columna | Muestra |
|---|---|
| ✓ | Casilla para tildar varias conexiones (aparece cuando hay más de una) |
| Nombre | El nombre de la conexión |
| Destino | `usuario@host:puerto`. `(pedir)` si el usuario no está guardado ni ingresado en esta sesión |
| Túneles | Puertos locales de los túneles |
| Opciones | Reconecta, Usuario, Contraseña, Sólo túnel |
| Estado | Ver tabla de estados |
| ▶ Terminal | Clic para abrir una terminal a ese servidor |

Botones: **Agregar**, **Editar** (también con doble clic en la fila), **Eliminar**, **Conectar / Desconectar** (cambia según el estado) y **Terminal**.

- La fila seleccionada se resalta en **celeste claro**.
- Al conectar, la selección se quita sola; también se quita con un clic en una zona vacía de la lista o de la barra de botones.

### Varias conexiones a la vez

Con más de una conexión aparece la columna **✓** a la izquierda:

- Clic en ☐ para tildar (☑). Un clic en el encabezado **✓** tilda o destilda todas.
- Mientras haya alguna tildada, los botones actúan sobre las tildadas: **Conectar marcadas (N)** abre las inactivas y **Desconectar marcadas (N)** cierra las que están en curso.
- Sin tildes, el botón vuelve a funcionar con la conexión seleccionada.

**Pie de la ventana:** a la izquierda, los avisos (conectando, **conectada**, conexiones caídas, reconexiones, importaciones…); a la derecha, **dónde se guarda el archivo de datos** (`Datos: ~/.config/sshkeepalive/conexiones.json`). Con un clic sobre la ruta se abre la carpeta en el administrador de archivos.

### Estados

| Estado | Color | Significado |
|---|---|---|
| Inactivo | Gris | No hay conexión abierta |
| Conectando | Naranja | La terminal se está abriendo, o los túneles todavía no escuchan (por ejemplo, esperando la contraseña) |
| Activo | Verde | Conectada; si tiene túneles, al menos uno escucha en la PC |
| Reconectando (N s) | Naranja | Se cayó y se vuelve a abrir en N segundos |

---

## Agregar o editar una conexión

| Campo | Detalle |
|---|---|
| Nombre | Obligatorio |
| Host o IP | Obligatorio. Acepta `usuario@host` (ver abajo) |
| Puerto | 22 por defecto, de 1 a 65535 |
| Guardar usuario / Usuario | Si no se guarda, se pide al conectar y se recuerda sólo mientras la app está abierta |
| Guardar contraseña / Contraseña | Se guarda cifrada. Al editar, dejar vacío conserva la guardada |
| Clave SSH | Opcional. Archivo de la clave privada; se pasa a `ssh` con `-i`. Con clave no se pide contraseña |
| Túneles | Uno por línea, formato `puertoLocal:host:puertoRemoto`, ej. `8181:127.0.0.1:81` |
| Sólo túnel | Abre la conexión sin shell (`ssh -N`) |
| Reconexión automática | Reabre la conexión si se cae |

### `usuario@host` en el campo Host

- Si se escribe `jmf@200.1.2.3` en **Host**, al salir del campo o al guardar se separa: `200.1.2.3` queda en Host, `jmf` en Usuario y se marca **Guardar usuario**.
- Si el campo **Usuario** ya tiene un usuario **distinto**, aparece un aviso, los dos campos se marcan en rojo y no se guarda hasta corregir uno de los dos.

---

## Conectar, desconectar y terminal

- **Conectar:** si falta el usuario o la contraseña, los pide en un cuadro. La contraseña puede dejarse vacía: entonces la pide `ssh` en su ventana, o se usa la clave SSH (ver **Clave SSH**, abajo). Abre una terminal titulada `SSH - <nombre>`.
- **Desconectar:** cierra la conexión (la terminal queda abierta o se cierra según cómo la configure tu emulador).
- **Ventana minimizada:** una conexión con **Sólo túnel** que tiene contraseña guardada o clave SSH se abre **minimizada**, porque no hay nada que escribir. Sin contraseña ni clave se abre normal, para poder escribir la contraseña. En `xterm` y `xfce4-terminal` se usa la opción propia de la terminal; en las demás se minimiza con `xdotool` apenas aparece la ventana (sólo en X11; en Wayland queda normal). Si una conexión minimizada queda en *Conectando*, restaurala: puede estar pidiendo la frase de paso de la clave.
- **Terminal:** abre otra ventana `Terminal - <nombre>`, sin túneles e independiente de la conexión mantenida.

Opciones que el programa agrega a `ssh`:

| Opción | Cuándo | Para qué |
|---|---|---|
| `ServerAliveInterval=30`, `ServerAliveCountMax=3` | Siempre | Mantiene viva la conexión y detecta cortes en unos 90 s |
| `-i <clave>` | Si la conexión tiene clave SSH | Usa ese archivo de clave privada |
| `ExitOnForwardFailure=yes` | Con túneles | Si un puerto local está ocupado, la conexión falla en lugar de quedar a medias |
| `NumberOfPasswordPrompts=1` | Con contraseña guardada | Evita reintentar 3 veces una contraseña incorrecta |
| `StrictHostKeyChecking=accept-new` | Con contraseña guardada | Acepta la huella de un servidor nuevo; bloquea si cambió la de uno conocido |

### Terminal

Se detecta sola, en este orden: `x-terminal-emulator`, `gnome-terminal`, `konsole`, `xfce4-terminal`, `qterminal`, `mate-terminal`, `tilix`, `terminator`, `alacritty`, `kitty`, `xterm`.

Para elegir una en particular: **Opciones → Elegir terminal...** La elección se guarda en `ajustes.json`.

El estado no depende de la terminal: dentro de ella corre un pequeño proceso del propio programa que lanza `ssh`, informa su PID y, al terminar, su código de salida.

### Clave SSH (recomendado)

Con una **clave SSH** no hace falta contraseña: el servidor verifica una clave privada que queda sólo en tu PC.

- **Cargarla en el programa:** en el campo **Clave SSH** de la conexión, elegí el archivo de la clave privada con **Examinar…** (por ejemplo `~/.ssh/id_ed25519`). Se guarda sólo la **ruta**, nunca la clave. Con clave, al conectar no se pide contraseña.
- **Sin cargarla:** `ssh` también usa solo las claves de `~/.ssh/` con nombre estándar (`id_ed25519`, `id_rsa`) y las de **ssh-agent**, que la mayoría de los escritorios inicia solos.
- **Frase de paso:** si la clave tiene, `ssh` la pide en la terminal. Para no escribirla cada vez: `ssh-add ~/.ssh/id_ed25519`.

## Reconexión automática

- Si una conexión se cae sola, se reintenta a los **5 segundos**.
- Si falla **3 veces seguidas** antes de los **15 segundos** de abierta (por ejemplo, contraseña incorrecta o puerto ocupado), se detiene y avisa.
- **No** se reconecta si se cerró a mano: con **Desconectar**, cerrando su ventana o escribiendo `exit`.
- Para reconectar usa el usuario y la contraseña de la sesión, así no los vuelve a pedir.

Los tiempos se cambian al principio del script:

```python
KEEPALIVE_SEGUNDOS = 30
KEEPALIVE_INTENTOS = 3
ESPERA_RECONEXION = 5
FALLOS_RAPIDOS_MAX = 3
DURACION_FALLO_RAPIDO = 15
```

---

## Menú

### Archivo

- **Exportar conexiones (JSON):** si hay contraseñas guardadas, pregunta si incluirlas. Van **cifradas** y sólo sirven en **esta PC y con este usuario** (la clave maestra está en tu llavero): útil como backup. Un archivo exportado con contraseñas se guarda con permisos `600`.
- **Importar conexiones (JSON):** agrega las conexiones del archivo. Si un nombre ya existe, le agrega `(2)`, `(3)`... Las contraseñas que no se pueden descifrar se descartan y se informa cuántas.
- **Salir.**

### Aplicar a todas

| Opción | Efecto |
|---|---|
| Activar / Desactivar reconexión automática | Cambia la opción en todas |
| Guardar usuario | Marca la opción en todas; el usuario se pide y guarda al conectar si falta |
| No guardar usuario | Borra los usuarios guardados (pide confirmación) |
| Guardar contraseña | Marca la opción en todas; la contraseña se pide y guarda al conectar si falta |
| No guardar contraseña | Borra las contraseñas guardadas (pide confirmación) |

### Opciones

- **Elegir terminal...**

### Idioma / Language

- **Español** / **English**

### Ayuda

- **Acerca de SSH KeepAlive:** versión, autor, enlaces al sitio y a GitHub, y el aviso de la licencia GPL v3 con un enlace para verla completa.

## Al cerrar la app

Si hay conexiones activas, pregunta:

- **Sí:** las cierra.
- **No:** las deja abiertas, ya sin reconexión automática.
- **Cancelar:** vuelve a la app.

---

## Licencia

Copyright © 2026 Juan Manuel Filiberto · [www.jmf.com.ar](https://www.jmf.com.ar)

Este programa es software libre: podés redistribuirlo y/o modificarlo bajo los términos de la **Licencia Pública General GNU (GPL) versión 3** o, a tu elección, cualquier versión posterior. Se distribuye **sin ninguna garantía**. El texto completo está en el archivo `LICENSE` del repositorio y en <https://www.gnu.org/licenses/gpl-3.0.html>.

---

## Seguridad

- **Nunca** se guarda una contraseña en texto plano.
- Las contraseñas se cifran con **AES-256** (`openssl enc -aes-256-cbc -pbkdf2`, 200 000 iteraciones).
- La **clave maestra** es aleatoria, se crea la primera vez que guardás una contraseña y vive en el **llavero del sistema** (GNOME Keyring o KWallet, mediante `secret-tool`). Se desbloquea con tu sesión: otro usuario u otra PC no la tienen, así que no pueden descifrar las contraseñas.
- Para conectar, la contraseña viaja **cifrada** en un archivo temporal con permisos `600`, que se borra apenas arranca la conexión; `askpass.sh` la descifra y se la entrega a `ssh`.
- El ayudante sólo responde a pedidos de **contraseña**. Ante cualquier otra pregunta (huella del servidor, código de 2 pasos) no responde y la conexión se cancela.
- `conexiones.json` y la carpeta de configuración se crean con permisos sólo para tu usuario.
- La opción más segura sigue siendo usar **clave SSH**, sin guardar contraseña: cargala en el campo **Clave SSH** o en `ssh-agent` (ver **Clave SSH**).

## Formato de `conexiones.json`

Es el mismo formato que la versión de Windows:

```json
[
  {
    "Id": "6f1c…",
    "Nombre": "VPS túneles",
    "Host": "200.1.2.3",
    "Puerto": 2222,
    "Usuario": "jmf",
    "GuardarUsuario": true,
    "PasswordCifrada": "",
    "GuardarPassword": false,
    "Tuneles": ["8181:127.0.0.1:81", "8025:127.0.0.1:8025", "8080:127.0.0.1:8080"],
    "SoloTunel": true,
    "Reconectar": true,
    "ClaveSSH": ""
  }
]
```

Un JSON exportado en Windows se puede importar en Linux (y al revés). Las contraseñas no se trasladan entre sistemas: cada uno las cifra a su manera, así que al importar se descartan y se vuelven a pedir.

## Problemas frecuentes

| Síntoma | Causa / solución |
|---|---|
| "Falta Tkinter" | `sudo apt install python3-tk` |
| "No se encontró ssh" | `sudo apt install openssh-client` |
| "No se encontró ninguna terminal gráfica" | Instalar una (por ejemplo `xterm`) o elegirla en **Opciones → Elegir terminal** |
| La contraseña guardada no se usa | Falta `secret-tool` (`libsecret-tools`) u `openssl`, u OpenSSH es menor a 8.4. El aviso del pie indica cuál |
| Pide desbloquear el llavero | Es normal si el llavero no se abre con la sesión: se desbloquea con la contraseña de tu usuario |
| Queda en *Conectando* | Falta escribir la contraseña en la terminal, o el servidor no responde |
| Se corta enseguida con código 255 | Contraseña incorrecta, puerto local ocupado por otro túnel, o sin red |
| Desde la terminal la conexión no se cierra al tocar Desconectar | Algunos emuladores dejan la ventana abierta al terminar el comando; la conexión ya está cerrada, se puede cerrar la ventana |

---

## Diferencias con la versión de Windows

| | Windows | Linux |
|---|---|---|
| Lenguaje | PowerShell 5.1 + Windows Forms | Python 3 + Tkinter |
| Cifrado de contraseñas | DPAPI de Windows | AES-256 con openssl; clave maestra en el llavero |
| Ayudante de contraseña | `askpass.exe` (se compila solo) | `askpass.sh` (llama al mismo script) |
| Ventana de cada conexión | Consola de Windows | La terminal gráfica detectada o elegida |
| Datos | `%APPDATA%\SSHKeepAlive\` | `~/.config/sshkeepalive/` |
| Elegir terminal | No aplica | Opciones → Elegir terminal |

---

## Historial de versiones

### 1.5.1 — 2026-12-08
- Dirección de GitHub corregida: https://github.com/jmfSoporteIT/sshkeepalive (cabecera, **Acerca de** y documentación).

### 1.5.0 — 2026-12-08
- Las conexiones **Sólo túnel** con contraseña guardada o clave SSH abren su ventana **minimizada** (igual que Windows 1.7.0). Requiere `xdotool` en las terminales sin opción propia; `xdotool` se agrega a las dependencias recomendadas.

### 1.4.0 — 2026-12-08
- Campo **Clave SSH** por conexión, con botón **Examinar…** (igual que Windows 1.6.0).
- Documentación: sección **Clave SSH**.

### 1.3.0 — 2026-12-08
- Menú **Ayuda → Acerca de** con versión, autor, enlaces y aviso de licencia (igual que Windows 1.5.0).
- Aviso de copyright y licencia GPL v3 en la cabecera del script.

### 1.2.0 — 2026-12-08
- Interfaz en español e inglés, con el menú **Idioma / Language** (igual que Windows 1.4.0). El idioma queda guardado en `ajustes.json`.

### 1.1.0 — 2026-12-08
- Igual que Windows 1.3.0: aviso "conectada", selección celeste claro, selección que se quita al conectar o con clic en zona vacía, y casillas para conectar o desconectar varias juntas.
- Crédito del autor en el script y en la documentación.

### 1.0.0 — 2026-12-08
- Primera versión para Linux, con las funciones de la versión de Windows 1.2.0:
  lista de conexiones con estado, Agregar / Editar / Eliminar, Conectar / Desconectar, Terminal;
  keepalive, túneles y modo sólo túnel; guardado opcional de usuario y contraseña cifrada;
  reconexión automática por conexión y opciones para aplicar a todas;
  exportar e importar JSON (contraseñas opcionales, válidas sólo en la misma PC);
  `usuario@host` en el campo Host con aviso si choca con el usuario;
  pie con la ruta del archivo de datos.
- Detección automática de la terminal y opción para elegirla.
- Acceso en el menú de aplicaciones con `--instalar-acceso`.

---

Desarrollado por **Juan Manuel Filiberto** · [www.jmf.com.ar](https://www.jmf.com.ar) · 2026-12-08 · GitHub: [jmfSoporteIT/sshkeepalive](https://github.com/jmfSoporteIT/sshkeepalive)
