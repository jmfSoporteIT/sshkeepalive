# SSH KeepAlive

**Mantiene vivas tus conexiones y túneles SSH en Windows (PowerShell) y Linux (Python).**
**Keeps your SSH connections and tunnels alive on Windows (PowerShell) and Linux (Python).**

[Español](#español) · [English](#english)

---

## Español

SSH KeepAlive es una aplicación con ventana para abrir y **mantener vivas** varias conexiones SSH, con túneles o sin ellos. Muestra el estado de cada una, las reconecta si se caen y te evita volver a abrirlas a mano cada vez que se cortan por inactividad.

### Funciones

- Lista de conexiones con estado en tiempo real: **Activo**, **Conectando**, **Reconectando** o **Inactivo**.
- **Keepalive** automático (`ServerAliveInterval`) para que la conexión no se corte por inactividad.
- **Túneles** (`-L`) y modo **sólo túnel** (`-N`), que abre su ventana minimizada cuando no hay nada que escribir.
- **Reconexión automática** por conexión, que se detiene sola si falla varias veces seguidas.
- Botón **Terminal** para abrir una consola a cada servidor.
- **Varias a la vez:** tildá conexiones y conectalas o desconectalas juntas.
- **Clave SSH** por conexión (`-i`), sin contraseña.
- Usuario y contraseña **opcionales**. La contraseña se guarda **cifrada**: con DPAPI en Windows y con el llavero del sistema en Linux.
- Detecta `usuario@host` escrito en el campo Host.
- **Exportar e importar** las conexiones en JSON; el mismo formato sirve en los dos sistemas.
- Interfaz en **español e inglés**.

### Descarga y uso

| Sistema | Carpeta | Cómo se abre | Documentación |
|---|---|---|---|
| Windows 10/11 | [`Windows/`](Windows/) | Doble clic en `SSHKeepAlive.cmd` | [SSHKeepAlive.md](Windows/SSHKeepAlive.md) |
| Linux con escritorio | [`Linux/`](Linux/) | `./sshkeepalive.py` | [SSHKeepAlive-Linux.md](Linux/SSHKeepAlive-Linux.md) |

**Windows:** necesita el Cliente OpenSSH, que viene con Windows 10 y 11. Para usar contraseñas guardadas hace falta OpenSSH 8.4 o superior.

**Linux:**

```bash
sudo apt install python3 python3-tk openssh-client libsecret-tools openssl xdotool
chmod +x sshkeepalive.py
./sshkeepalive.py
./sshkeepalive.py --instalar-acceso   # opcional: lo agrega al menú de aplicaciones
```

### Seguridad

- Las contraseñas nunca se guardan en texto plano, y guardarlas es opcional.
- Se pueden descifrar sólo con tu usuario, en tu PC.
- La opción más segura sigue siendo usar **clave SSH**, sin guardar contraseña: se elige en el campo **Clave SSH** de cada conexión, o se carga en el agente (`ssh-agent` en Linux, el agente de Windows en Windows).

---

## English

SSH KeepAlive is a GUI application to open and **keep alive** several SSH connections, with or without tunnels. It shows the status of each one, reconnects them when they drop, and saves you from reopening them every time they close due to inactivity.

### Features

- Connection list with real-time status: **Active**, **Connecting**, **Reconnecting** or **Inactive**.
- Automatic **keepalive** (`ServerAliveInterval`) so connections don't drop when idle.
- **Tunnels** (`-L`) and **tunnel-only** mode (`-N`), whose window opens minimized when there's nothing to type.
- Per-connection **auto-reconnect**, which stops by itself after several failures in a row.
- **Terminal** button to open a console to each server.
- **Several at once:** check connections and connect or disconnect them together.
- Per-connection **SSH key** (`-i`), no password needed.
- **Optional** username and password. The password is stored **encrypted**: DPAPI on Windows, the system keyring on Linux.
- Detects `user@host` typed in the Host field.
- **Export and import** connections as JSON; the same format works on both systems.
- **Spanish and English** interface.

### Download and usage

| System | Folder | How to run | Documentation (Spanish) |
|---|---|---|---|
| Windows 10/11 | [`Windows/`](Windows/) | Double-click `SSHKeepAlive.cmd` | [SSHKeepAlive.md](Windows/SSHKeepAlive.md) |
| Linux with a desktop | [`Linux/`](Linux/) | `./sshkeepalive.py` | [SSHKeepAlive-Linux.md](Linux/SSHKeepAlive-Linux.md) |

**Windows:** requires the OpenSSH Client, which ships with Windows 10 and 11. Saved passwords need OpenSSH 8.4 or later.

**Linux:**

```bash
sudo apt install python3 python3-tk openssh-client libsecret-tools openssl xdotool
chmod +x sshkeepalive.py
./sshkeepalive.py
./sshkeepalive.py --instalar-acceso   # optional: adds it to the applications menu
```

### Security

- Passwords are never stored in plain text, and saving them is optional.
- Only your user, on your PC, can decrypt them.
- The safest option is still an **SSH key**, without saving a password: choose it in each connection's **SSH key** field, or load it into the agent (`ssh-agent` on Linux, the Windows agent on Windows).

---

## Apoyá el proyecto / Support the project

Si te resulta útil, podés invitarme un café. / If you find it useful, you can buy me a coffee.

[![PayPal](https://img.shields.io/badge/PayPal-Donar%20%2F%20Donate-00457C?logo=paypal&logoColor=white)](https://paypal.me/jmfSoporteIT)
[![Mercado Pago](https://img.shields.io/badge/Mercado%20Pago-Donar%20%2F%20Donate-00B1EA?logo=mercadopago&logoColor=white)](https://link.mercadopago.com.ar/jmfsolucionesdesegur)

---

## Licencia / License

Copyright © 2026 **Juan Manuel Filiberto** · [www.jmf.com.ar](https://www.jmf.com.ar) · [GitHub](https://github.com/jmfSoporteIT/sshkeepalive)

Distribuido bajo la **GNU General Public License v3.0**. Ver [`LICENSE`](LICENSE).
Distributed under the **GNU General Public License v3.0**. See [`LICENSE`](LICENSE).
