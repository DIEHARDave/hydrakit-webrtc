#!/bin/bash
# Takes hydrakit-webrtc out. Run it as the printer's user (sovol), not root.
# Sovol's own camera feed was never changed. Your hydrakit-webrtc.conf stays if
# you changed it.
set -euo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/scripts/common.sh"

[ "$(id -u)" -ne 0 ] || die "run as the printer's user (sovol), not root"

"${DIR}/scripts/webcam.py" remove || warn "delete the camera \"M1D WebRTC\" by hand"
if [ -f "$UNIT" ]; then
    msg "Removing the service"
    sudo systemctl disable --quiet --now "$NAME"
    sudo rm -f /etc/systemd/system/hydrakit-webrtc.service
    sudo systemctl daemon-reload
fi
if cmp -s "${DIR}/config/hydrakit-webrtc.conf" "$CONF"; then rm "$CONF"; fi
rm -rf "${DIR:?}/bin" "${DIR:?}/bin.new" "${DIR:?}/run"
msg "Done."
