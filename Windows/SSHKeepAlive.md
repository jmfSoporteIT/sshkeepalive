# SSH KeepAlive

**Versión actual:** 1.7.2 (2026-12-08)

Desarrollado por **Juan Manuel Filiberto** · [www.jmf.com.ar](https://www.jmf.com.ar) · 2026-12-08 · GitHub: [jmfSoporteIT/sshkeepalive](https://github.com/jmfSoporteIT/sshkeepalive)

Aplicación para Windows, hecha en PowerShell, que abre y **mantiene vivas** varias conexiones SSH (con túneles o sin ellos), muestra su estado y las reconecta si se caen. Pensada para trabajar con el VPS y los túneles del curso de n8n sin tener que reabrir las conexiones cada vez que se cortan por inactividad.

---

## Archivos

| Archivo | Para qué |
|---|---|
| `SSHKeepAlive.ps1` | El programa |
| `SSHKeepAlive.cmd` | Lo abre con doble clic, sin dejar una consola de fondo |
| `SSHKeepAlive.md` | Esta documentación |
| `../Linux/` | Versión para Linux (`sshkeepalive.py` y su documentación [`SSHKeepAlive-Linux.md`](../Linux/SSHKeepAlive-Linux.md)) |

Archivos que el programa crea en `%APPDATA%\SSHKeepAlive\`:

| Archivo | Contenido |
|---|---|
| `conexiones.json` | Las conexiones guardadas |
| `ajustes.json` | El idioma elegido |
| `askpass.exe` | Ayudante que le entrega a `ssh` la contraseña guardada (se compila solo en el primer uso) |

## Requisitos

- Windows 10 u 11, con **Windows PowerShell 5.1** (viene instalado).
- **Cliente OpenSSH** (`ssh.exe`). Si falta: *Configuración → Aplicaciones → Características opcionales → Cliente OpenSSH*.
- Para usar **contraseñas guardadas** hace falta **OpenSSH 8.4 o superior**. Se verifica con `ssh -V`. Con una versión anterior todo funciona igual, pero la contraseña la pide `ssh` en su ventana.

## Cómo abrirlo

Doble clic en `SSHKeepAlive.cmd`.

Equivale a:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -File ".\SSHKeepAlive.ps1"
```

---

## Idioma / Language

La aplicación está en **español e inglés**. Se cambia desde el menú **Idioma / Language**, que siempre aparece en los dos idiomas para encontrarlo aunque no se entienda el actual.

- El cambio se aplica al instante (menús, columnas, botones, avisos y diálogos) y queda guardado en `ajustes.json`, junto a `conexiones.json`.
- La primera vez usa el idioma del sistema: español si es español; si no, inglés.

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
| Terminal | Botón para abrir una terminal a ese servidor |

Botones: **Agregar**, **Editar** (también con doble clic en la fila), **Eliminar** y **Conectar / Desconectar**, que cambia según el estado de la conexión seleccionada.

- La fila seleccionada se resalta en **celeste claro**, para que el color del estado se siga leyendo.
- Al conectar, la selección se quita sola; también se quita con un clic en una zona vacía de la lista o de la barra de botones.

### Varias conexiones a la vez

Con más de una conexión aparece la columna **✓** a la izquierda:

- Tildá las que quieras. Un clic en el encabezado **✓** tilda o destilda todas.
- Mientras haya alguna tildada, los botones actúan sobre las tildadas: **Conectar marcadas (N)** abre las que están inactivas y **Desconectar marcadas (N)** cierra las que están en curso. El número indica cuántas se van a afectar.
- Sin tildes, el botón vuelve a funcionar con la conexión seleccionada.

La barra inferior muestra los avisos (conectando, **conectada**, conexiones caídas, reconexiones, importaciones, etc.) y, a la derecha, **dónde se guarda el archivo de datos** (`Datos: …\conexiones.json`). Con un clic sobre esa ruta se abre la carpeta en el Explorador con el archivo seleccionado.

### Estados

| Estado | Color | Significado |
|---|---|---|
| Inactivo | Gris | No hay conexión abierta |
| Conectando | Naranja | La ventana de `ssh` está abierta pero ningún túnel escucha todavía (por ejemplo, esperando la contraseña). Sólo aplica a conexiones con túneles |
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
| Sólo túnel | Abre la conexión sin terminal (`ssh -N`) |
| Reconexión automática | Reabre la conexión si se cae |

### `usuario@host` en el campo Host

- Si se escribe `jmf@200.1.2.3` en **Host**, al salir del campo o al guardar se separa: `200.1.2.3` queda en Host, `jmf` en Usuario y se marca **Guardar usuario**.
- Si el campo **Usuario** ya tiene un usuario **distinto**, aparece un aviso, los dos campos se marcan en rojo y no se guarda hasta corregir uno de los dos.

---

## Conectar, desconectar y terminal

- **Conectar:** si falta el usuario o la contraseña, los pide en un cuadro. La contraseña puede dejarse vacía: entonces la pide `ssh` en su ventana, o se usa la clave SSH (ver **Clave SSH**, abajo). Abre una ventana titulada `SSH - <nombre>`.
- **Desconectar:** cierra esa ventana y sus procesos.
- **Ventana minimizada:** una conexión con **Sólo túnel** que tiene contraseña guardada o clave SSH se abre **minimizada**, porque no hay nada que escribir. Sin contraseña ni clave se abre normal, para poder escribir la contraseña. Si una conexión minimizada queda en *Conectando*, restaurala desde la barra de tareas: puede estar pidiendo la frase de paso de la clave.
- **Terminal:** abre otra ventana `Terminal - <nombre>`, sin túneles e independiente de la conexión mantenida.

Opciones que el programa agrega a `ssh`:

| Opción | Cuándo | Para qué |
|---|---|---|
| `ServerAliveInterval=30`, `ServerAliveCountMax=3` | Siempre | Mantiene viva la conexión y detecta cortes en unos 90 s |
| `-i <clave>` | Si la conexión tiene clave SSH | Usa ese archivo de clave privada |
| `ExitOnForwardFailure=yes` | Con túneles | Si un puerto local está ocupado, la conexión falla en lugar de quedar a medias |
| `NumberOfPasswordPrompts=1` | Con contraseña guardada | Evita reintentar 3 veces una contraseña incorrecta |
| `StrictHostKeyChecking=accept-new` | Con contraseña guardada | Acepta la huella de un servidor nuevo; bloquea si cambió la de uno conocido |

### Clave SSH (recomendado)

Con una **clave SSH** no hace falta contraseña: el servidor verifica una clave privada que queda sólo en tu PC.

- **Cargarla en el programa:** en el campo **Clave SSH** de la conexión, elegí el archivo de la clave privada con **Examinar…** (por ejemplo `C:\Users\vos\.ssh\id_ed25519`). Se guarda sólo la **ruta**, nunca la clave. Con clave, al conectar no se pide contraseña.
- **Sin cargarla:** `ssh` también usa solo las claves de `C:\Users\vos\.ssh\` con nombre estándar (`id_ed25519`, `id_rsa`) y las del **agente de Windows** (servicio `ssh-agent`).
- **Frase de paso:** si la clave tiene, `ssh` la pide en su ventana. Para no escribirla cada vez, cargala una vez en el agente de Windows:

  ```powershell
  # Una sola vez, en PowerShell como administrador
  Set-Service ssh-agent -StartupType Automatic
  Start-Service ssh-agent
  # En PowerShell normal
  ssh-add $env:USERPROFILE\.ssh\id_ed25519
  ```

- **Pageant** (de PuTTY) no lo usa el `ssh` de Windows; sirve para WinSCP y FileZilla.

## Reconexión automática

- Si una conexión se cae sola, se reintenta a los **5 segundos**.
- Si falla **3 veces seguidas** antes de los **15 segundos** de abierta (por ejemplo, contraseña incorrecta o puerto ocupado), se detiene y avisa.
- **No** se reconecta si se cerró a mano: con **Desconectar**, cerrando su ventana o escribiendo `exit`.
- Para reconectar usa el usuario y la contraseña de la sesión, así no los vuelve a pedir. Si la contraseña no está disponible, la pide `ssh` en la nueva ventana.

Los tiempos se pueden cambiar al principio del script, en la sección *Configuración*:

```powershell
$KeepAliveSegundos   = 30
$KeepAliveIntentos   = 3
$EsperaReconexion    = 5
$FallosRapidosMax    = 3
$DuracionFalloRapido = 15
```

---

## Menú

### Archivo

- **Exportar conexiones (JSON):** si hay contraseñas guardadas, pregunta si incluirlas. Van **cifradas** y sólo sirven en **esta PC y con este usuario de Windows**: útil como backup. Guardar ese archivo en un lugar seguro.
- **Importar conexiones (JSON):** agrega las conexiones del archivo. Si un nombre ya existe, le agrega `(2)`, `(3)`... Las contraseñas que no se pueden descifrar en esta PC se descartan y se informa cuántas.
- **Salir.**

### Aplicar a todas

| Opción | Efecto |
|---|---|
| Activar / Desactivar reconexión automática | Cambia la opción en todas las conexiones |
| Guardar usuario | Marca la opción en todas; el usuario se pide y guarda al conectar si falta |
| No guardar usuario | Borra los usuarios guardados (pide confirmación) |
| Guardar contraseña | Marca la opción en todas; la contraseña se pide y guarda al conectar si falta |
| No guardar contraseña | Borra las contraseñas guardadas (pide confirmación) |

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
- Las contraseñas se cifran con **DPAPI** de Windows, atado a tu usuario y a esta PC: otro usuario u otra computadora no las pueden descifrar.
- La contraseña viaja a `ssh` cifrada en una variable de entorno que existe sólo para ese proceso; `askpass.exe` la descifra y se la entrega a `ssh`.
- `askpass.exe` sólo responde a pedidos de **contraseña**. Ante cualquier otra pregunta (huella del servidor, código de 2 pasos) no responde y la conexión se cancela.
- Un archivo exportado **con** contraseñas permite conectarse desde tu sesión de Windows: tratalo como sensible.
- La opción más segura sigue siendo usar **clave SSH**, sin guardar contraseña: cargala en el campo **Clave SSH** o en el agente de Windows (ver **Clave SSH**).

## Formato de `conexiones.json`

```json
[
  {
    "Id": "6f1c…",
    "Nombre": "VPS túneles",
    "Host": "200.1.2.3",
    "Puerto": 2222,
    "GuardarUsuario": true,
    "Usuario": "jmf",
    "GuardarPassword": false,
    "PasswordCifrada": "",
    "Tuneles": ["8181:127.0.0.1:81", "8025:127.0.0.1:8025", "8080:127.0.0.1:8080"],
    "SoloTunel": true,
    "Reconectar": true,
    "ClaveSSH": ""
  }
]
```

El mismo formato se usa para exportar e importar.

## Problemas frecuentes

| Síntoma | Causa / solución |
|---|---|
| "No se encontró ssh.exe" | Instalar el Cliente OpenSSH (ver Requisitos) |
| La contraseña guardada no se usa | `ssh -V` menor a 8.4: actualizar OpenSSH, o ingresar la contraseña en la ventana |
| Queda en *Conectando* | Falta escribir la contraseña en la ventana de `ssh`, o el servidor no responde |
| Se cierra enseguida con código 255 | Contraseña incorrecta, puerto local ocupado por otro túnel, o sin red |
| Se ven caracteres raros en los textos | El `.ps1` tiene que estar guardado en **UTF-8 con BOM** (si se edita, mantener esa codificación) |
| "La ejecución de scripts está deshabilitada" | Abrir con `SSHKeepAlive.cmd`, que usa `-ExecutionPolicy Bypass` |

---

## Historial de versiones

### 1.7.2 — 2026-12-08
- Dirección de GitHub corregida: https://github.com/jmfSoporteIT/sshkeepalive (cabecera, **Acerca de** y documentación).

### 1.7.1 — 2026-12-08
- Corregidos textos cortados en **Acerca de** (aviso de licencia) y en la ayuda del campo **Clave SSH**.

### 1.7.0 — 2026-12-08
- Las conexiones **Sólo túnel** con contraseña guardada o clave SSH abren su ventana **minimizada**.

### 1.6.0 — 2026-12-08
- Campo **Clave SSH** por conexión, con botón **Examinar…**: se pasa a `ssh` con `-i` y, con clave, no se pide contraseña. Se guarda sólo la ruta.
- La columna Opciones muestra **Clave** cuando la conexión la usa.
- Documentación: sección **Clave SSH**; se aclara que Pageant no aplica a esta app (sí a WinSCP/FileZilla).

### 1.5.0 — 2026-12-08
- Menú **Ayuda → Acerca de** con versión, autor, enlaces y aviso de licencia.
- Aviso de copyright y licencia GPL v3 en la cabecera del script.
- Los archivos de Windows pasan a la carpeta `Windows/`.

### 1.4.0 — 2026-12-08
- Interfaz en español e inglés, con el menú **Idioma / Language**. El idioma queda guardado en `ajustes.json`.

### 1.3.0 — 2026-12-08
- El aviso del pie pasa de "Conectando…" a "conectada" cuando la conexión queda activa.
- Selección en celeste claro para que se lea el estado.
- La selección se quita al conectar y con un clic en una zona vacía.
- Columna de casillas para conectar o desconectar varias conexiones juntas (con más de una conexión).
- Crédito del autor en el script y en la documentación.

### 1.2.0 — 2026-12-08
- Pie de la ventana con la ruta del archivo de datos (`conexiones.json`); con clic abre la carpeta.

### 1.1.0 — 2026-12-08
- Exportar con contraseñas cifradas (opcional), como backup en la misma PC.
- Importar conserva las contraseñas que se pueden descifrar en esta PC y descarta las demás, informando cuántas.
- En el campo Host se acepta `usuario@host`: separa el usuario automáticamente; si choca con el campo Usuario, avisa y marca ambos en rojo.
- Número de versión en el script y en el título de la ventana.

### 1.0.0 — 2026-12-08
- Primera versión: lista de conexiones con estado, Agregar / Editar / Eliminar, Conectar / Desconectar.
- Keepalive automático, túneles y modo sólo túnel.
- Guardado opcional de usuario y de contraseña (cifrada con DPAPI) por conexión.
- Reconexión automática por conexión y opciones para aplicar a todas.
- Botón Terminal por conexión.
- Exportar e importar en JSON.

---

Desarrollado por **Juan Manuel Filiberto** · [www.jmf.com.ar](https://www.jmf.com.ar) · 2026-12-08 · GitHub: [jmfSoporteIT/sshkeepalive](https://github.com/jmfSoporteIT/sshkeepalive)
