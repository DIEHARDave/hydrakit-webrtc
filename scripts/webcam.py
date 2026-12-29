#!/usr/bin/env python3
"""webcam.py add|remove: the feed's entry in Moonraker's webcam list, which
Mainsail and Fluidd show. An entry that is there already is left alone: the
user may have changed it."""

import json
import os
import re
import sys
import time
import urllib.parse
import urllib.request

STREAM = "/webcam4/camera"
ENTRY = {"name": "M1D WebRTC", "service": "webrtc-mediamtx",
         "stream_url": STREAM, "snapshot_url": "/webcam/?action=snapshot",
         "icon": "mdiWebcam", "aspect_ratio": "4:3", "target_fps": 15}


def port():
    data = os.environ.get("PRINTER_DATA", os.path.expanduser("~/printer_data"))
    section = ""
    try:
        with open(os.path.join(data, "config", "moonraker.conf")) as f:
            for line in f:
                if line.startswith("["):
                    section = line.strip()
                m = re.match(r"port\s*[:=]\s*(\d+)", line)
                if m and section == "[server]":
                    return int(m.group(1))
    except OSError:
        pass
    return 7125


def call(path, method="GET", data=None):
    req = urllib.request.Request(
        "http://127.0.0.1:%d%s" % (port(), path), method=method,
        data=None if data is None else json.dumps(data).encode(),
        headers={"Content-Type": "application/json"})
    with urllib.request.urlopen(req, timeout=10) as r:
        return json.load(r)["result"]


def webcams():
    # HydraKit may have restarted Moonraker a moment ago.
    for i in range(15):
        try:
            return call("/server/webcams/list")["webcams"]
        except (OSError, ValueError, KeyError):
            if i == 14:
                raise
            time.sleep(2)


def main():
    if sys.argv[1:] not in (["add"], ["remove"]):
        sys.exit(__doc__)
    try:
        ours = [c for c in webcams()
                if c.get("stream_url", "").rstrip("/") == STREAM]
        if sys.argv[1] == "add":
            if not ours:
                call("/server/webcams/item", "POST", ENTRY)
                print('Added the camera "%s"' % ENTRY["name"])
            return
        for cam in ours:
            query = ({"uid": cam["uid"]} if cam.get("uid")
                     else {"name": cam["name"]})
            call("/server/webcams/item?" + urllib.parse.urlencode(query),
                 "DELETE")
            print('Removed the camera "%s"' % cam["name"])
    except (OSError, ValueError, KeyError) as e:
        sys.exit("Moonraker's webcam list could not be changed: %s" % e)


if __name__ == "__main__":
    main()
