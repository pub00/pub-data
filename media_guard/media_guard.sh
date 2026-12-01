#!/bin/bash
# ==============================================================================
# Media Guard (mguard) — Downloaded Media Security Verifier
# ==============================================================================
# Installed to /usr/local/lib/media_guard and symlinked to /usr/local/bin/mguard.
#
# Usage:
#   mguard                     # Interactive prompt in current directory
#   mguard somevideo.mkv       # Verify the given file directly
#   mguard -h | --help         # Show usage help
# ==============================================================================

DIR="$( cd "$( dirname "$(readlink -f "${BASH_SOURCE[0]}")" )" && pwd )"

source "$DIR/lib/ui.sh"
source "$DIR/lib/checks.sh"

case "${1:-}" in
    -h|--help)
        echo "Usage: mguard [video_file.extension]"
        echo ""
        echo "Runs 3 security checks on a downloaded media file:"
        echo "  1) Check Header        (file signature vs extension)"
        echo "  2) Container Structure (ffprobe format, streams, attachments)"
        echo "  3) Malware Scan        (clamscan -r --infected on parent folder)"
        echo ""
        echo "If no filename is given, mguard lists files in the current directory"
        echo "and prompts for the video name and extension."
        exit 0
        ;;
esac

verify_downloaded_media "${1:-}"
