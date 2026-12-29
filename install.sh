#!/bin/bash
# hydrakit-webrtc installer: a WebRTC feed of the Sovol M1D's chamber camera.
# Run it on the printer as the printer's user (sovol), not root. Running it
# again is safe: it repairs what is missing and keeps your settings.
set -euo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/scripts/common.sh"

MTX=v1.23.0
MTX_SHA=012019f4a4b63f3b6a0fded157ec849b0731e16a650e074ce0111f6769dbb8ef
MTX_URL="https://github.com/bluenviron/mediamtx/releases/download/${MTX}/mediamtx_${MTX}_linux_arm64.tar.gz"
SITE=/etc/nginx/sites-available/mainsail

case "${1:-}" in
    "") ;;
    -h|--help) sed -n '2,4p' "$0"; exit 0 ;;
    *) die "unknown option $1 (see --help)" ;;
esac

# --- Checks: nothing is changed before all of them pass ---------------------
[ "$(id -u)" -ne 0 ] || die "run as the printer's user (sovol), not root"
[ "$(uname -m)" = aarch64 ] || die "this is not a Sovol M1D (no 64-bit ARM system)"
[ -d "$CONFIG_DIR" ] || die "${CONFIG_DIR} not found (set PRINTER_DATA)"
for tool in curl python3 ffmpeg sha256sum systemctl; do
    command -v "$tool" > /dev/null || die "$tool not found"
done
# (no "| grep -q": it closes the pipe early, which pipefail takes for an error)
[[ "$(ffmpeg -hide_banner -encoders 2> /dev/null)" == *libx264* ]] || die "ffmpeg has no H.264 encoder (libx264)"
grep -qs 'location /webcam4/' "$SITE" && grep -qs '127\.0\.0\.1:8083;' /etc/nginx/conf.d/upstreams.conf \
    || die "Sovol's nginx site has no /webcam4/ on port 8083, which the feed needs"
if grep -qsE '^port:[[:space:]]*8083' "${CONFIG_DIR}/crowsnest.conf"; then
    die "crowsnest.conf has a camera on port 8083, which the feed needs"
fi
if [ "$(systemctl is-active "$NAME" || true)" != active ] \
        && [ -n "$(ss -Hltun '( sport = :8083 or sport = :8189 or sport = :8654 )')" ]; then
    die "another program uses port 8083, 8189 or 8654, which the feed needs"
fi

# --- MediaMTX, the version this was tested with ------------------------------
if [ "$(cat "${DIR}/bin/VERSION" 2> /dev/null || true)" != "$MTX" ] || [ ! -x "${DIR}/bin/mediamtx" ]; then
    msg "Downloading MediaMTX ${MTX} (31 MB)"
    rm -rf "${DIR:?}/bin.new"
    mkdir -p "${DIR}/bin.new"
    curl -fsSL --retry 3 -o "${DIR}/bin.new/mtx.tar.gz" "$MTX_URL"
    echo "${MTX_SHA}  ${DIR}/bin.new/mtx.tar.gz" | sha256sum --check --quiet \
        || { rm -rf "${DIR:?}/bin.new"; die "the download is damaged or was changed; nothing was installed"; }
    tar -xzf "${DIR}/bin.new/mtx.tar.gz" -C "${DIR}/bin.new" mediamtx LICENSE
    rm "${DIR:?}/bin.new/mtx.tar.gz"
    echo "$MTX" > "${DIR}/bin.new/VERSION"
    rm -rf "${DIR:?}/bin"
    mv "${DIR}/bin.new" "${DIR}/bin"
fi

# --- Config --------------------------------------------------------------------
[ -f "$CONF" ] || cp "${DIR}/config/hydrakit-webrtc.conf" "$CONF"
mkdir -p "${DIR}/run"
chmod 700 "${DIR}/run"
[ -s "${DIR}/run/key" ] || (umask 077; head -c 16 /dev/urandom | od -An -tx1 | tr -d ' \n' > "${DIR}/run/key")
(umask 077; sed "s|@DIR@|${DIR}|; s|@KEY@|$(cat "${DIR}/run/key")|" "${DIR}/config/mediamtx.yml" > "${DIR}/run/mediamtx.yml")

# --- Service -------------------------------------------------------------------
msg "Starting the service"
sed "s|@DIR@|${DIR}|g; s|@USER@|$(id -un)|" "${DIR}/config/hydrakit-webrtc.service" > "${DIR}/run/unit"
if ! cmp -s "${DIR}/run/unit" "$UNIT"; then
    sudo install -m 644 "${DIR}/run/unit" "$UNIT"
    sudo systemctl daemon-reload
fi
sudo systemctl enable --quiet "$NAME"
sudo systemctl restart "$NAME"
for i in $(seq 30); do
    code=$(curl -s -m 5 -o /dev/null -w '%{http_code}' -X OPTIONS http://127.0.0.1:8083/camera/whep || true)
    [ "$code" = 204 ] && break
    sleep 1
done
[ "$code" = 204 ] || die "the service doesn't answer; see: journalctl -u ${NAME}"

"${DIR}/scripts/webcam.py" add \
    || warn "add it by hand: type WebRTC (MediaMTX), URL stream /webcam4/camera"
msg "Done. The camera \"M1D WebRTC\" is in Mainsail and Fluidd, beside the old one."
