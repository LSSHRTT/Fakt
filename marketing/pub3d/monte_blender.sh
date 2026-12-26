#!/bin/bash
# bash monte_blender.sh <film> <images de Blender> <calques de calques.mjs> <sortie.mp4> : pose sous-titres et carte de fin sur le rendu Blender, avec le son à -14 LUFS (depuis marketing/pub3d)
# Après la dernière image de Blender, la carte de fin (opaque) prend toute la place : l'image dessous est simplement tenue.
set -euo pipefail
W=$(mktemp -d); python3 sons/mix.py "$1" "$W/a.wav"
M=$(ffmpeg -hide_banner -i "$W/a.wav" -af loudnorm=I=-14:TP=-1.5:LRA=11:print_format=json -f null - 2>&1 | sed -n '/^{/,/^}/p')
v() { python3 -c "import json,sys;print(json.loads(sys.argv[1])['$1'])" "$M"; }
N=$(ls "$3" | grep -cE '^[0-9]{5}\.png$')
ffmpeg -v error -y -framerate 30 -i "$2/%05d.png" -framerate 30 -i "$3/%05d.png" -i "$W/a.wav" \
  -filter_complex "[0:v]format=gbrp,tpad=stop_mode=clone:stop=-1[b];[b][1:v]overlay=format=gbrp:shortest=1,scale=out_color_matrix=bt709:out_range=tv,format=yuv420p[v];[2:a]loudnorm=I=-14:TP=-1.5:LRA=11:measured_I=$(v input_i):measured_TP=$(v input_tp):measured_LRA=$(v input_lra):measured_thresh=$(v input_thresh):offset=$(v target_offset):linear=true,alimiter=limit=0.72:level=false:attack=1:release=60[a]" \
  -map "[v]" -map "[a]" -frames:v "$N" -ar 48000 -c:v libx264 -preset medium -crf "${CRF:-19}" -maxrate 18M -bufsize 36M -colorspace bt709 -color_primaries bt709 -color_trc bt709 -c:a aac -b:a 256k -aac_tns 0 -aac_pns 0 -aac_is 0 -movflags +faststart -shortest "$4"
rm -r "$W"; ffprobe -v error -show_entries format=duration,size:stream=codec_name,width,height,r_frame_rate -of compact "$4"
ffmpeg -hide_banner -i "$4" -vn -af ebur128=peak=true -f null - 2>&1 | grep -E "^ +(I|Peak):"
