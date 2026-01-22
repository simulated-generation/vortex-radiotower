#!/bin/sh

ffmpeg \
  -loglevel info \
  -re \
  -f flac \
  -i /var/lib/vortex-radiotower/audio.fifo \
  -c:a libmp3lame -b:a 128k -ac 2 \
  -f hls \
  -hls_time 4 \
  -hls_list_size 10 \
  -hls_flags delete_segments+append_list \
  /var/www/html/vortex-radiotower/live/stream.m3u8

