#!/bin/bash
# ==============================================================================
# SRT Clipper (sclip) — Dialogue Video Clip Generator from SRT Subtitles
# ==============================================================================
# Installed to /usr/local/lib/srt_clipper and symlinked to /usr/local/bin/sclip.
#
# Usage:
#   sclip                                 # Interactive prompt in current dir
#   sclip episode.mkv episode.srt         # Clip all dialogue cues directly
#   sclip episode.mkv episode.srt -r 1-20 # Clip only cues 1..20
#   sclip -h | --help                     # Show usage help
# ==============================================================================

DIR="$( cd "$( dirname "$(readlink -f "${BASH_SOURCE[0]}")" )" && pwd )"

source "$DIR/lib/ui.sh"
source "$DIR/lib/srt.sh"
source "$DIR/lib/clipper.sh"

_sclip_usage() {
    cat << 'EOF'
Usage: sclip [video_file.ext] [subtitles.srt] [OPTIONS]

Reads timestamps and dialogue from an .srt subtitle file and exports one MP4
clip per dialogue cue into a dedicated <video_stem>_clips/ folder (plus a
transcript.txt index for study).

Options:
  -o, --output <dir>       Custom output directory (default: <video_stem>_clips)
  -p, --pad <seconds>      Padding before/after each cue (default: 0.15)
  -r, --range <N|N-M>      Cut only cue N or cues N through M (e.g. 1-25)
  -a, --audio-track <idx>  Audio stream index to map (default: 0 -> 0:a:0)
      --crf <num>          libx264 CRF quality (default: 20)
      --preset <name>      libx264 speed preset (default: veryfast)
      --dry-run            Parse SRT and preview clip timings without encoding
  -y, --yes                Skip confirmation prompt in interactive mode
  -h, --help               Show this help message

Examples:
  sclip
  sclip episode.mkv episode.srt
  sclip episode.mkv episode.srt -p 0.15 -r 1-30 -o ./lesson1_clips
EOF
}

VIDEO_ARG=""
SRT_ARG=""
OUTPUT_ARG=""
PAD_SEC="0.15"
RANGE_ARG=""
CRF="20"
PRESET="veryfast"
AUDIO_TRACK="0"
DRY_RUN="0"
AUTO_YES="0"

while [ $# -gt 0 ]; do
    case "$1" in
        -h|--help)
            _sclip_usage
            exit 0
            ;;
        -o|--output)
            [ $# -lt 2 ] && { error_msg "Missing argument for $1"; exit 1; }
            OUTPUT_ARG="$2"
            shift 2
            ;;
        -p|--pad)
            [ $# -lt 2 ] && { error_msg "Missing argument for $1"; exit 1; }
            if ! [[ "$2" =~ ^[0-9]+(\.[0-9]+)?$ ]]; then
                error_msg "Invalid padding value '$2' (expected non-negative number, e.g. 0.15)"
                exit 1
            fi
            PAD_SEC="$2"
            shift 2
            ;;
        -r|--range)
            [ $# -lt 2 ] && { error_msg "Missing argument for $1"; exit 1; }
            RANGE_ARG="$2"
            shift 2
            ;;
        -a|--audio-track)
            [ $# -lt 2 ] && { error_msg "Missing argument for $1"; exit 1; }
            if ! [[ "$2" =~ ^[0-9]+$ ]]; then
                error_msg "Invalid audio track index '$2'"
                exit 1
            fi
            AUDIO_TRACK="$2"
            shift 2
            ;;
        --crf)
            [ $# -lt 2 ] && { error_msg "Missing argument for $1"; exit 1; }
            if ! [[ "$2" =~ ^[0-9]+$ ]]; then
                error_msg "Invalid CRF value '$2'"
                exit 1
            fi
            CRF="$2"
            shift 2
            ;;
        --preset)
            [ $# -lt 2 ] && { error_msg "Missing argument for $1"; exit 1; }
            PRESET="$2"
            shift 2
            ;;
        --dry-run)
            DRY_RUN="1"
            shift
            ;;
        -y|--yes)
            AUTO_YES="1"
            shift
            ;;
        --)
            shift
            while [ $# -gt 0 ]; do
                if [ -z "$VIDEO_ARG" ]; then
                    VIDEO_ARG="$1"
                elif [ -z "$SRT_ARG" ]; then
                    SRT_ARG="$1"
                else
                    error_msg "Unexpected argument: $1"
                    exit 1
                fi
                shift
            done
            ;;
        -*)
            error_msg "Unknown option: $1 (use --help for usage)"
            exit 1
            ;;
        *)
            if [ -z "$VIDEO_ARG" ]; then
                VIDEO_ARG="$1"
            elif [ -z "$SRT_ARG" ]; then
                SRT_ARG="$1"
            else
                error_msg "Unexpected argument: $1"
                exit 1
            fi
            shift
            ;;
    esac
done

run_srt_clipper \
    "$VIDEO_ARG" \
    "$SRT_ARG" \
    "$OUTPUT_ARG" \
    "$PAD_SEC" \
    "$RANGE_ARG" \
    "$CRF" \
    "$PRESET" \
    "$AUDIO_TRACK" \
    "$DRY_RUN" \
    "$AUTO_YES"
