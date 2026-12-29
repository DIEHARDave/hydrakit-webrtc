# hydrakit-webrtc

A WebRTC feed of the Sovol M1D's chamber camera, beside the one in Sovol's
firmware: video in H.264 instead of single JPEG pictures.

**RETIRED: too slow on the real M1D, not recommended.** Tried on a real, idle
printer on 2026-12-29: about 6 pictures per second at 1280x720 (the size the
camera delivers with Sovol's settings), with processor core 3 fully busy.
Klipper showed no trouble, but it was never tried during a print. Sovol's own
feed is the better one.

The processor has to encode the video here. The M1D's chip has a hardware
encoder, but Sovol's 4.9 kernel has no open driver for it, and Allwinner's
library has no license that allows passing it on.

## Install

It is not in HydraKit's plugin list. See "By hand" below.

The camera "M1D WebRTC" then is in Mainsail's and Fluidd's list. The old camera
stays; hide the one you don't want in the interface's webcam settings.
`uninstall.sh` removes the new camera and leaves the old one as it was.

## What it does to the printer

- `ffmpeg` (part of Sovol's system) takes the pictures from Sovol's own camera
  feed and encodes them. It runs only while somebody watches, and stops about
  five seconds after the last viewer has left.
- Sovol runs Klipper on processor core 1. The feed stays on core 3, and gets
  only the time nothing else on that core wants.
- [MediaMTX](https://github.com/bluenviron/mediamtx) (MIT license) sends the
  video to the browser. The installer downloads the version this was tested
  with and checks its SHA-256.
- Nothing of Sovol's is changed. Its nginx already passes `/webcam4/` on to
  port 8083, which only a fourth camera would use.

## Settings

`hydrakit-webrtc.conf`, beside `printer.cfg`: pictures per second, bandwidth,
and where the pictures come from. A change applies the next time somebody opens
the feed. The picture's size is that of Sovol's feed.

## Limits

- For your home network, or a VPN into it: the video goes straight from the
  printer (port 8189, UDP or TCP) to the browser, with no server on the
  internet in between. Remote access that only passes web pages on doesn't
  carry it; use the old camera there.
- Anybody on your network can watch, as with Sovol's own feed.

## By hand

```
git clone https://github.com/DIEHARDave/hydrakit-webrtc.git ~/hydrakit-webrtc
~/hydrakit-webrtc/install.sh
```

`uninstall.sh` takes it out again. `journalctl -u hydrakit-webrtc` has its log.

## License

GPL-3.0. MediaMTX, which is downloaded and not part of this repo, is MIT.
