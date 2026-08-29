#!/usr/bin/env bash
set -euo pipefail

# Kanaima-OS Full Installer (versión mejorada)
# Ejecutar primero en una VM/entorno de pruebas.
# Recomendado: inspecciona el script antes de ejecutarlo.
#
# Nota: Este script realiza cambios de sistema (instalación de paquetes,
# creación de usuario, escritura en /etc). Requiere root.

DEBIAN_FRONTEND=${DEBIAN_FRONTEND:-noninteractive}
TMPDIR=$(mktemp -d)
PASSWORD_FILE="/root/kanaima_initial_password.txt"
WELCOME_FLAG="/tmp/kanaima-firstboot"
FONT_DST="/usr/share/fonts/truetype/kanaima"
THEME_DST="/usr/share/themes"
ICON_DST="/usr/share/icons"
SKEL_XFCE_DIR="/etc/skel/.config/xfce4/xfconf/xfce-perchannel-xml"

cleanup() {
    rm -rf "$TMPDIR"
}
trap cleanup EXIT

log() { echo "=> $*"; }

# Comprobación de root
if [ "$EUID" -ne 0 ]; then
    echo "❌ Este script debe ejecutarse como root (sudo)."
    exit 1
fi

log "Actualizando repositorios..."
apt-get update
apt-get upgrade -y

# Paquetes agrupados para eficiencia
BASE_PKGS=(
    xfce4 xfce4-goodies lightdm lightdm-gtk-greeter
    curl wget git ufw gufw network-manager
    pulseaudio pipewire cups system-config-printer
    vim nano htop neofetch
    firefox-esr libreoffice
)
EXTRA_PKGS=(
    gimp inkscape vlc audacious pcmanfm galculator
    xfce4-screenshooter xfce4-taskmanager xfce4-terminal
    thunar thunar-archive-plugin ristretto mousepad keepassxc thunderbird
    simplescreenrecorder gparted transmission-gtk file-roller evince brasero
    build-essential python3 python3-pip
)

log "Instalando paquetes base (puede tardar)..."
apt-get install -y --no-install-recommends "${BASE_PKGS[@]}"

log "Instalando paquetes extra (puede tardar)..."
# Intentar instalar extras, pero no abortar todo el script si fallan paquetes opcionales
if ! apt-get install -y --no-install-recommends "${EXTRA_PKGS[@]}"; then
    log "Advertencia: fallaron algunos paquetes extra. Continuando..."
fi

# Tema Platinum (descarga y copia segura)
if command -v git >/dev/null 2>&1; then
    log "Clonando tema Platinum9..."
    if git clone --depth 1 https://github.com/grassmunk/Platinum9.git "$TMPDIR/Platinum9"; then
        # Copiar temas si existen
        if [ -d "$TMPDIR/Platinum9/ClassicPlatinumStreamlined" ]; then
            mkdir -p "$THEME_DST"
            cp -r "$TMPDIR/Platinum9/ClassicPlatinumStreamlined" "$THEME_DST/" || log "No se pudo copiar ClassicPlatinumStreamlined"
        fi
        if [ -d "$TMPDIR/Platinum9/PlatiPlus" ]; then
            mkdir -p "$THEME_DST"
            cp -r "$TMPDIR/Platinum9/PlatiPlus" "$THEME_DST/" || log "No se pudo copiar PlatiPlus"
        fi
        if [ -d "$TMPDIR/Platinum9/NineIcons" ]; then
            mkdir -p "$ICON_DST"
            cp -r "$TMPDIR/Platinum9/NineIcons" "$ICON_DST/" || log "No se pudo copiar NineIcons"
        fi
        # Fuentes
        mkdir -p "$FONT_DST"
        for f in Charcoal.ttf MONACO.TTF; do
            if [ -f "$TMPDIR/Platinum9/$f" ]; then
                cp "$TMPDIR/Platinum9/$f" "$FONT_DST/" || log "No se pudo copiar fuente $f"
            fi
        done
        if command -v fc-cache >/dev/null 2>&1; then
            fc-cache -fv || true
        fi
    else
        log "git clone falló; omitiendo instalación del tema."
    fi
else
    log "git no disponible; omitiendo descarga de tema."
fi

# Crear configuración en /etc/skel (xfce)
mkdir -p "$SKEL_XFCE_DIR"

cat > "$SKEL_XFCE_DIR/xfwm4.xml" <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<channel name="xfwm4">
  <property name="general" type="empty">
    <property name="theme" type="string" value="PlatiPlus"/>
    <property name="button_layout" type="string" value="O|HMC"/>
    <property name="button_offset" type="int" value="0"/>
    <property name="button_spacing" type="int" value="0"/>
    <property name="move_opacity" type="int" value="100"/>
    <property name="resize_opacity" type="int" value="100"/>
    <property name="show_dock_shadow" type="bool" value="false"/>
    <property name="show_frame_shadow" type="bool" value="false"/>
    <property name="show_popup_shadow" type="bool" value="false"/>
    <property name="workspace_count" type="int" value="1"/>
  </property>
</channel>
EOF

cat > "$SKEL_XFCE_DIR/xfce4-panel.xml" <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<channel name="xfce4-panel">
  <property name="panels" type="empty">
    <property name="panel-0" type="empty">
      <property name="position" type="string" value="p=8;x=0;y=0"/>
      <property name="size" type="uint" value="28"/>
      <property name="length" type="uint" value="100"/>
      <property name="length-adjust" type="bool" value="true"/>
      <property name="autohide" type="bool" value="false"/>
      <property name="background-color" type="string" value="#c0c0c0"/>
      <property name="plugins" type="empty">
        <property name="plugin-1" type="string" value="applicationsmenu"/>
        <property name="plugin-2" type="string" value="separator"/>
        <property name="plugin-3" type="string" value="tasklist"/>
        <property name="plugin-4" type="string" value="separator"/>
        <property name="plugin-5" type="string" value="clock"/>
        <property name="plugin-6" type="string" value="separator"/>
        <property name="plugin-7" type="string" value="systray"/>
      </property>
    </property>
  </property>
</channel>
EOF

mkdir -p /etc/skel/.config/gtk-3.0
cat > /etc/skel/.config/gtk-3.0/settings.ini <<'EOF'
[Settings]
gtk-theme-name=ClassicPlatinumStreamlined
gtk-icon-theme-name=NineIcons
gtk-font-name=Charcoal CY 10
gtk-cursor-theme-name=Adwaita
gtk-cursor-theme-size=24
EOF

# Firefox prefs skeleton
mkdir -p /etc/skel/.mozilla/firefox/default
cat > /etc/skel/.mozilla/firefox/default/user.js <<'EOF'
// Kanaima-OS Firefox prefs (productivity)
user_pref("browser.startup.homepage", "about:blank");
user_pref("browser.newtabpage.enabled", false);
user_pref("webgl.disabled", true);
user_pref("layers.acceleration.disabled", true);
EOF

# Wallpaper
mkdir -p /usr/share/backgrounds
if command -v convert >/dev/null 2>&1; then
    if ! convert -size 1920x1080 xc:#c0c0c0 /usr/share/backgrounds/kanaima-platinum.png; then
        log "convert falló; se omitió creación del fondo"
    fi
else
    log "ImageMagick (convert) no disponible; creando placeholder de texto."
    cat > /usr/share/backgrounds/kanaima-platinum.txt <<EOF
Fondo de pantalla Kanaima-OS
Color: Gris claro (#c0c0c0)
Tamaño: 1920x1080
EOF
fi

# Welcome script para primer arranque
cat > /etc/profile.d/kanaima-welcome.sh <<'EOF'
#!/bin/bash
if [ -f /tmp/kanaima-firstboot ]; then
    echo "👋 Bienvenido a Kanaima-OS"
    echo "Por seguridad, cambia la contraseña del usuario 'kanaima' en el primer inicio."
    rm -f /tmp/kanaima-firstboot
fi
EOF
chmod +x /etc/profile.d/kanaima-welcome.sh

# Crear usuario kanaima de forma segura
USERNAME="kanaima"
if id "$USERNAME" >/dev/null 2>&1; then
    log "Usuario $USERNAME ya existe; no se creará."
else
    log "Creando usuario $USERNAME (contraseña generada y guardada en $PASSWORD_FILE)"
    useradd -m -s /bin/bash -G audio,video,netdev "$USERNAME"

    # Generar contraseña aleatoria segura
    if command -v openssl >/dev/null 2>&1; then
        PW=$(openssl rand -base64 12)
    else
        PW=$(tr -dc 'A-Za-z0-9!@#$%^-_' </dev/urandom | head -c 12 || echo "Kanaima123")
    fi

    # Establecer contraseña y forzar cambio al primer login
    echo "${USERNAME}:${PW}" | chpasswd
    chage -d 0 "$USERNAME" || true

    # Copiar skeleton y ajustar permisos
    cp -r /etc/skel/. "/home/${USERNAME}/" || true
    chown -R "${USERNAME}:${USERNAME}" "/home/${USERNAME}" || true

    # Guardar contraseña en archivo root-only y con permiso 600
    printf 'User: %s\nPassword: %s\n' "$USERNAME" "$PW" > "$PASSWORD_FILE"
    chmod 600 "$PASSWORD_FILE"
    touch "$WELCOME_FLAG"
fi

# Firewall
if command -v ufw >/dev/null 2>&1; then
    ufw allow 22/tcp || true
    ufw allow 80/tcp || true
    ufw allow 443/tcp || true
    ufw --force enable || true
else
    log "ufw no disponible; omitiendo configuración de firewall."
fi

log "Instalación completada. Reinicia el sistema en un entorno de pruebas."

# End of script

¿Quieres que adapte esta versión a:
- añadir opciones (--dry-run, --yes), o
- forzar autologin, o
- generar un branch/PR en un repositorio con este script?