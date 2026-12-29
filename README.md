# hydrakit-webrtc

A WebRTC feed of the Sovol M1D's chamber camera, beside the one in Sovol's
firmware. Video in H.264 instead of single JPEG pictures: smoother, for less
bandwidth.

**EXPERIMENTAL: tested on an emulated M1D only, never on a real printer.** The
printer's processor encodes the video. How much that takes on the real M1D has
not been measured, so watch your first print with the feed open.

## Install

It is a plugin of [HydraKit](https://github.com/DIEHARDave/hydrakit), off until
you turn it on: `PLUGINS` in Mainsail's or Fluidd's console, or
`ENABLE_PLUGIN NAME=hydrakit-webrtc`.

The camera "M1D WebRTC" then is in Mainsail's and Fluidd's list. The old camera
stays; hide the one you don't want in the interface's webcam settings. Turning
the plugin off removes the new camera and leaves the old one as it was.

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
