#!/bin/bash
# bash monte.sh <film> <dossier des images> <sortie.mp4> : son à -14 LUFS + images → vidéo prête à publier (depuis marketing/pub3d)
# AAC : tns, pns et is coupés, sinon l'encodeur de ffmpeg fabrique des pics isolés au-dessus de 0 dB
set -euo pipefail
W=$(mktemp -d); python3 sons/mix.py "$1" "$W/a.wav"
M=$(ffmpeg -hide_banner -i "$W/a.wav" -af loudnorm=I=-14:TP=-1.5:LRA=11:print_format=json -f null - 2>&1 | sed -n '/^{/,/^}/p')
v() { python3 -c "import json,sys;print(json.loads(sys.argv[1])['$1'])" "$M"; }
ffmpeg -v error -y -framerate 30 -i "$2/%05d.jpg" -i "$W/a.wav" -af "loudnorm=I=-14:TP=-1.5:LRA=11:measured_I=$(v input_i):measured_TP=$(v input_tp):measured_LRA=$(v input_lra):measured_thresh=$(v input_thresh):offset=$(v target_offset):linear=true,alimiter=limit=0.72:level=false:attack=1:release=60" -ar 48000 \
  -vf "scale=out_color_matrix=bt709:out_range=tv" -c:v libx264 -preset medium -crf 21 -maxrate 16M -bufsize 32M -pix_fmt yuv420p -colorspace bt709 -color_primaries bt709 -color_trc bt709 -c:a aac -b:a 256k -aac_tns 0 -aac_pns 0 -aac_is 0 -movflags +faststart -shortest "$3"
rm -r "$W"; ffprobe -v error -show_entries format=duration,size:stream=codec_name,width,height,r_frame_rate -of compact "$3"
ffmpeg -hide_banner -i "$3" -af ebur128=peak=true -f null - 2>&1 | grep -E "^ +(I|Peak):"
