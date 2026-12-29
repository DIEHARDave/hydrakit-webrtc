#!/bin/bash
# Turns the camera's JPEG pictures into H.264 for MediaMTX, which starts this
# when somebody opens the feed and stops it a few seconds after the last one
# has left. One thread each: the service has one core.
. "$(dirname "${BASH_SOURCE[0]}")/common.sh"

fps=$(setting fps 15 '[1-9]|[12][0-9]|30')
rate=$(setting bitrate 1500 '[1-9][0-9]{2,3}')
src=$(setting source http://127.0.0.1:8080/stream 'https?://[^ ]+')

exec ffmpeg -nostdin -hide_banner -loglevel error \
    -f mpjpeg -use_wallclock_as_timestamps 1 -fflags nobuffer -threads 1 -i "$src" \
    -an -vf "fps=${fps},scale=trunc(iw/2)*2:trunc(ih/2)*2:out_range=tv,format=yuv420p" \
    -c:v libx264 -preset ultrafast -tune zerolatency -profile:v baseline -threads 1 \
    -b:v "${rate}k" -maxrate "${rate}k" -bufsize "${rate}k" -g "$((fps * 2))" \
    -f rtsp -rtsp_transport tcp "rtsp://hydrakit:$(cat "${DIR}/run/key")@127.0.0.1:8654/camera"
