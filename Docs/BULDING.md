docs/BUILD.md

```markdown
# Guía para construir el ISO de Kanaima-OS desde cero

Esta guía explica paso a paso cómo generar el archivo ISO de Kanaima-OS utilizando el script `Kanaima-ISO.sh`. Está pensada para quienes quieran construir su propia copia del sistema operativo, personalizarlo o verificar que el código fuente funciona correctamente.

---

## ⚠️ Advertencia inicial

**Este proceso es DEMANDANTE.** Construir un ISO desde cero requiere:

- **Buena conexión a internet** (descargará varios gigabytes de paquetes).
- **Tiempo** (el proceso puede tomar entre 1 y 3 horas según tu hardware y conexión).
- **Espacio en disco** (al menos 10 GB libres para los archivos temporales).
- **Paciencia** (el proceso es automatizado, pero es largo).

Si solo quieres instalar Kanaima-OS, descarga el ISO directamente desde la sección de
 [Releases](https://github.com/kanaima641/sistema-operativo-kanaima-os/releases) y no necesitas leer esta guía.

---

## 📋 Requisitos previos

Para poder construir el ISO, necesitas:

- Una computadora con **Debian 12 (Bookworm)** o **Debian 13 (Triceratops)**.
- Acceso **root** (sudo).
- Conexión a internet.
- Al menos **10 GB de espacio libre** en disco.
- Paquetes base instalados (git, curl, etc.).

---

## 🚀 Paso 1: Clonar el repositorio

Abre una terminal y clona el repositorio de Kanaima-OS en tu computadora:

```bash
git clone https://github.com/tuusuario/kanaima-os.git
cd kanaima-os
```

(Reemplaza tuusuario con tu nombre de usuario de GitHub, o usa el repositorio oficial cuando esté disponible.)

---

🛠️ Paso 2: Dar permisos al script

El script Kanaima-ISO.sh debe tener permisos de ejecución. Hazlo así:

```bash
chmod +x Kanaima-ISO.sh
```

---

📦 Paso 3: Ejecutar el script (como root)

El script necesita permisos de superusuario para instalar dependencias y construir el sistema. Ejecútalo con:

```bash
sudo ./Kanaima-ISO.sh
```

🔍 ¿Qué hace el script?

Acción Detalle
Instala dependencias live-build, squashfs-tools, xorriso, isolinux, syslinux-efi, etc.
Crea un directorio de trabajo En /tmp/kanaima-iso.XXXX
Configura live-build Define la distribución Debian 13 "Triceratops", arquitectura amd64, etc.
Define paquetes Instala las aplicaciones incluidas en el sistema Kanaima-OS.
Ejecuta un hook Dentro del chroot, configura el tema Platinum, Firefox y el usuario.
Construye el ISO Con lb build (la parte más larga).
Busca el ISO generado Lo copia a /root/kanaima-os.iso

---

🎯 Paso 4: Ubicar el ISO generado

Cuando el script termine, el ISO estará en:

```bash
/root/kanaima-os.iso
```

Puedes verificar su tamaño con:

```bash
du -h /root/kanaima-os.iso
```

---

🔧 Personalización (opcional)

Si quieres modificar el ISO para adaptarlo a tus necesidades, puedes editar el script antes de ejecutarlo:

Qué modificar Dónde
Paquetes incluidos En config/package-lists/kanaima.list (dentro del script).
Configuración del tema En el hook config/hooks/normal/9999-install-kanaima.hook.chroot.
Distribución base Cambia la variable LB_DIST (ej: LB_DIST=bookworm para Debian 12).
Arquitectura Cambia --architecture amd64 por i386, arm64, etc.

Ejemplo para cambiar la distribución:

```bash
sudo LB_DIST=bookworm ./Kanaima-ISO.sh
```

---

🧪 Probar el ISO (opcional)

Antes de distribuir el ISO, es recomendable probarlo en una máquina virtual.

Con VirtualBox (gratuito)

1. Crea una nueva máquina virtual.
2. Asigna al menos 1 GB de RAM y 20 GB de disco.
3. En "Almacenamiento", monta el ISO en la unidad de CD/DVD.
4. Inicia la máquina y prueba que Kanaima-OS arranque correctamente.

Con QEMU (desde Linux)

```bash
qemu-system-x86_64 -m 2048 -cdrom /root/kanaima-os.iso -boot d
```
