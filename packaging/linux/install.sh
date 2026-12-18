#!/usr/bin/env bash
# Instala o Informatica - BINFAE-GL para o usuário atual (sem sudo).
#   App:     ~/.local/share/binfae-desktop
#   Comando: ~/.local/bin/binfae-desktop
#   Menu:    ~/.local/share/applications/com.binfae.binfae_desktop.desktop
# Uso: ./install.sh            (instala/atualiza)
#      ./install.sh --remove   (desinstala; os backups em Documentos são mantidos)
set -euo pipefail

APP_NAME="Informatica - BINFAE-GL"
APP_ID="com.binfae.binfae_desktop"
DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
INSTALL_DIR="$DATA_HOME/binfae-desktop"
BIN_DIR="$HOME/.local/bin"
DESKTOP_FILE="$DATA_HOME/applications/$APP_ID.desktop"
ICON_FILE="$DATA_HOME/icons/hicolor/scalable/apps/$APP_ID.svg"

if [[ "${1:-}" == "--remove" ]]; then
  rm -rf "$INSTALL_DIR" "$INSTALL_DIR.old"
  rm -f "$BIN_DIR/binfae-desktop" "$DESKTOP_FILE" "$ICON_FILE"
  command -v update-desktop-database >/dev/null && update-desktop-database "$DATA_HOME/applications" 2>/dev/null || true
  echo "$APP_NAME removido."
  exit 0
fi

SRC_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [[ ! -x "$SRC_DIR/binfae_desktop" ]]; then
  echo "Erro: execute este script de dentro da pasta extraída do pacote (binfae-desktop/)." >&2
  exit 1
fi

if [[ "$SRC_DIR" != "$INSTALL_DIR" ]]; then
  mkdir -p "$(dirname "$INSTALL_DIR")"
  rm -rf "$INSTALL_DIR.new"
  cp -a "$SRC_DIR" "$INSTALL_DIR.new"
  rm -rf "$INSTALL_DIR"
  mv "$INSTALL_DIR.new" "$INSTALL_DIR"
fi

mkdir -p "$BIN_DIR" "$(dirname "$DESKTOP_FILE")" "$(dirname "$ICON_FILE")"
ln -sf "$INSTALL_DIR/binfae_desktop" "$BIN_DIR/binfae-desktop"
cp "$INSTALL_DIR/binfae-desktop.svg" "$ICON_FILE"

cat > "$DESKTOP_FILE" <<DESKTOP
[Desktop Entry]
Type=Application
Name=$APP_NAME
Comment=Gestão de Patrimônio e Informática - BINFAE-GL
Exec="$INSTALL_DIR/binfae_desktop"
Path=$INSTALL_DIR
Icon=$APP_ID
Terminal=false
Categories=Office;Utility;
StartupWMClass=binfae_desktop
DESKTOP
chmod +x "$DESKTOP_FILE"

# Atalho na Área de Trabalho, se existir.
DESKTOP_DIR="$(command -v xdg-user-dir >/dev/null && xdg-user-dir DESKTOP || echo "$HOME/Desktop")"
if [[ -d "$DESKTOP_DIR" && "$DESKTOP_DIR" != "$HOME" ]]; then
  cp "$DESKTOP_FILE" "$DESKTOP_DIR/$APP_ID.desktop"
  chmod +x "$DESKTOP_DIR/$APP_ID.desktop"
  command -v gio >/dev/null && gio set "$DESKTOP_DIR/$APP_ID.desktop" metadata::trusted true 2>/dev/null || true
fi

command -v update-desktop-database >/dev/null && update-desktop-database "$DATA_HOME/applications" 2>/dev/null || true

if ! command -v zenity >/dev/null && ! command -v kdialog >/dev/null; then
  echo "Aviso: instale o 'zenity' (ex.: sudo apt install zenity) para escolher arquivos (fotos e planilhas) no app."
fi

echo "$APP_NAME instalado em $INSTALL_DIR"
echo "Abra pelo menu de aplicativos ou execute: $INSTALL_DIR/binfae_desktop"
