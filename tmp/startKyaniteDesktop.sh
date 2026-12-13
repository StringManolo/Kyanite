#!/usr/bin/env brush
# ============================================================
# Kyanite Desktop
# Openbox + wallpaper manager
# ============================================================

export HOME=/root
export DISPLAY="${DISPLAY:-127.0.0.1:1}"

WALL_DIR="$HOME/Pictures/Wallpapers"
TMP_DIR="/tmp/kyanite-desktop"
BASE_URL="https://raw.githubusercontent.com/stringmanolo/kyanite/main/art"

MAGICK="/usr/bin/magick-im7.q16"
DISPLAY_BIN="/usr/bin/display-im7.q16"

WALL_COUNT=8
AUTO=1
INTERVAL=5

INDEX_FILE="$TMP_DIR/index"
COMMAND_FILE="$TMP_DIR/command"
AUTO_FILE="$TMP_DIR/auto"
INTERVAL_FILE="$TMP_DIR/interval"

OPENBOX_PID=""
XTERM_PID=""
DISPLAY_PID=""

CURRENT_WALL=""
LAST_CHANGE=0
LAST_WIDTH=0
LAST_HEIGHT=0

# ============================================================
# Limpieza y señales
# ============================================================

cleanup() {
    echo 'Dentro de cleanup'
    STATUS="$1"

    # Evitar que las señales vuelvan a ejecutar cleanup.
    trap '' INT TERM
    trap - EXIT

    echo
    echo "[!] Cerrando Kyanite Desktop..."

    # Terminar los procesos que hemos iniciado.
    for PID in "$DISPLAY_PID" "$XTERM_PID" "$OPENBOX_PID"; do
        if [ -n "$PID" ]; then
            kill -TERM "$PID" 2>/dev/null
        fi
    done

    # Darles un instante para terminar.
    sleep 0.3

    # Evitar que un proceso atascado bloquee la salida.
    for PID in "$DISPLAY_PID" "$XTERM_PID" "$OPENBOX_PID"; do
        if [ -n "$PID" ]; then
            kill -KILL "$PID" 2>/dev/null
        fi
    done

    rm -rf "$TMP_DIR"

    echo "[+] Kyanite Desktop detenido."
    exit "$STATUS"
}

trap 'cleanup 130' INT
trap 'cleanup 143' TERM
trap 'cleanup $?' EXIT

# ============================================================
# Comandos externos
# ============================================================

case "$1" in
    next|prev)
        mkdir -p "$TMP_DIR"
        printf '%s\n' "$1" > "$COMMAND_FILE"
        exit 0
        ;;

    auto)
        mkdir -p "$TMP_DIR"

        case "$2" in
            on)
                echo 1 > "$AUTO_FILE"
                ;;
            off)
                echo 0 > "$AUTO_FILE"
                ;;
            *)
                echo "Uso: $0 auto on|off"
                exit 1
                ;;
        esac

        exit 0
        ;;

    interval)
        if ! [ "$2" -gt 0 ] 2>/dev/null; then
            echo "Uso: $0 interval MINUTOS"
            exit 1
        fi

        mkdir -p "$TMP_DIR"
        echo "$(( $2 * 60 ))" > "$INTERVAL_FILE"
        exit 0
        ;;

    "")
        ;;

    *)
        echo "Uso:"
        echo "  $0"
        echo "  $0 next"
        echo "  $0 prev"
        echo "  $0 auto on|off"
        echo "  $0 interval MINUTOS"
        exit 1
        ;;
esac

# ============================================================
# Comprobaciones
# ============================================================

echo "[*] Comprobando X11..."

if ! xdpyinfo >/dev/null 2>&1; then
    echo "[!] No se puede conectar al servidor X11."
    exit 1
fi

if [ ! -x "$MAGICK" ] || [ ! -x "$DISPLAY_BIN" ]; then
    echo "[!] No se encuentra ImageMagick."
    exit 1
fi

mkdir -p "$WALL_DIR" "$TMP_DIR"

# ============================================================
# Configuración del tema Openbox
# ============================================================

echo "[*] Configurando tema Kyanite..."

THEME_DIR="/usr/share/themes/Kyanite/openbox-3"
RC_DIR="$HOME/.config/openbox"
RC_FILE="$RC_DIR/rc.xml"

mkdir -p "$THEME_DIR" "$RC_DIR"

cat > "$THEME_DIR/themerc" <<'EOF'
# Kyanite Openbox Theme

border.width: 1
padding.width: 3
padding.height: 2

window.handle.width: 0
window.client.padding.width: 1
window.client.padding.height: 1

window.label.text.justify: center

window.active.title.bg: flat
window.active.title.bg.color: #263746
window.active.label.bg: parentrelative
window.active.label.text.color: #E8F7FA
window.active.border.color: #303942
window.active.client.color: #17232D

window.inactive.title.bg: flat
window.inactive.title.bg.color: #353B42
window.inactive.label.bg: parentrelative
window.inactive.label.text.color: #B5C0C8
window.inactive.border.color: #303942
window.inactive.client.color: #17232D

window.*.button.*.bg: parentrelative

window.active.button.*.image.color: #E8F7FA
window.inactive.button.*.image.color: #A0ADB7

window.active.button.*.hover.bg: flat
window.active.button.*.hover.bg.color: #36C5D8
window.active.button.*.hover.image.color: #10232B

window.active.button.*.pressed.bg: flat
window.active.button.*.pressed.bg.color: #208C9C

menu.border.width: 1
menu.border.color: #263746
menu.overlap: 0

menu.items.bg: flat
menu.items.bg.color: #202B35
menu.items.text.color: #E0EAF0
menu.items.disabled.text.color: #71818D

menu.items.active.bg: flat
menu.items.active.bg.color: #176F82
menu.items.active.text.color: #FFFFFF

menu.title.bg: flat
menu.title.bg.color: #263746
menu.title.text.color: #55D6E8

osd.border.width: 1
osd.border.color: #303942
osd.bg: flat
osd.bg.color: #202B35
osd.label.text.color: #E8F7FA
EOF

if [ ! -f "$RC_FILE" ]; then
    cp /etc/xdg/openbox/rc.xml "$RC_FILE"
fi

# Seleccionar el tema y el diseño de botones.
if [ -f "$RC_FILE" ]; then
    awk '
    /<theme>/ { inside=1 }
    inside && /<name>/ {
        sub(/<name>[^<]*<\/name>/, "<name>Kyanite</name>")
    }
    inside && /<titleLayout>/ {
        sub(/<titleLayout>[^<]*<\/titleLayout>/,
            "<titleLayout>LIMC</titleLayout>")
    }
    /<\/theme>/ { inside=0 }
    { print }
    ' "$RC_FILE" > "$RC_FILE.tmp" && mv "$RC_FILE.tmp" "$RC_FILE"
fi

# ============================================================
# Descargar wallpapers que falten
# ============================================================

download_wallpapers() {
    echo "[Wallpaper] Comprobando colección..."

    N=1

    while [ "$N" -le "$WALL_COUNT" ]; do
        FILE="kyawall${N}.png"
        DEST="$WALL_DIR/$FILE"

        if [ ! -s "$DEST" ]; then
            echo "[Wallpaper] Descargando $FILE..."

            TEMP="$DEST.download"

            if command -v curl >/dev/null 2>&1; then
                curl -fLsS "$BASE_URL/$FILE" -o "$TEMP"
            elif command -v wget >/dev/null 2>&1; then
                wget -q "$BASE_URL/$FILE" -O "$TEMP"
            else
                echo "[!] Necesitas curl o wget para descargar wallpapers."
                return 1
            fi

            if [ -s "$TEMP" ]; then
                mv "$TEMP" "$DEST"
            else
                rm -f "$TEMP"
                echo "[!] No se pudo descargar $FILE."
            fi
        fi

        N=$((N + 1))
    done
}

download_wallpapers || echo "[!] Algunas imágenes no están disponibles."

# ============================================================
# Estado inicial
# ============================================================

[ -s "$INDEX_FILE" ] || echo 1 > "$INDEX_FILE"
[ -s "$AUTO_FILE" ] || echo 1 > "$AUTO_FILE"
[ -s "$INTERVAL_FILE" ] || echo "$INTERVAL" > "$INTERVAL_FILE"

INDEX=$(cat "$INDEX_FILE")
AUTO=$(cat "$AUTO_FILE")
INTERVAL=$(cat "$INTERVAL_FILE")

# ============================================================
# Openbox
# ============================================================

echo "[*] Iniciando Openbox..."

openbox --replace >/tmp/kyanite-openbox.log 2>&1 &
OPENBOX_PID=$!

sleep 2
openbox --reconfigure >/dev/null 2>&1

# ============================================================
# Terminal
# ============================================================

echo "[*] Iniciando xterm..."

xterm -geometry 80x24+10+40 >/tmp/kyanite-xterm.log 2>&1 &
XTERM_PID=$!

# ============================================================
# Funciones de wallpaper
# ============================================================

get_resolution() {
    RES=$(xdpyinfo 2>/dev/null | awk '/dimensions:/{print $2; exit}')

    W=${RES%x*}
    H=${RES#*x}

    case "$W:$H" in
        *[!0-9:]*|"":*|*:"")
            return 1
            ;;
    esac

    return 0
}

render_wallpaper() {
    FILE="$1"
    SOURCE="$WALL_DIR/$FILE"

    [ -s "$SOURCE" ] || return 1

    get_resolution || return 1

    echo "[Wallpaper] Aplicando $FILE (${W}x${H})"

    # Fondo ampliado y desenfocado.
    "$MAGICK" "$SOURCE" \
        -resize "${W}x${H}^" \
        -gravity center \
        -extent "${W}x${H}" \
        -blur 0x18 \
        /tmp/kyanite-wallpaper-bg.png || return 1

    # Imagen original completa, ajustada sin recortar.
    "$MAGICK" "$SOURCE" \
        -resize "${W}x${H}" \
        /tmp/kyanite-wallpaper-fg.png || return 1

    # Composición final.
    "$MAGICK" /tmp/kyanite-wallpaper-bg.png \
        /tmp/kyanite-wallpaper-fg.png \
        -gravity center \
        -composite \
        /tmp/kyanite-wallpaper.png || return 1

    # Sustituir el proceso que muestra el wallpaper.
    if [ -n "$DISPLAY_PID" ]; then
        kill -TERM "$DISPLAY_PID" 2>/dev/null
        sleep 0.2
        kill -KILL "$DISPLAY_PID" 2>/dev/null
    fi

    "$DISPLAY_BIN" -window root /tmp/kyanite-wallpaper.png \
        >/tmp/kyanite-display.log 2>&1 &

    DISPLAY_PID=$!

    LAST_WIDTH=$W
    LAST_HEIGHT=$H
    CURRENT_WALL="$FILE"
    LAST_CHANGE=$(date +%s)

    return 0
}

change_wallpaper() {
    DIRECTION="$1"

    if [ "$DIRECTION" = "next" ]; then
        INDEX=$((INDEX + 1))
        [ "$INDEX" -gt "$WALL_COUNT" ] && INDEX=1
    else
        INDEX=$((INDEX - 1))
        [ "$INDEX" -lt 1 ] && INDEX=$WALL_COUNT
    fi

    echo "$INDEX" > "$INDEX_FILE"

    FILE="kyawall${INDEX}.png"

    if [ -s "$WALL_DIR/$FILE" ]; then
        render_wallpaper "$FILE"
    fi
}

# ============================================================
# Wallpaper inicial
# ============================================================

if [ "$INDEX" -lt 1 ] || [ "$INDEX" -gt "$WALL_COUNT" ]; then
    INDEX=1
fi

render_wallpaper "kyawall${INDEX}.png"

echo "[*] Gestor de wallpapers activo."
echo "[*] Presentación automática: $([ "$AUTO" = 1 ] && echo ON || echo OFF)"
echo "[*] Intervalo: ${INTERVAL}s"
echo "[+] Kyanite Desktop iniciado."
echo "[+] Ctrl+C para cerrar el escritorio."

# ============================================================
# Bucle principal
# ============================================================

while :; do

    # Leer comandos externos.
    if [ -s "$COMMAND_FILE" ]; then
        COMMAND=$(cat "$COMMAND_FILE")
        rm -f "$COMMAND_FILE"

        case "$COMMAND" in
            next)
                change_wallpaper next
                ;;
            prev)
                change_wallpaper prev
                ;;
        esac
    fi

    # Leer configuración automática.
    if [ -s "$AUTO_FILE" ]; then
        AUTO=$(cat "$AUTO_FILE")
    fi

    if [ -s "$INTERVAL_FILE" ]; then
        NEW_INTERVAL=$(cat "$INTERVAL_FILE")

        case "$NEW_INTERVAL" in
            ''|*[!0-9]*)
                ;;
            *)
                [ "$NEW_INTERVAL" -gt 0 ] && INTERVAL="$NEW_INTERVAL"
                ;;
        esac
    fi

    # Detectar cambios de resolución.
    if get_resolution; then
        if [ "$W" != "$LAST_WIDTH" ] || [ "$H" != "$LAST_HEIGHT" ]; then
            echo "[Wallpaper] Resolución modificada: ${W}x${H}"
            render_wallpaper "$CURRENT_WALL"
        fi
    fi

    # Cambio automático.
    NOW=$(date +%s)

    if [ "$AUTO" = 1 ]; then
        ELAPSED=$((NOW - LAST_CHANGE))

        if [ "$ELAPSED" -ge "$INTERVAL" ]; then
            change_wallpaper next
        fi
    fi

        sleep 1
    if [ "$?" -eq 130 ]; then
        cleanup 130
    fi
done
