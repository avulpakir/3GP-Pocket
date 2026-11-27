#!/usr/bin/env bash
# Convert a video to conservative settings for the Lava A1.

set -Eeuo pipefail

usage() {
  cat <<'EOF'
Usage:
  convert_lava_a1.sh [options] INPUT [OUTPUT]

Defaults: 3GP, 176x144, MPEG-4, 20 fps, AAC mono at 48 kbps.
If OUTPUT is omitted, a new *_lava-a1 file is created next to INPUT.

Options:
  -c, --container  3gp | mp4 | avi       (default: 3gp)
  -s, --size       128x160 | 176x144     (default: 176x144)
  -v, --video      mpeg4 | h263          (default: mpeg4)
  -r, --fps        integer from 15 to 24 (default: 20)
  -a, --audio      aac | amr              (default: aac)
      --audio-bitrate  32k | 40k | 48k | 64k (AAC only; default: 48k)
      --video-bitrate  e.g. 128k or 256k  (default: 256k)
  -h, --help       Show this help

H.263 is limited here to 176x144 in a 3GP file. AMR uses its standard
12.2 kbps mode in 3GP; --audio-bitrate applies to AAC only.
EOF
}

fail() {
  printf 'Error: %s\n' "$*" >&2
  exit 2
}

need_value() {
  (($# >= 2)) || fail "Option $1 requires a value."
}

container=3gp
size=176x144
video=mpeg4
fps=20
audio=aac
audio_bitrate=48k
video_bitrate=256k
positionals=()

while (($#)); do
  case "$1" in
    -c|--container)
      need_value "$@"; container=$2; shift 2 ;;
    -s|--size)
      need_value "$@"; size=$2; shift 2 ;;
    -v|--video)
      need_value "$@"; video=$2; shift 2 ;;
    -r|--fps)
      need_value "$@"; fps=$2; shift 2 ;;
    -a|--audio)
      need_value "$@"; audio=$2; shift 2 ;;
    --audio-bitrate)
      need_value "$@"; audio_bitrate=$2; shift 2 ;;
    --video-bitrate)
      need_value "$@"; video_bitrate=$2; shift 2 ;;
    -h|--help)
      usage; exit 0 ;;
    --)
      shift
      while (($#)); do positionals+=("$1"); shift; done
      ;;
    -* )
      fail "Unknown option: $1 (use --help for usage)." ;;
    *)
      positionals+=("$1"); shift ;;
  esac
done

((${#positionals[@]} >= 1 && ${#positionals[@]} <= 2)) || {
  usage >&2
  exit 2
}

input=${positionals[0]}
output=${positionals[1]:-}

case "$container" in
  3gp|mp4|avi) ;;
  *) fail "Container must be 3gp, mp4, or avi." ;;
esac

case "$size" in
  128x160) width=128; height=160 ;;
  176x144) width=176; height=144 ;;
  *) fail "Size must be 128x160 or 176x144." ;;
esac

case "$video" in
  mpeg4) video_codec=mpeg4 ;;
  h263) video_codec=h263 ;;
  *) fail "Video codec must be mpeg4 or h263." ;;
esac

case "$audio" in
  aac) audio_codec=aac ;;
  amr) audio_codec=libopencore_amrnb ;;
  *) fail "Audio codec must be aac or amr." ;;
esac

[[ $fps =~ ^[0-9]+$ ]] || fail "Frame rate must be a whole number from 15 to 24."
((fps >= 15 && fps <= 24)) || fail "Frame rate must be from 15 to 24 fps."

case "$audio_bitrate" in
  32k|40k|48k|64k) ;;
  *) fail "AAC audio bitrate must be 32k, 40k, 48k, or 64k." ;;
esac

[[ $video_bitrate =~ ^[0-9]+([.][0-9]+)?[kKmM]?$ ]] ||
  fail "Video bitrate should look like 128k or 1M."

if [[ $video == h263 ]]; then
  [[ $container == 3gp && $size == 176x144 ]] ||
    fail "For H.263, use --container 3gp --size 176x144."
fi

if [[ $audio == amr && $container != 3gp ]]; then
  fail "AMR audio is supported here only with the 3gp container."
fi

command -v ffmpeg >/dev/null 2>&1 || fail "ffmpeg is required. Install it with your Linux package manager."
[[ -f $input && -r $input ]] || fail "Input file does not exist or cannot be read: $input"

if [[ -z $output ]]; then
  input_dir=$(dirname -- "$input")
  input_name=$(basename -- "$input")
  if [[ $input_name == *.* && $input_name != .* ]]; then
    input_stem=${input_name%.*}
  else
    input_stem=$input_name
  fi
  output="$input_dir/${input_stem}_lava-a1.$container"
fi

output_dir=$(dirname -- "$output")
[[ -d $output_dir ]] || fail "Output directory does not exist: $output_dir"
output_ext=${output##*.}
output_ext=${output_ext,,}
[[ $output_ext == "$container" ]] ||
  fail "Output filename must end in .$container to match --container $container."
[[ $output != "$input" ]] || fail "Input and output paths must be different."
[[ ! -e $output ]] || fail "Output already exists: $output"

filter="fps=${fps},scale=${width}:${height}:force_original_aspect_ratio=decrease,pad=${width}:${height}:(ow-iw)/2:(oh-ih)/2,setsar=1"
ffmpeg_args=(
  -hide_banner -nostdin -y
  -i "$input"
  -map 0:v:0 -map '0:a:0?'
  -vf "$filter"
  -c:v "$video_codec" -b:v "$video_bitrate" -r "$fps"
  -g "$((fps * 2))" -pix_fmt yuv420p
  -map_metadata -1
)

if [[ $video == mpeg4 ]]; then
  ffmpeg_args+=(-profile:v 0 -vtag mp4v)
fi

if [[ $audio == aac ]]; then
  ffmpeg_args+=(-c:a "$audio_codec" -b:a "$audio_bitrate" -ac 1 -ar 22050)
else
  ffmpeg_args+=(-c:a "$audio_codec" -b:a 12.2k -ac 1 -ar 8000)
fi

temp_file=$(mktemp "$output_dir/.${output##*/}.tmp.XXXXXX") ||
  fail "Could not create a temporary file in: $output_dir"
cleanup() {
  [[ -z ${temp_file:-} ]] || rm -f -- "$temp_file"
}
trap cleanup EXIT

printf 'Converting to %s (%s, %s, %s fps, %s audio)...\n' \
  "$output" "$size" "$video" "$fps" "$audio"
ffmpeg "${ffmpeg_args[@]}" -f "$container" "$temp_file" ||
  fail "ffmpeg could not convert this file. Check that your ffmpeg build includes the selected codecs."

[[ ! -e $output ]] || fail "Output appeared while converting; keeping it unchanged: $output"
mv -- "$temp_file" "$output"
temp_file=
printf 'Saved: %s\n' "$output"
