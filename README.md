# Lava A1 Video Converter

`convert_lava_a1.sh` uses FFmpeg to make videos at conservative settings for
the Lava A1. It can convert one video or recursively convert supported video
files in a folder.

## Requirements

- Linux with Bash 4 or newer
- FFmpeg with the MPEG-4 Part 2 video encoder, AAC audio encoder, and 3GP,
  MP4, and AVI muxers
- The optional H.263 encoder for `--video h263`
- The optional `libopencore_amrnb` encoder for `--audio amr`
- Standard Linux utilities: `find` and common file utilities (`mkdir`,
  `mktemp`, `mv`, `rm`, `dirname`, and `basename`)

See [`requirements.txt`](requirements.txt) for the system dependency list.
This is a Bash script; it does not require Python packages.

On Debian or Ubuntu, install FFmpeg with:

```bash
sudo apt update
sudo apt install ffmpeg
```

Optional encoders depend on how FFmpeg was built. If an optional codec is not
available, FFmpeg will report that when you select it.

## Install the script

Make the script executable:

```bash
chmod +x convert_lava_a1.sh
```

You can run it from the folder where it is saved, or provide its full path.

## Convert one video

```bash
./convert_lava_a1.sh "$HOME/Desktop/1.mp4"
```

By default, this creates `1_lava-a1.3gp` beside the input video.

## Convert a folder

```bash
./convert_lava_a1.sh "$HOME/Desktop/My Videos"
```

The script searches the folder and its subfolders for supported video files.
Converted files go into a separate sibling folder named `My Videos_lava-a1`;
subfolder structure is preserved. Existing converted files are skipped.

To choose the destination folder yourself, provide it as the second argument:

```bash
./convert_lava_a1.sh "$HOME/Desktop/My Videos" "$HOME/Desktop/Ready Videos"
```

The destination must be outside the source folder.

## Settings

Defaults are 3GP, 176×144, MPEG-4, 20 fps, and mono AAC at 48 kbps. For example,
to use 128×160 and 15 fps:

```bash
./convert_lava_a1.sh --size 128x160 --fps 15 "$HOME/Desktop/1.mp4"
```

To use H.263, select 3GP at 176×144. AMR audio is available in 3GP and uses its
standard 12.2 kbps mode; `--audio-bitrate` applies to AAC only. Run
`./convert_lava_a1.sh --help` to see all options.

## Supported folder input extensions

The folder mode looks for files ending in `.3gp`, `.3g2`, `.avi`, `.flv`,
`.m2ts`, `.m2v`, `.m4v`, `.mkv`, `.mov`, `.mp4`, `.mpeg`, `.mpg`, `.ogv`, `.ts`,
`.webm`, or `.wmv` (case-insensitive). FFmpeg must still be able to decode the
input file.
