#!/usr/bin/env python3
"""
Kanaima-OS Builder (refactor seguro y robusto)
Soporta: Python 3.8+
Resumen: script para preparar una imagen Debian/XFCE con temática "Platinum".
Nota: Este script realiza cambios de sistema (requiere root para ejecutar las acciones reales).
Uso recomendado:
  - Primero inspecciona con --dry-run
  - Luego ejecuta con --yes en una VM/contener/entorno de pruebas.

Autor original: Efraín
Revisión/Refactor: GitHub Copilot Chat Assistant
Licencia: GPLv3 (respectando la intención original)
"""

import argparse
import datetime
import getpass
import logging
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path
from typing import List, Optional

# --- Configuración de logging ---
logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s %(levelname)s: %(message)s",
    datefmt="%Y-%m-%d %H:%M:%S",
)
logger = logging.getLogger("kanaima-builder")


# --- Helpers ---
def is_root() -> bool:
    try:
        return os.geteuid() == 0
    except AttributeError:
        # Windows fallback (no euid)
        return False


def safe_run(
    cmd: List[str],
    *,
    check: bool = True,
    capture_output: bool = False,
    input_data: Optional[bytes] = None,
    dry_run: bool = False,
    env: Optional[dict] = None,
) -> subprocess.CompletedProcess:
    """
    Ejecuta un comando de forma segura, con logs y soporte dry-run.
    Evita shell=True para seguridad.
    """
    logger.debug("Command: %s", " ".join(cmd))
    if dry_run:
        logger.info("[dry-run] %s", " ".join(cmd))
        return subprocess.CompletedProcess(cmd, 0, stdout=b"", stderr=b"")

    try:
        result = subprocess.run(
            cmd,
            check=check,
            capture_output=capture_output,
            input=input_data,
            env=env,
        )
        if capture_output:
            return result
        return result
    except subprocess.CalledProcessError as e:
        logger.error("Error ejecutando: %s (returncode=%s)", " ".join(cmd), e.returncode)
        if e.stdout:
            logger.error("stdout: %s", e.stdout.decode(errors="ignore"))
        if e.stderr:
            logger.error("stderr: %s", e.stderr.decode(errors="ignore"))
        raise


def cmd_available(name: str) -> bool:
    return shutil.which(name) is not None


def atomic_write(path: Path, data: str, *, mode: int = 0o644, backup: bool = True) -> None:
    """Escribe de forma atómica a path; hace backup si existe"""
    path.parent.mkdir(parents=True, exist_ok=True)
    if path.exists() and backup:
        stamp = datetime.datetime.utcnow().strftime("%Y%m%dT%H%M%SZ")
        bak = path.with_suffix(path.suffix + f".bak.{stamp}")
        shutil.copy2(path, bak)
        logger.info("Backup creado: %s", bak)
    tmp = path.with_suffix(path.suffix + ".tmp")
    tmp.write_text(data, encoding="utf-8")
    os.chmod(tmp, mode)
    tmp.replace(path)
    logger.info("Escrito: %s", path)


def copy_tree_safe(src: Path, dst: Path, *, dry_run: bool = False) -> None:
    """Copia un árbol de directorios con manejo de errores y backup si dst existe"""
    if dry_run:
        logger.info("[dry-run] copytree %s -> %s", src, dst)
        return
    if not src.exists():
        raise FileNotFoundError(f"Fuente no encontrada: {src}")
    if dst.exists():
        stamp = datetime.datetime.utcnow().strftime("%Y%m%dT%H%M%SZ")
        bak = Path(str(dst) + f".bak.{stamp}")
        shutil.move(str(dst), str(bak))
        logger.info("Mover %s -> %s (backup)", dst, bak)
    shutil.copytree(src, dst)
    logger.info("Copiado %s -> %s", src, dst)


# --- Builder class ---
class KanaimaBuilder:
    def __init__(self, args: argparse.Namespace):
        self.dry_run = args.dry_run
        self.yes = args.yes
        self.install_extra = not args.no_extra
        self.autologin = args.autologin
        self.force_wine_reg = args.force_wine_reg
        self.packages_base = [
            "xfce4",
            "lightdm",
            "wine",
            "libreoffice",
            "firefox-esr",
            "git",
            "curl",
            "wget",
            "xfce4-goodies",
            "lxappearance",
            "pulseaudio",
            "pipewire",
            "cups",
            "system-config-printer",
            "network-manager",
            "firewall-config",
            "ufw",
            "vim",
            "nano",
            "htop",
            "neofetch",
        ]
        self.packages_extra = [
            "gimp",
            "inkscape",
            "vlc",
            "audacious",
            "pcmanfm",
            "galculator",
            "xfce4-screenshooter",
            "xfce4-taskmanager",
            "xfce4-terminal",
        ]
        # Make sure /etc/skel paths are created in methods as needed.

    def require_root_or_exit(self) -> None:
        if not is_root():
            logger.error("Este script debe ejecutarse como root (sudo).")
            sys.exit(1)

    def apt_update_upgrade(self) -> None:
        if not cmd_available("apt-get"):
            logger.error("apt-get no disponible en este sistema.")
            raise EnvironmentError("apt-get no disponible")
        logger.info("Actualizando repositorios (apt-get update && upgrade)...")
        safe_run(["apt-get", "update"], dry_run=self.dry_run)
        safe_run(["apt-get", "upgrade", "-y"], dry_run=self.dry_run)

    def install_packages(self, packages: List[str]) -> None:
        if not packages:
            return
        if not cmd_available("apt-get"):
            logger.error("apt-get no disponible; no se puede instalar paquetes.")
            raise EnvironmentError("apt-get no disponible")
        # Agrupar en una sola llamada a apt-get install
        cmd = ["apt-get", "install", "-y"] + packages
        logger.info("Instalando paquetes: %s", " ".join(packages))
        safe_run(cmd, dry_run=self.dry_run)

    def download_platinum_theme(self) -> None:
        repo_url = "https://github.com/grassmunk/Platinum9.git"
        if not cmd_available("git"):
            logger.warning("git no está disponible; omitiendo descarga de tema.")
            return
        logger.info("Descargando tema desde %s", repo_url)
        with tempfile.TemporaryDirectory() as td:
            tdpath = Path(td)
            clone_dir = tdpath / "Platinum9"
            safe_run(["git", "clone", repo_url, str(clone_dir)], dry_run=self.dry_run)
            # Copiar temas, iconos y fuentes si existen
            try:
                if (clone_dir / "ClassicPlatinumStreamlined").exists():
                    copy_tree_safe(clone_dir / "ClassicPlatinumStreamlined", Path("/usr/share/themes/ClassicPlatinumStreamlined"), dry_run=self.dry_run)
                if (clone_dir / "PlatiPlus").exists():
                    copy_tree_safe(clone_dir / "PlatiPlus", Path("/usr/share/themes/PlatiPlus"), dry_run=self.dry_run)
                if (clone_dir / "NineIcons").exists():
                    copy_tree_safe(clone_dir / "NineIcons", Path("/usr/share/icons/NineIcons"), dry_run=self.dry_run)
                # Fuentes: chequear archivos antes de copiar
                fonts_dst = Path("/usr/share/fonts/truetype/platinum")
                if not self.dry_run:
                    fonts_dst.mkdir(parents=True, exist_ok=True)
                for font_name in ["Charcoal.ttf", "MONACO.TTF"]:
                    src_font = clone_dir / font_name
                    if src_font.exists():
                        if self.dry_run:
                            logger.info("[dry-run] copy %s -> %s", src_font, fonts_dst)
                        else:
                            shutil.copy2(src_font, fonts_dst / src_font.name)
                            logger.info("Copiada fuente %s", src_font.name)
            except Exception:
                logger.exception("Error copiando tema; continuaré con el resto.")
            # Actualizar cache de fuentes si fc-cache disponible
            if cmd_available("fc-cache"):
                safe_run(["fc-cache", "-fv"], dry_run=self.dry_run)
            else:
                logger.debug("fc-cache no disponible; omitiendo actualización de caché de fuentes.")

    def configure_window_manager(self) -> None:
        logger.info("Configurando xfwm4 (skel)...")
        dest = Path("/etc/skel/.config/xfce4/xfconf/xfce-perchannel-xml/xfwm4.xml")
        content = """<?xml version="1.0" encoding="UTF-8"?>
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
</channel>"""
        atomic_write(dest, content, mode=0o644)

    def configure_panel(self) -> None:
        logger.info("Configurando panel XFCE (skel)...")
        dest = Path("/etc/skel/.config/xfce4/xfconf/xfce-perchannel-xml/xfce4-panel.xml")
        content = """<?xml version="1.0" encoding="UTF-8"?>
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
</channel>"""
        atomic_write(dest, content, mode=0o644)

    def configure_gtk_theme(self) -> None:
        logger.info("Configurando tema GTK (skel)...")
        dest3 = Path("/etc/skel/.config/gtk-3.0/settings.ini")
        dest2 = Path("/etc/skel/.gtkrc-2.0")
        gtk3 = """[Settings]
gtk-theme-name=ClassicPlatinumStreamlined
gtk-icon-theme-name=NineIcons
gtk-font-name=Charcoal CY 10
gtk-cursor-theme-name=Adwaita
gtk-cursor-theme-size=24
gtk-toolbar-style=GTK_TOOLBAR_TEXT
"""
        gtk2 = """# GTK2 theme settings
gtk-theme-name="ClassicPlatinumStreamlined"
gtk-icon-theme-name="NineIcons"
gtk-font-name="Charcoal CY 10"
"""
        atomic_write(dest3, gtk3, mode=0o644)
        atomic_write(dest2, gtk2, mode=0o644)

    def configure_firefox(self) -> None:
        logger.info("Configurando Firefox (skel user.js)...")
        dest = Path("/etc/skel/.mozilla/firefox/default/user.js")
        content = """// Kanaima-OS Firefox Configuration
user_pref("browser.startup.homepage", "about:blank");
user_pref("browser.newtabpage.enabled", false);
user_pref("extensions.pocket.enabled", false);
user_pref("browser.urlbar.suggest.history", false);
user_pref("privacy.trackingprotection.enabled", true);
user_pref("privacy.donottrackheader.enabled", true);
user_pref("media.autoplay.default", 5);
user_pref("webgl.disabled", true);
user_pref("layers.acceleration.disabled", true);
"""
        atomic_write(dest, content, mode=0o644)

    def configure_wine(self) -> None:
        logger.info("Configurando Wine (opcional)...")
        if not cmd_available("wine") and not cmd_available("winecfg"):
            logger.warning("Wine no disponible; omitiendo configuración de Wine.")
            return
        # Crear WINEPREFIX en /root/.wine de forma segura (no ejecutar winecfg interactivo)
        wine_prefix = Path("/root/.wine")
        if self.dry_run:
            logger.info("[dry-run] mkdir -p %s", str(wine_prefix))
        else:
            wine_prefix.mkdir(parents=True, exist_ok=True)
        # Escribir un archivo "system.reg" básico solo si se solicita fuerza
        if self.force_wine_reg:
            reg = wine_prefix / "system.reg"
            reg_content = (
                '[Software\\Microsoft\\Windows NT\\CurrentVersion]\n'
                '"CurrentVersion"="6.1"\n'
                '"CurrentBuild"="7601"\n'
                '"ProductName"="Windows 7"\n'
            )
            atomic_write(reg, reg_content, mode=0o600)
            logger.info("WINE system.reg escrito en %s", reg)
        else:
            logger.info("Para registrar ajustes de Wine, re-ejecuta con --force-wine-reg")

    def configure_lightdm(self) -> None:
        logger.info("Configurando LightDM (si existe)...")
        conf_path = Path("/etc/lightdm/lightdm.conf")
        greeter_conf = Path("/etc/lightdm/lightdm-gtk-greeter.conf")
        lightdm_conf_content = "[Seat:*]\nuser-session=xfce\n"
        if self.autologin:
            lightdm_conf_content += "autologin-user=kanaima\nautologin-user-timeout=5\n"
        greeter_content = "[greeter]\ntheme-name=ClassicPlatinumStreamlined\nicon-theme-name=NineIcons\n"
        # Escribir atómicamente (crear backups)
        atomic_write(conf_path, lightdm_conf_content, mode=0o644)
        atomic_write(greeter_conf, greeter_content, mode=0o644)

    def configure_network_and_firewall(self) -> None:
        logger.info("Configurando red y firewall (ufw + NetworkManager)...")
        if cmd_available("ufw"):
            safe_run(["ufw", "allow", "22"], dry_run=self.dry_run)
            safe_run(["ufw", "allow", "80"], dry_run=self.dry_run)
            safe_run(["ufw", "allow", "443"], dry_run=self.dry_run)
            safe_run(["ufw", "--force", "enable"], dry_run=self.dry_run)
        else:
            logger.warning("ufw no disponible; omitiendo configuración de firewall.")
        if cmd_available("systemctl"):
            safe_run(["systemctl", "enable", "NetworkManager"], dry_run=self.dry_run)
        else:
            logger.debug("systemctl no disponible; omitiendo enable NetworkManager.")

    def create_wallpaper(self) -> None:
        logger.info("Creando fondo de pantalla (simple)...")
        dst_dir = Path("/usr/share/backgrounds")
        dst_file = dst_dir / "kanaima-platinum.png"
        if self.dry_run:
            logger.info("[dry-run] mkdir -p %s", dst_dir)
        else:
            dst_dir.mkdir(parents=True, exist_ok=True)
        if cmd_available("convert"):
            safe_run(["convert", "-size", "1920x1080", "xc:#c0c0c0", str(dst_file)], dry_run=self.dry_run)
        else:
            # Crear placeholder de texto si convert no está disponible
            if self.dry_run:
                logger.info("[dry-run] write placeholder text %s", dst_file.with_suffix(".txt"))
            else:
                with open(dst_file.with_suffix(".txt"), "w", encoding="utf-8") as f:
                    f.write("Fondo de pantalla Kanaima-OS\nColor: Gris claro (#c0c0c0)\nTamaño: 1920x1080\n")
                logger.info("ImageMagick no disponible; creado placeholder %s", dst_file.with_suffix(".txt"))

    def create_user(self) -> None:
        username = "kanaima"
        logger.info("Creando usuario por defecto '%s' (seguro)...", username)
        # Crear usuario si no existe
        try:
            import pwd
            pwd.getpwnam(username)
            logger.info("Usuario %s ya existe; omitiendo creación.", username)
            user_exists = True
        except KeyError:
            user_exists = False

        if not user_exists:
            safe_run(["useradd", "-m", "-s", "/bin/bash", username], dry_run=self.dry_run)
            # Generar contraseña aleatoria segura y guardar en /root
            password = None
            if not self.dry_run:
                import secrets
                password = secrets.token_urlsafe(12)
                # Set password via chpasswd stdin
                safe_run(["chpasswd"], input_data=f"{username}:{password}\n".encode(), dry_run=self.dry_run)
                # Force password change on first login
                safe_run(["chage", "-d", "0", username], dry_run=self.dry_run)
                # Save password to root-only file
                pw_file = Path("/root") / f"{username}_initial_password.txt"
                pw_file.write_text(f"User: {username}\nPassword: {password}\n", encoding="utf-8")
                os.chmod(pw_file, 0o600)
                logger.info("Contraseña inicial guardada en %s (permiso 600).", pw_file)
            else:
                logger.info("[dry-run] crear usuario %s y generar contraseña", username)
        else:
            logger.info("No se modificaron contraseñas ni home por seguridad.")

        # Copiar configuración de /etc/skel al home del usuario si existiera y es seguro hacerlo
        if not self.dry_run:
            try:
                home = Path(f"/home/{username}")
                if home.exists():
                    safe_run(["cp", "-r", "/etc/skel/.", str(home)], dry_run=self.dry_run)
                    safe_run(["chown", "-R", f"{username}:{username}", str(home)], dry_run=self.dry_run)
            except Exception:
                logger.exception("Error copiando /etc/skel al home del usuario.")

    def build(self) -> None:
        logger.info("Iniciando proceso de build Kanaima-OS")
        # Comprobaciones previas
        self.require_root_or_exit()
        # Update/upgrade
        self.apt_update_upgrade()
        # Instalar paquetes base
        self.install_packages(self.packages_base)
        # Instalar paquetes extra (opcional)
        if self.install_extra:
            self.install_packages(self.packages_extra)
        # Temas, configuraciones y otros ajustes
        self.download_platinum_theme()
        self.configure_window_manager()
        self.configure_panel()
        self.configure_gtk_theme()
        self.configure_firefox()
        self.configure_wine()
        self.configure_lightdm()
        self.configure_network_and_firewall()
        self.create_wallpaper()
        self.create_user()
        logger.info("Build finalizado. Recomendado: reiniciar en entorno de pruebas.")


def parse_args() -> argparse.Namespace:
    ap = argparse.ArgumentParser(description="Kanaima-OS Builder (refactor seguro)")
    ap.add_argument("--dry-run", action="store_true", help="Mostrar acciones sin ejecutarlas")
    ap.add_argument("--yes", action="store_true", help="Ejecutar sin solicitar confirmación")
    ap.add_argument("--no-extra", action="store_true", help="No instalar paquetes extra opcionales")
    ap.add_argument("--autologin", action="store_true", help="Habilitar autologin para usuario kanaima (no recomendado en producción)")
    ap.add_argument("--force-wine-reg", action="store_true", help="Escribir system.reg básico en /root/.wine (solo si quieres)")
    ap.add_argument("--verbose", action="store_true", help="Modo verbose (debug logging)")
    return ap.parse_args()


def confirm_or_exit(args: argparse.Namespace) -> None:
    if args.dry_run:
        logger.info("Modo dry-run activado. No se harán cambios.")
        return
    if args.yes:
        return
    # Prompt interactive confirmation
    prompt = "Este script hará cambios en el sistema. ¿Deseas continuar? [y/N]: "
    ans = input(prompt).strip().lower()
    if ans not in ("y", "yes"):
        logger.info("Operación cancelada por el usuario.")
        sys.exit(0)


def main() -> None:
    args = parse_args()
    if args.verbose:
        logg