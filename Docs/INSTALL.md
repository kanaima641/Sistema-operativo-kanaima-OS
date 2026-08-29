docs/INSTALL.md

```markdown
# Guía de instalación de Kanaima-OS

Kanaima-OS es un sistema operativo basado en Debian, diseñado para ser **soberano, productivo y anti-dopamínico**. Esta guía te llevará paso a paso desde la descarga del ISO hasta tu primer inicio de sesión.

---

## 📋 Requisitos previos

- **Un USB** de al menos **4 GB** (se borrará todo su contenido).
- **Una computadora** con:
  - Arquitectura **x86_64** (64 bits).
  - **1 GB de RAM** mínimo (recomendado: 2 GB).
  - **20 GB de espacio** en disco (recomendado: 40 GB).
  - Soporte para arranque desde USB (la mayoría de las PC lo tienen).
- **Conexión a internet** (para descargar el ISO y, opcionalmente, para actualizar durante la instalación).

---

## 📥 Paso 1: Descargar el ISO

1. Ve a la sección **[Releases](https://github.com/kanaima641/sistema-operativa-kanaima-os/releases)** del repositorio de Kanaima-OS en GitHub.
2. Descarga el archivo `kanaima-os.iso` (el más reciente).
3. Verifica que el archivo no esté dañado (si hay un archivo `.sha256`, puedes usarlo para comprobar la integridad).

---

## 📀 Paso 2: Grabar el ISO en el USB

### En Windows (con Rufus)

1. Descarga e instala **[Rufus](https://rufus.ie/)**.
2. Inserta el USB en tu computadora.
3. Abre Rufus y selecciona el USB en el campo "Dispositivo".
4. Haz clic en "SELECCIONAR" y elige el archivo `kanaima-os.iso`.
5. Deja las opciones por defecto (GPT o MBR según tu PC) y haz clic en "EMPEZAR".
6. Confirma que quieres borrar el contenido del USB y espera a que termine.

### En Linux (con `dd`)

1. Inserta el USB y descubre su nombre de dispositivo con:
   ```bash
   lsblk
```

(normalmente es /dev/sdX, donde X es una letra, ej: /dev/sdb)

2. Asegúrate de que el dispositivo sea el correcto para no sobrescribir tu disco duro.
3. Ejecuta:
   ```bash
   sudo dd if=kanaima-os.iso of=/dev/sdX bs=4M status=progress
   ```
4. Espera a que termine y luego expulsa el USB.

En macOS (con dd)

1. Abre la Terminal y descubre el identificador del USB con:
   ```bash
   diskutil list
   ```
2. Desmonta el USB (sin expulsarlo):
   ```bash
   diskutil unmountDisk /dev/diskX
   ```
3. Graba el ISO:
   ```bash
   sudo dd if=kanaima-os.iso of=/dev/rdiskX bs=4m
   ```
4. Expulsa el USB cuando termine.

---

🚀 Paso 3: Arrancar desde el USB

1. Inserta el USB en la computadora donde quieras instalar Kanaima-OS.
2. Reinicia la computadora.
3. Durante el arranque, presiona la tecla para entrar al menú de arranque (generalmente F12, ESC, F10, F2 o DEL).
4. Selecciona el USB como dispositivo de arranque.
5. Si aparece un menú, elige "Iniciar Kanaima-OS" o "Live".

---

🛠️ Paso 4: Instalar Kanaima-OS

Kanaima-OS aún no tiene un instalador gráfico automático. Deberás realizar la instalación manual desde el sistema en vivo. Sigue estos pasos con cuidado:

1. Una vez que arranque el sistema en vivo, abre la terminal (puedes usar Ctrl+Alt+T).
2. Conéctate a internet (si es posible) para facilitar la instalación de paquetes.
3. Ejecuta el instalador automático (el script que hemos preparado):
   ```bash
   sudo apt update && sudo apt install -y git
   git clone https://github.com/tuusuario/kanaima-os.git
   cd kanaima-os
   sudo ./Kanaima-full.sh
   ```
   (Este script instala el sistema completo en el disco duro.)
4. Si prefieres una instalación más ligera o personalizada, puedes instalar Debian manualmente y luego ejecutar el script sobre el sistema ya instalado.
5. Cuando termine, el script habrá creado un usuario kanaima con una contraseña temporal. El sistema te pedirá que la cambies al primer inicio.
6. Reinicia y retira el USB.

---

🖥️ Paso 5: Primer inicio

· Usuario: kanaima
· Contraseña: La que generó el script (se guardó en /root/kanaima_initial_password.txt).

Si no encuentras la contraseña, puedes reiniciar en modo de recuperación y restablecerla manualmente.

Cambia tu contraseña inmediatamente:

```bash
passwd
```