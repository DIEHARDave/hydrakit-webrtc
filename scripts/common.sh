# What the scripts share (sourced).

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PRINTER_DATA="${PRINTER_DATA:-${HOME}/printer_data}"
CONFIG_DIR="${PRINTER_DATA}/config"
CONF="${CONFIG_DIR}/hydrakit-webrtc.conf"
NAME=hydrakit-webrtc
UNIT="/etc/systemd/system/${NAME}.service"

msg() { printf '\033[1;32m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33mNOTE:\033[0m %s\n' "$*"; }
die() { printf '\033[1;31mERROR:\033[0m %s\n' "$*" >&2; exit 1; }

# setting NAME DEFAULT PATTERN: a value of hydrakit-webrtc.conf, or the default
# where it is missing or not what PATTERN allows
setting() {
    local v
    v=$(sed -n "s/^$1[ \t]*[:=][ \t]*\([^ \t#]*\).*/\1/p" "$CONF" 2> /dev/null | tail -n 1 | tr -d '\r')
    [[ "$v" =~ ^($3)$ ]] && echo "$v" || echo "$2"
}
