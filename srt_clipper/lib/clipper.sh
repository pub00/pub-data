#!/bin/bash
# ==============================================================================
# SRT Clipper (sclip) — Core Video Clipping Engine
# ==============================================================================

_sclip_clean_path() {
    local val="$1"
    val="${val#"${val%%[![:space:]]*}"}"
    val="${val%"${val##*[![:space:]]}"}"
    if [[ "$val" == \'*\' ]] || [[ "$val" == \"*\" ]]; then
        val="${val:1:${#val}-2}"
    fi
    printf '%s' "$val"
}

_sclip_ensure_deps() {
    local missing=()
    command -v ffmpeg &> /dev/null || missing+=("ffmpeg")
    command -v ffprobe &> /dev/null || missing+=("ffprobe")
    command -v awk &> /dev/null || missing+=("awk")

    if [ ${#missing[@]} -eq 0 ]; then
        return 0
    fi

    warn "Missing required tool(s): ${missing[*]}"
    if command -v pacman &> /dev/null; then
        run_cmd "sudo pacman -S --needed --noconfirm ffmpeg gawk" || return 1
    else
        error_msg "Please install ffmpeg and gawk, then retry."
        return 1
    fi

    if ! command -v ffmpeg &> /dev/null || ! command -v ffprobe &> /dev/null; then
        error_msg "ffmpeg / ffprobe still unavailable after installation attempt."
        return 1
    fi
    return 0
}

_sclip_list_cwd_files() {
    local videos=() srts=() entry ext_lc
    while IFS= read -r entry; do
        ext_lc="${entry##*.}"
        ext_lc="${ext_lc,,}"
        case "$ext_lc" in
            mkv|mp4|m4v|mov|avi|webm|ts|mts|m2ts|flv|wmv|mpg|mpeg|ogv)
                videos+=("$entry")
                ;;
            srt)
                srts+=("$entry")
                ;;
        esac
    done < <(find . -maxdepth 1 -type f -printf '%f\n' 2>/dev/null | sort)

    echo -e "  ${BOLD}Video files in current folder:${NC}"
    if [ ${#videos[@]} -eq 0 ]; then
        echo -e "    ${DIM}(no video files found in current folder)${NC}"
    else
        for entry in "${videos[@]:0:20}"; do
            echo -e "    ${CYAN}•${NC} $entry"
        done
    fi

    echo ""
    echo -e "  ${BOLD}SRT subtitle files in current folder:${NC}"
    if [ ${#srts[@]} -eq 0 ]; then
        echo -e "    ${DIM}(no .srt files found in current folder)${NC}"
    else
        for entry in "${srts[@]:0:20}"; do
            echo -e "    ${GREEN}•${NC} $entry"
        done
    fi
    echo ""
}

_sclip_validate_range() {
    local range_spec="$1"
    local max_idx="$2"
    local r_start r_end

    if [ -z "$range_spec" ] || [[ "${range_spec,,}" == "all" ]]; then
        echo "1 $max_idx"
        return 0
    fi

    if [[ "$range_spec" =~ ^([0-9]+)$ ]]; then
        r_start="${BASH_REMATCH[1]}"
        r_end="$r_start"
    elif [[ "$range_spec" =~ ^([0-9]+)-([0-9]+)$ ]]; then
        r_start="${BASH_REMATCH[1]}"
        r_end="${BASH_REMATCH[2]}"
    else
        return 1
    fi

    if [ "$r_start" -lt 1 ] || [ "$r_end" -lt "$r_start" ] || [ "$r_start" -gt "$max_idx" ]; then
        return 1
    fi
    if [ "$r_end" -gt "$max_idx" ]; then
        r_end="$max_idx"
    fi

    echo "$r_start $r_end"
    return 0
}

run_srt_clipper() {
    local video_arg="${1:-}"
    local srt_arg="${2:-}"
    local output_arg="${3:-}"
    local pad_sec="${4:-0.15}"
    local range_arg="${5:-}"
    local crf="${6:-20}"
    local preset="${7:-veryfast}"
    local audio_track="${8:-0}"
    local dry_run="${9:-0}"
    local auto_yes="${10:-0}"

    local interactive_mode=0
    if [ -z "$video_arg" ] || [ -z "$srt_arg" ]; then
        interactive_mode=1
    fi

    section_header "SRT CLIPPER (sclip) :: DIALOGUE CLIP GENERATOR"

    brief "Reads dialogue timestamps from an .srt subtitle file and cuts exact
       English learning clips from your video into a dedicated output folder."
    echo ""
    echo -e "  ${CYAN}Working directory:${NC} $(pwd)"
    echo ""

    _sclip_ensure_deps || return 1

    if [ "$interactive_mode" -eq 1 ]; then
        _sclip_list_cwd_files
    fi

    # --- 1. Resolve Video File ---
    local video_file="$video_arg"
    if [ -z "$video_file" ]; then
        read -r -e -p "Enter video filename (with extension) or path: " video_file
    fi
    video_file="$(_sclip_clean_path "$video_file")"

    if [ -z "$video_file" ]; then
        warn "No video filename provided."
        return 1
    fi
    if [ ! -e "$video_file" ] || [ ! -f "$video_file" ] || [ ! -s "$video_file" ]; then
        error_msg "Video file not found or empty: $video_file"
        return 1
    fi

    local video_base video_dir video_stem
    video_base="$(basename -- "$video_file")"
    video_dir="$(dirname -- "$video_file")"
    if [[ "$video_base" == *.* ]] && [ -n "${video_base%.*}" ]; then
        video_stem="${video_base%.*}"
    else
        video_stem="$video_base"
    fi

    # --- 2. Resolve SRT File ---
    local srt_file="$srt_arg"
    local default_srt="${video_dir}/${video_stem}.srt"
    if [ -z "$srt_file" ]; then
        if [ -f "$default_srt" ]; then
            read -r -e -p "Enter SRT filename [${default_srt}]: " srt_file
            srt_file="$(_sclip_clean_path "$srt_file")"
            if [ -z "$srt_file" ]; then
                srt_file="$default_srt"
            fi
        else
            read -r -e -p "Enter SRT filename (with extension) or path: " srt_file
            srt_file="$(_sclip_clean_path "$srt_file")"
        fi
    else
        srt_file="$(_sclip_clean_path "$srt_file")"
    fi

    if [ -z "$srt_file" ]; then
        warn "No SRT filename provided."
        return 1
    fi
    if [ ! -e "$srt_file" ] || [ ! -f "$srt_file" ] || [ ! -s "$srt_file" ]; then
        error_msg "SRT file not found or empty: $srt_file"
        return 1
    fi

    # --- 3. Resolve Output Directory ---
    local output_dir="$output_arg"
    if [ -z "$output_dir" ]; then
        if [ "$video_dir" = "." ]; then
            output_dir="${video_stem}_clips"
        else
            output_dir="${video_dir}/${video_stem}_clips"
        fi
    fi

    # --- 4. Probe Video & Audio Streams ---
    msg "Inspecting video streams (ffprobe)"
    local v_count a_count
    v_count="$(ffprobe -v error -select_streams v -show_entries stream=index -of csv=p=0 -- "$video_file" 2>/dev/null | wc -l)"
    a_count="$(ffprobe -v error -select_streams a -show_entries stream=index -of csv=p=0 -- "$video_file" 2>/dev/null | wc -l)"

    if [ "${v_count:-0}" -lt 1 ]; then
        error_msg "No video stream found inside '$video_file'."
        return 1
    fi

    if [ "${a_count:-0}" -gt 1 ]; then
        echo -e "  ${CYAN}Detected $a_count audio tracks:${NC}"
        ffprobe -v error -select_streams a -show_entries stream=index,codec_name:stream_tags=language,title -of csv=p=0 -- "$video_file" 2>/dev/null | \
            awk -F',' '{printf "    Track %d: stream #%s (%s %s %s)\n", NR-1, $1, $2, $3, $4}'
    fi

    if [ "${a_count:-0}" -ge 1 ] && [ "$audio_track" -ge "$a_count" ]; then
        error_msg "Requested audio track $audio_track does not exist (available: 0..$((a_count - 1)))."
        return 1
    fi

    # --- 5. Parse SRT Manifest ---
    msg "Parsing SRT subtitle timings (padding: ±${pad_sec}s)"
    local manifest_file
    manifest_file="$(mktemp /tmp/sclip-manifest.XXXXXX)"
    trap 'rm -f -- "$manifest_file"' RETURN

    local parse_stats valid_count skipped_count
    parse_stats="$(srt_parse_manifest "$srt_file" "$pad_sec" "$manifest_file")"
    read -r valid_count skipped_count <<< "$parse_stats"

    if [ "${valid_count:-0}" -eq 0 ]; then
        error_msg "No valid dialogue cues found in '$srt_file'."
        return 1
    fi

    local range_bounds start_idx end_idx
    if ! range_bounds="$(_sclip_validate_range "$range_arg" "$valid_count")"; then
        error_msg "Invalid clip range '$range_arg' (valid cues: 1-$valid_count)."
        return 1
    fi
    read -r start_idx end_idx <<< "$range_bounds"
    local selected_count=$(( end_idx - start_idx + 1 ))

    local pad_width=${#valid_count}
    if [ "$pad_width" -lt 3 ]; then
        pad_width=3
    fi

    echo ""
    echo -e "  ${CYAN}Video File    :${NC} $video_file"
    echo -e "  ${CYAN}SRT File      :${NC} $srt_file"
    echo -e "  ${CYAN}Output Folder :${NC} $output_dir"
    echo -e "  ${CYAN}Cues Detected :${NC} $valid_count valid${skipped_count:+ ($skipped_count skipped)}"
    echo -e "  ${CYAN}Clips to Cut  :${NC} $selected_count (cues #$start_idx to #$end_idx)"
    echo -e "  ${CYAN}Timing Pad    :${NC} ±${pad_sec}s"
    if [ "${a_count:-0}" -ge 1 ]; then
        echo -e "  ${CYAN}Stream Mapping:${NC} -map 0:v:0 -map 0:a:${audio_track} (libx264 crf=${crf} ${preset}, aac 160k)"
    else
        echo -e "  ${CYAN}Stream Mapping:${NC} -map 0:v:0 (no audio stream, libx264 crf=${crf} ${preset})"
    fi
    echo ""

    echo -e "  ${BOLD}Preview:${NC}"
    awk -F'\t' -v s="$start_idx" -v e="$end_idx" -v w="$pad_width" '
        $1 >= s && $1 <= e {
            cnt++
            lines[cnt] = sprintf("    clip-%0*d.mp4  [ss=%ss, t=%ss]  %s", w, $1, $3, $4, $6)
        }
        END {
            limit = (cnt < 3 ? cnt : 3)
            for (i = 1; i <= limit; i++) print lines[i]
            if (cnt > 4) print "    ..."
            if (cnt > 3) print lines[cnt]
        }
    ' "$manifest_file"
    echo ""

    if [ "$dry_run" -eq 1 ]; then
        success "Dry run complete. No video clips were created."
        return 0
    fi

    if [ "$interactive_mode" -eq 1 ] && [ "$auto_yes" -ne 1 ]; then
        local confirm
        read -r -p "Proceed with creating $selected_count clip(s) in '$output_dir'? [Y/n]: " confirm
        if [[ "${confirm,,}" == "n" ]]; then
            warn "Cancelled by user."
            return 0
        fi
    fi

    # --- 6. Create Output Directory & Cut Clips ---
    mkdir -p -- "$output_dir" || {
        error_msg "Failed to create output directory: $output_dir"
        return 1
    }

    local transcript_file="${output_dir}/transcript.txt"
    {
        echo "# SRT Clipper Transcript"
        echo "# Video: $video_base"
        echo "# SRT:   $(basename -- "$srt_file")"
        echo "# Clips: $selected_count (#$start_idx..#$end_idx) | Pad: +/-${pad_sec}s"
        echo ""
    } > "$transcript_file"

    msg "Generating $selected_count clip(s) into '$output_dir'..."
    echo ""

    local done_count=0 ok_count=0 fail_count=0 interrupted=0
    local idx cue_id ss dur srt_range dialogue clip_name clip_path
    local -a ffmpeg_args

    trap 'interrupted=1' INT

    while IFS=$'\t' read -r idx cue_id ss dur srt_range dialogue; do
        if [ "$interrupted" -eq 1 ]; then
            break
        fi
        if [ "$idx" -lt "$start_idx" ] || [ "$idx" -gt "$end_idx" ]; then
            continue
        fi

        done_count=$((done_count + 1))
        printf -v clip_name "clip-%0*d.mp4" "$pad_width" "$idx"
        clip_path="${output_dir}/${clip_name}"

        printf "  ${CYAN}[%3d/%d]${NC} %-14s ${DIM}(ss=%s, t=%s)${NC}  %s\n" \
            "$done_count" "$selected_count" "$clip_name" "$ss" "$dur" "${dialogue:0:60}"

        ffmpeg_args=(
            -nostdin -hide_banner -loglevel error -y
            -ss "$ss" -i "$video_file" -t "$dur"
            -map 0:v:0
        )
        if [ "${a_count:-0}" -ge 1 ]; then
            ffmpeg_args+=(-map "0:a:${audio_track}")
        fi
        ffmpeg_args+=(
            -c:v libx264 -preset "$preset" -crf "$crf"
        )
        if [ "${a_count:-0}" -ge 1 ]; then
            ffmpeg_args+=(-c:a aac -b:a 160k)
        fi
        ffmpeg_args+=(-movflags +faststart "$clip_path")

        if ffmpeg "${ffmpeg_args[@]}"; then
            ok_count=$((ok_count + 1))
            printf "%s | #%s | %s | %s\n" "$clip_name" "$cue_id" "$srt_range" "$dialogue" >> "$transcript_file"
        else
            fail_count=$((fail_count + 1))
            warn "Failed to encode $clip_name (cue #$cue_id)"
        fi
    done < "$manifest_file"

    trap - INT

    echo ""
    echo -e "${BLUE}${BOLD}============================================================${NC}"
    echo -e "   ${BOLD}SRT CLIPPER SUMMARY${NC}"
    echo -e "${BLUE}${BOLD}============================================================${NC}"
    echo -e "  ${CYAN}Output Folder:${NC} $output_dir"
    echo -e "  ${CYAN}Transcript   :${NC} $transcript_file"
    echo -e "  ${CYAN}Clips Created:${NC} $ok_count / $selected_count"
    if [ "$fail_count" -gt 0 ]; then
        echo -e "  ${RED}Failed       :${NC} $fail_count"
    fi
    echo ""

    if [ "$interrupted" -eq 1 ]; then
        warn "Interrupted by user after $ok_count clip(s)."
        return 130
    elif [ "$fail_count" -gt 0 ]; then
        warn "Finished with $fail_count error(s)."
        return 1
    else
        success "All $ok_count clip(s) saved to '$output_dir'!"
        return 0
    fi
}
