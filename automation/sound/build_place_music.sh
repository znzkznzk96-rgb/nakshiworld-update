#!/bin/bash
# 낚시터 음악 6곡을 같은 크기(-20 LUFS)로 맞춰 게임용 ogg로 만든다. 사용: build_place_music.sh <받은 곡 폴더> <출력 폴더>
# 출처는 game/sfx/places/CREDITS.txt. 별가루만 끝이 조용히 사라져서, 마지막 7초를 처음에 겹쳐 끊기지 않게 한다.
set -e
S=$1; O=$2; mkdir -p "$O"
enc() { # 이름 원본 앞처리
  I=$(ffmpeg -nostdin -hide_banner -i "$2" -af "${3:-anull},ebur128" -f null - 2>&1 | grep " I:" | tail -1 | grep -o '\-[0-9.]*')
  ffmpeg -nostdin -v error -y -i "$2" -af "${3:-anull},volume=$(python3 -c "print(-20-($I))")dB,alimiter=limit=0.9:level=false" -ar 44100 -ac 2 -c:a libvorbis -q:a 1 "$O/$1.ogg"
  echo "$1 원래 $I LUFS $(($(stat -c %s "$O/$1.ogg")/1024))KB"
}
enc reservoir_music "$S/x_jrpg-pack-4-calm/Calm4 - Sand Castles.ogg"
enc valley_music "$S/harmony.flac"
enc tile_music "$S/x_jrpg-pack-4-calm/Calm3 - Peaceful Days.ogg"
enc rift_music "$S/cathedral.ogg"
enc office_music "$S/x_underwater_theme_ii/Underwater Theme II.ogg"
ffmpeg -nostdin -v fatal -y -i "$S/sparkling-cosmic-dust.wav" -c:a pcm_s16le "$O/full.wav" || true
ffmpeg -nostdin -v error -y -t 77 -i "$O/full.wav" -ss 77 -i "$O/full.wav" -filter_complex "[0][1]amix=inputs=2:duration=first:normalize=0" "$O/tmp.wav"
enc space_music "$O/tmp.wav"; rm "$O/tmp.wav" "$O/full.wav"
