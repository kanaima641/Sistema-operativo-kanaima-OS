

#!/usr/bin/env bash
set -euo pipefail

# Kanaima-OS ISO Builder (versión corregida y más robusta)
# Crea un ISO booteable usando live-build.
# Ejecutar en VM/entorno de pruebas. Requiere root.

DEBIAN_FRONTEND=${DEBIAN_FRONTEND:-noninteractive}
WORKDIR=$(mktemp -d /tmp/kanaima-iso.XXXX)
trap 'rm -rf "$WORKDIR"' EXIT

log() { printf '=> %s\n' "$*"; }

if [ "$EUID" -ne 0 ]; then
    echo "❌ Este script debe ejecutarse como root (sudo)."
    exit 1
fi

log "Directorio de trabajo: $WORKDIR"

log "Instalando live-build y dependencias necesarias..."
apt-get update -y
apt-get install -y --no-install-recommends live-build live-boot squashfs-tools xorriso isolinux syslinux-efi git

cd "$WORKDIR"

# Ajusta según lo que soporte tu versión de live-build.
# Debian 13 "Triceratops" puede no ser reconocido por versiones viejas;
# usa "bookworm" o la cadena aceptada por tu live-build si falla.
LB_DIST=${LB_DIST:-triceratops}
log "Configurando live-build para distribución: $LB_DIST"

lb config \
    --distribution "$LB_DIST" \
    --architecture amd64 \
    --archive-areas "main contrib non-free" \
    --debootstrap-options "--variant=minbase" \
    --bootappend-live "boot=live components quiet splash" \
    --iso-application "Kanaima-OS" \
    --iso-preparer "Efraín" \
    --iso-publisher "Kanaima-OS Project" \
    --iso-volume "Kanaima-OS" \
    --cache false

# Paquetes que se incluirán en la imagen (añade o quita según necesidad)
mkdir -p config/package-lists
cat > config/package-lists/kanaima.list <<'EOF'
# Paquetes mínimos y aplicaciones incluidas
git
xfce4
xfce4-goodies
lightdm
lightdm-gtk-greeter
thunar
thunar-archive-plugin
audacious
vlc
ristretto
libreoffice-writer
libreoffice-calc
libassxc
thunderbird
simplescreenrecorder
gimp
inkscape
gparted
htop
ufw
gufw
transmission-gtk
file-roller
evince
galculator
brasero
build-essential
python3
python3-pip
vim
nano
EOF

# Hook que se ejecutará dentro del chroot (normal hooks)
mkdir -p config/hooks/normal
cat > config/hooks/normal/9999-install-kanaima.hook.chroot <<'EOF'
#!/usr/bin/env bash
set -euo pipefail

# Este script corre dentro del chroot durante lb build.
# No establece contraseñas en claro; crea usuario bloqueado y fuerza cambio.

USERNAME="kanaima"

# Crear usuario si no existe; dejar la cuenta bloqueada por seguridad
if ! id "$USERNAME" >/dev/null 2>&1; then
    useradd -m -s /bin/bash -G audio,video,netdev "$USERNAME" || true
    passwd -l "$USERNAME" || true
    chage -d 0 "$USERNAME" || true
fi

# Intentar instalar/configurar tema Platinum si git está disponible
if command -v git >/dev/null 2>&1; then
    cd /tmp || exit 0
    git clone --depth 1 https://github.com/grassmunk/Platinum9.git || true
    -d Platinum9/ClassicPlatinumStreamlined ]; then
        mkdir -p /usr/share/themes || true
        cp -r Platinum9/ClassicPlatinumStreamlined /usr/share/themes/ || true
    fi
    if [ -d Platinum9/PlatiPlus ]; then
        mkdir -p /usr/share/themes || true
        cp -r Platinum9/PlatiPlus /usr/share/themes/ || true
    fi
    if [ -d Platinum9/NineIcons ]; then
        mkdir -p /usr/share/icons || true
        cp -r Platinum9/NineIcons /usr/share/icons/ || true
    fi
p /usr/share/fonts/truetype/kanaima || true
    for f in Charcoal.ttf MONACO.TTF; do
        if [ -f "Platinum9/$f" ]; then
            cp "Platinum9/$f" /usr/share/fonts/truetype/kanaima/ || true
        fi
    done
    if command -v fc-cache >/dev/null 2>&1; then
        fc-cache -fv || true
    fi
fi

# Crear prefs de Firefox en skeleton (sin datos personales)
mkdir -p /etc/skel/.mozilla/firefox/default || true
cat > /etc/skel/.mozilla/firefox/default/user.js <<'ENDF'
user_pref("browser.startup.homepage", "about:blank");
user_pref("browser.newtabpage.enabled", false);
user_pref("webgl.disabled", true);
user_pref("layers.acceleration.disabled", true);
ENDF

# Crear fondo de pantalla simple si ImageMagick está disponible
mkdir -p /usr/share/backgrounds || true
if command -v convert >/dev/null 2>&1; then
    convert -size 1920x1080 xc:#c0c0c0 /usr/share/backgrounds/kanaima-platinum.png || true
fi

echo "✅ Hook de instalación completado."
EOF

chmod +x config/hooks/normal/9999-install-kanaima.hook.chroot

log "Construyendo la ISO (esto puede tardar mucho)..."
if ! lb build; then
    echo "⚠️ lb build falló. Revisa la salida para diagnosticar el problema."
    exit 1
fi

# Localizar el ISO generado (no asumir nombre fijo)
ISO_FILE=$(find . -maxdepth 3 -type f -name '*hybrid*.iso' -print -quit || true)
if [ -z "$ISO_FILE" ]; then
    ISO_FILE=$(find . -maxdepth 3 -type f -name '*.iso' -print -quit || true)
fi

if [ -z "$ISO_FILE" ]; then
    echo "❌ No se encontró ningún archivo .iso generado por lb build."
    exit 1
fi

TARGET="/root/kanaima-os.iso"
cp --reflink=auto "$ISO_FILE" "$TARGET"
log "ISO copiado a $TARGET (origen: $ISO_FILE)"
if [ -f "$TARGET" ]; then
    log "Tamaño del ISO: $(du -h "$TARGET" | cut -f1)"
fi

echo ""
echo "╔═══════════════════════════════════════════════════════════════╗"
echo "║     🎉 ISO DE KANAIMA-OS GENERADO CON ÉXITO 🎉              ║"
echo "╚═══════════════════════════════════════════════════════════════╝"

# Fin del script