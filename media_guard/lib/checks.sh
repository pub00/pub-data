#!/bin/bash
# ==============================================================================
# Media Guard (mguard) — 3-Stage Media Security Verification
#   1) Check Header (file magic signature vs extension)
#   2) Actual Container Structure (ffprobe format, streams, attachments)
#   3) Malware Signature Scan (ClamAV recursive folder scan)
# ==============================================================================

_media_ext_matches_magic() {
    local ext="$1"
    local desc="$2"
    local mime="$3"
    local desc_lc="${desc,,}"
    local mime_lc="${mime,,}"

    # Reject clearly dangerous or non-media payloads regardless of extension
    if [[ "$mime_lc" =~ ^application/(x-executable|x-pie-executable|x-dosexec|x-sharedlib|x-mach-binary|x-shellscript|javascript|pdf|zip|x-rar|x-7z-compressed|x-tar|gzip|x-bzip2|x-xz) ]] || \
       [[ "$mime_lc" == text/* ]] || \
       [[ "$desc_lc" =~ (elf\ |pe32|ms-dos|mach-o|shell\ script|executable|html\ document|pdf\ document) ]]; then
        echo "DANGER"
        return 1
    fi

    case "$ext" in
        mkv)
            [[ "$desc_lc" =~ matroska ]] || [[ "$mime_lc" == "video/x-matroska" ]]
            ;;
        webm)
            [[ "$desc_lc" =~ (webm|matroska) ]] || [[ "$mime_lc" == "video/webm" ]]
            ;;
        mp4|m4v)
            [[ "$desc_lc" =~ (iso\ media.*mp4|mp4|mpeg-4) ]] || [[ "$mime_lc" =~ ^video/(mp4|x-m4v)$ ]]
            ;;
        m4a)
            [[ "$desc_lc" =~ (iso\ media.*(mp4|apple|m4a)|mpeg-4) ]] || [[ "$mime_lc" =~ ^(audio|video)/(mp4|x-m4a)$ ]]
            ;;
        mov)
            [[ "$desc_lc" =~ (quicktime|iso\ media.*apple) ]] || [[ "$mime_lc" == "video/quicktime" ]]
            ;;
        3gp|3g2)
            [[ "$desc_lc" =~ (3gpp|iso\ media) ]] || [[ "$mime_lc" =~ ^video/3gpp ]]
            ;;
        avi)
            [[ "$desc_lc" =~ (riff.*avi|(^|[^a-z])avi([^a-z]|$)) ]] || [[ "$mime_lc" =~ ^video/(x-msvideo|avi)$ ]]
            ;;
        flv)
            [[ "$desc_lc" =~ flash\ video ]] || [[ "$mime_lc" == "video/x-flv" ]]
            ;;
        wmv|asf)
            [[ "$desc_lc" =~ microsoft\ asf ]] || [[ "$mime_lc" =~ ^video/x-ms-(asf|wmv)$ ]]
            ;;
        ts|mts|m2ts)
            [[ "$desc_lc" =~ transport\ stream ]] || [[ "$mime_lc" == "video/mp2t" ]]
            ;;
        mpg|mpeg|vob)
            [[ "$desc_lc" =~ mpeg\ (sequence|system|video) ]] || [[ "$mime_lc" == "video/mpeg" ]]
            ;;
        ogv)
            [[ "$desc_lc" =~ ogg ]] || [[ "$mime_lc" =~ ^(video|application)/ogg$ ]]
            ;;
        ogg|oga|opus)
            [[ "$desc_lc" =~ (ogg|opus) ]] || [[ "$mime_lc" =~ ^(audio|video|application)/ogg$ ]]
            ;;
        mp3)
            [[ "$desc_lc" =~ (layer\ iii|id3|mp3) ]] || [[ "$mime_lc" == "audio/mpeg" ]]
            ;;
        flac)
            [[ "$desc_lc" =~ flac ]] || [[ "$mime_lc" =~ ^audio/(x-)?flac$ ]]
            ;;
        wav)
            [[ "$desc_lc" =~ (riff.*wave|wave\ audio) ]] || [[ "$mime_lc" =~ ^audio/(x-)?wav$ ]]
            ;;
        aac)
            [[ "$desc_lc" =~ aac ]] || [[ "$mime_lc" =~ ^audio/(x-hx-)?aac ]]
            ;;
        wma)
            [[ "$desc_lc" =~ microsoft\ asf ]] || [[ "$mime_lc" =~ ^audio/x-ms-wma$ ]]
            ;;
        *)
            if [[ "$mime_lc" =~ ^(video|audio)/ ]]; then
                echo "GENERIC"
                return 0
            fi
            return 1
            ;;
    esac
}

_media_ext_matches_format() {
    local ext="$1"
    local fmt="${2,,}"

    case "$ext" in
        mkv)               [[ "$fmt" =~ matroska ]] ;;
        webm)              [[ "$fmt" =~ (webm|matroska) ]] ;;
        mp4|m4v|m4a|mov|3gp|3g2)
                           [[ "$fmt" =~ (mp4|mov|m4a|3gp) ]] ;;
        avi)               [[ "$fmt" =~ avi ]] ;;
        flv)               [[ "$fmt" =~ flv ]] ;;
        wmv|asf|wma)       [[ "$fmt" =~ asf ]] ;;
        ts|mts|m2ts)       [[ "$fmt" =~ mpegts ]] ;;
        mpg|mpeg|vob)      [[ "$fmt" =~ mpeg ]] ;;
        ogv|ogg|oga|opus)  [[ "$fmt" =~ ogg ]] ;;
        mp3)               [[ "$fmt" =~ mp3 ]] ;;
        flac)              [[ "$fmt" =~ flac ]] ;;
        wav)               [[ "$fmt" =~ wav ]] ;;
        aac)               [[ "$fmt" =~ aac ]] ;;
        *)                 ! [[ "$fmt" =~ ^(image2|tty|bin|data)$ ]] ;;
    esac
}

_media_check_header() {
    local target_file="$1"
    local ext="$2"

    msg "Check 1/3: Check Header (Magic Signature vs .$ext)"
    brief "Uses 'file' to inspect raw magic bytes and verify they match .$ext (catches disguised executables, scripts, or renamed containers)."
    echo ""

    if ! command -v file &> /dev/null; then
        warn "'file' utility not found. Installing..."
        run_cmd "sudo pacman -S --needed --noconfirm file" || return 1
    fi

    local file_desc file_mime match_note rc
    file_desc="$(file -b -- "$target_file")"
    file_mime="$(file -b --mime-type -- "$target_file")"

    echo -e "  ${CYAN}Command  :${NC} file \"$target_file\""
    echo -e "  ${CYAN}Signature:${NC} $file_desc"
    echo -e "  ${CYAN}MIME Type:${NC} $file_mime"
    echo ""

    match_note="$(_media_ext_matches_magic "$ext" "$file_desc" "$file_mime")"
    rc=$?

    if [ "$match_note" = "DANGER" ]; then
        echo -e "  ${RED}${BOLD}[DANGER] Spoofed file detected!${NC}"
        echo -e "  ${RED}Extension claims '.$ext', but header is: $file_desc ($file_mime)${NC}"
        return 1
    elif [ $rc -ne 0 ]; then
        echo -e "  ${RED}${BOLD}[FAIL] Header mismatch!${NC}"
        echo -e "  ${RED}File extension '.$ext' does not match detected type: $file_desc ($file_mime)${NC}"
        return 1
    elif [ "$match_note" = "GENERIC" ]; then
        warn "Extension '.$ext' is not in the built-in table, but MIME type is media ($file_mime)."
        success "Header check passed (generic media MIME)."
        return 0
    else
        success "Header matches '.$ext' ($file_desc)."
        return 0
    fi
}

_media_check_container() {
    local target_file="$1"
    local ext="$2"

    msg "Check 2/3: Actual Container Structure (ffprobe)"
    brief "Parses the real container structure (EBML/atoms, tracks, codecs, duration, and embedded attachments) instead of trusting header bytes alone."
    echo ""

    if ! command -v ffprobe &> /dev/null; then
        warn "'ffprobe' (from ffmpeg) not found. Installing..."
        run_cmd "sudo pacman -S --needed --noconfirm ffmpeg" || return 1
    fi

    echo -e "  ${CYAN}Command:${NC} ffprobe -v error -show_format -show_streams \"$target_file\""
    echo ""

    local probe_out probe_rc
    probe_out="$(ffprobe -v error -show_format -show_streams -- "$target_file" 2>&1)"
    probe_rc=$?

    if [ $probe_rc -ne 0 ] || ! echo "$probe_out" | grep -q '^\[FORMAT\]'; then
        echo -e "  ${RED}${BOLD}[FAIL] Container parsing failed!${NC}"
        if [ -n "$probe_out" ]; then
            echo -e "  ${RED}ffprobe output:${NC}"
            echo "$probe_out" | sed 's/^/    /'
        fi
        return 1
    fi

    local parse_report
    parse_report="$(echo "$probe_out" | awk '
        BEGIN {
            section = ""
            fmt_name = ""; fmt_long = ""; nb_streams = 0; duration = "N/A"; bit_rate = "N/A"
            v_cnt = 0; a_cnt = 0; s_cnt = 0; d_cnt = 0; att_cnt = 0; warn_cnt = 0
        }
        function reset_stream() {
            s_idx = ""; s_type = ""; s_codec = ""; s_w = ""; s_h = ""; s_fps = ""
            s_ch = ""; s_sr = ""; s_fname = ""; s_mime = ""
        }
        function flush_stream() {
            if (s_type == "video") {
                v_cnt++
                printf "STREAM|video|#%s codec=%s %sx%s fps=%s\n", s_idx, s_codec, s_w, s_h, s_fps
            } else if (s_type == "audio") {
                a_cnt++
                printf "STREAM|audio|#%s codec=%s ch=%s rate=%sHz\n", s_idx, s_codec, s_ch, s_sr
            } else if (s_type == "subtitle") {
                s_cnt++
                printf "STREAM|subtitle|#%s codec=%s\n", s_idx, s_codec
            } else if (s_type == "attachment") {
                att_cnt++
                printf "STREAM|attachment|#%s codec=%s file=%s mime=%s\n", s_idx, s_codec, s_fname, s_mime
                if (tolower(s_fname) !~ /\.(ttf|otf|woff|woff2|ttc|jpg|jpeg|png|webp)$/ && tolower(s_mime) !~ /^(font\/|application\/(x-font|font-)|image\/(jpeg|png|webp))/) {
                    warn_cnt++
                    printf "WARN|Suspicious attachment stream #%s (file=%s, mime=%s, codec=%s)\n", s_idx, s_fname, s_mime, s_codec
                }
            } else {
                d_cnt++
                warn_cnt++
                printf "WARN|Unexpected %s stream #%s (codec=%s)\n", (s_type == "" ? "unknown" : s_type), s_idx, s_codec
            }
        }
        /^\[FORMAT\]$/    { section = "FORMAT"; next }
        /^\[\/FORMAT\]$/  { section = ""; next }
        /^\[STREAM\]$/    { section = "STREAM"; reset_stream(); next }
        /^\[\/STREAM\]$/  { if (section == "STREAM") flush_stream(); section = ""; next }
        {
            eq = index($0, "=")
            if (eq == 0) next
            k = substr($0, 1, eq - 1)
            v = substr($0, eq + 1)

            if (k ~ /^TAG:/ && tolower(v) ~ /(https?:\/\/|<script|powershell|cmd\.exe|\/bin\/sh|bash -c)/) {
                warn_cnt++
                printf "WARN|Suspicious metadata %s=%s\n", k, v
            }

            if (section == "FORMAT") {
                if (k == "format_name") fmt_name = v
                else if (k == "format_long_name") fmt_long = v
                else if (k == "nb_streams") nb_streams = v + 0
                else if (k == "duration") duration = v
                else if (k == "bit_rate") bit_rate = v
            } else if (section == "STREAM") {
                if (k == "index") s_idx = v
                else if (k == "codec_type") s_type = v
                else if (k == "codec_name") s_codec = v
                else if (k == "width") s_w = v
                else if (k == "height") s_h = v
                else if (k == "r_frame_rate") s_fps = v
                else if (k == "channels") s_ch = v
                else if (k == "sample_rate") s_sr = v
                else if (tolower(k) == "tag:filename") s_fname = v
                else if (tolower(k) == "tag:mimetype") s_mime = v
            }
        }
        END {
            printf "FORMAT|%s|%s|%d|%s|%s|%d|%d|%d\n", fmt_name, fmt_long, nb_streams, duration, bit_rate, v_cnt, a_cnt, warn_cnt
        }
    ')"

    local fmt_line fmt_name fmt_long nb_streams duration bit_rate v_cnt a_cnt warn_cnt
    fmt_line="$(echo "$parse_report" | grep '^FORMAT|' | head -n1)"
    IFS='|' read -r _ fmt_name fmt_long nb_streams duration bit_rate v_cnt a_cnt warn_cnt <<< "$fmt_line"

    echo -e "  ${CYAN}Container :${NC} $fmt_name ($fmt_long)"
    echo -e "  ${CYAN}Streams   :${NC} $nb_streams total (${v_cnt:-0} video, ${a_cnt:-0} audio)"
    echo -e "  ${CYAN}Duration  :${NC} ${duration}s   ${CYAN}Bitrate:${NC} $bit_rate"
    echo ""

    while IFS='|' read -r kind stype sinfo; do
        [ "$kind" = "STREAM" ] && echo -e "    ${DIM}• [$stype] $sinfo${NC}"
    done <<< "$parse_report"
    echo ""

    if ! _media_ext_matches_format "$ext" "$fmt_name"; then
        echo -e "  ${RED}${BOLD}[FAIL] Container format mismatch!${NC}"
        echo -e "  ${RED}Extension '.$ext' does not match parsed container '$fmt_name'.${NC}"
        return 1
    fi

    if [ "${nb_streams:-0}" -lt 1 ] || [ $(( ${v_cnt:-0} + ${a_cnt:-0} )) -lt 1 ]; then
        echo -e "  ${RED}${BOLD}[FAIL] No playable video or audio streams found inside container!${NC}"
        return 1
    fi

    if [ "${warn_cnt:-0}" -gt 0 ]; then
        while IFS='|' read -r kind wmsg; do
            [ "$kind" = "WARN" ] && warn "$wmsg"
        done <<< "$parse_report"
        echo ""
        echo -e "  ${YELLOW}${BOLD}Full ffprobe output:${NC}"
        echo "$probe_out" | sed 's/^/    /'
        echo ""
        CONTAINER_HAS_WARNINGS=1
    else
        success "Container structure is valid and matches '.$ext' with clean streams."
    fi

    if command -v mediainfo &> /dev/null; then
        echo ""
        echo -e "  ${CYAN}mediainfo summary:${NC}"
        mediainfo --Inform="General;Format=%Format%, Size=%FileSize/String%, Duration=%Duration/String%" -- "$target_file" | sed 's/^/    /'
    fi

    return 0
}

_media_check_clamav() {
    local target_dir="$1"
    local target_file="$2"

    msg "Check 3/3: Scan for Malware Signatures (ClamAV)"
    brief "Installs ClamAV if missing, updates virus definitions with freshclam if needed, and scans the target folder with clamscan."
    echo ""

    local clam_freshly_installed=0
    if ! command -v clamscan &> /dev/null || ! pacman -Qq clamav &> /dev/null 2>&1; then
        warn "ClamAV is not installed. Installing clamav..."
        run_cmd "sudo pacman -S --needed --noconfirm clamav"
        if [ $? -ne 0 ] || ! command -v clamscan &> /dev/null; then
            warn "Failed to install ClamAV."
            return 2
        fi
        clam_freshly_installed=1
    else
        success "ClamAV is already installed."
    fi

    local has_db=0
    if compgen -G "/var/lib/clamav/*.cvd" > /dev/null || compgen -G "/var/lib/clamav/*.cld" > /dev/null; then
        has_db=1
    fi

    if [ "$clam_freshly_installed" -eq 1 ] || [ "$has_db" -eq 0 ]; then
        msg "Updating ClamAV signature database (sudo freshclam)..."
        run_cmd "sudo freshclam"
        local fc_rc=$?
        if [ $fc_rc -ne 0 ]; then
            if compgen -G "/var/lib/clamav/*.cvd" > /dev/null || compgen -G "/var/lib/clamav/*.cld" > /dev/null; then
                warn "freshclam returned an error (possibly clamav-freshclam daemon holds the lock), continuing with existing database."
            else
                warn "No ClamAV signature database found in /var/lib/clamav. Cannot run clamscan."
                return 2
            fi
        fi
    else
        echo -e "  ${DIM}Signature database present in /var/lib/clamav.${NC}"
        read -r -p "Update ClamAV signatures with 'sudo freshclam' before scanning? [y/N]: " upd_choice
        if [[ "${upd_choice,,}" == "y" ]]; then
            run_cmd "sudo freshclam" || warn "freshclam failed; continuing with existing database."
        fi
    fi

    echo ""
    echo -e "  ${CYAN}Scanning folder:${NC} $target_dir"
    echo -e "  ${CYAN}Command        :${NC} clamscan -r --infected \"$target_dir\""
    echo ""

    local scan_out scan_rc
    scan_out="$(clamscan -r --infected -- "$target_dir" 2>&1)"
    scan_rc=$?
    echo "$scan_out" | sed 's/^/    /'
    echo ""

    case $scan_rc in
        0)
            success "ClamAV scan clean — no malware signatures found in '$target_dir'."
            return 0
            ;;
        1)
            echo -e "  ${RED}${BOLD}[INFECTED] Malware signature(s) detected by ClamAV!${NC}"
            echo -e "  ${RED}Do NOT open '$target_file' or other files in '$target_dir'.${NC}"
            return 1
            ;;
        *)
            warn "ClamAV exited with error code $scan_rc."
            return 2
            ;;
    esac
}

verify_downloaded_media() {
    local initial_file="${1:-}"

    section_header "MEDIA GUARD :: VERIFY DOWNLOADED MEDIA"

    brief "Runs a 3-stage security check on a downloaded media file:
       1) Check Header (file signature vs extension)
       2) Actual Container Structure (ffprobe format, streams, attachments)
       3) Malware Signature Scan (ClamAV recursive folder scan)"
    echo ""
    echo -e "  ${CYAN}Working directory:${NC} $(pwd)"
    echo ""

    local input_file="$initial_file"
    if [ -z "$input_file" ]; then
        local listed_any=0
        echo -e "  ${BOLD}Files in current folder:${NC}"
        while IFS= read -r entry; do
            listed_any=1
            echo -e "    ${DIM}• $entry${NC}"
        done < <(find . -maxdepth 1 -type f -printf '%f\n' 2>/dev/null | sort | head -n 25)
        if [ $listed_any -eq 0 ]; then
            echo -e "    ${DIM}(no regular files in this folder)${NC}"
        fi
        echo ""

        read -r -e -p "Enter video filename (with extension) or path: " input_file
    fi

    # Trim whitespace and matching surrounding quotes
    input_file="${input_file#"${input_file%%[![:space:]]*}"}"
    input_file="${input_file%"${input_file##*[![:space:]]}"}"
    if [[ "$input_file" == \'*\' ]] || [[ "$input_file" == \"*\" ]]; then
        input_file="${input_file:1:${#input_file}-2}"
    fi

    if [ -z "$input_file" ]; then
        warn "No filename provided."
        return 1
    fi

    if [ ! -e "$input_file" ]; then
        warn "File not found: $input_file"
        return 1
    fi

    if [ ! -f "$input_file" ]; then
        warn "Not a regular file: $input_file"
        return 1
    fi

    if [ ! -s "$input_file" ]; then
        warn "File is empty (0 bytes): $input_file"
        return 1
    fi

    local target_file="$input_file"
    if [ -L "$target_file" ]; then
        local resolved
        resolved="$(readlink -f -- "$target_file")"
        warn "Target is a symlink pointing to: $resolved"
    fi

    local filename target_dir ext ext_lc
    filename="$(basename -- "$target_file")"
    target_dir="$(dirname -- "$target_file")"

    if [[ "$filename" != *.* ]] || [ -z "${filename%.*}" ]; then
        warn "Filename '$filename' has no extension to verify against."
        return 1
    fi

    ext="${filename##*.}"
    ext_lc="${ext,,}"

    if [ -x "$target_file" ]; then
        warn "Security notice: '$filename' has executable (+x) permissions!"
        read -r -p "Strip executable permission (chmod a-x)? [Y/n]: " strip_x
        if [[ "${strip_x,,}" != "n" ]]; then
            chmod a-x -- "$target_file" && success "Removed executable bit from '$filename'."
        fi
    fi

    local file_size file_sha256
    file_size="$(du -h -- "$target_file" | awk '{print $1}')"
    file_sha256="$(sha256sum -- "$target_file" | awk '{print $1}')"

    echo ""
    echo -e "  ${CYAN}Target File:${NC} $target_file ($file_size)"
    echo -e "  ${CYAN}Extension  :${NC} .$ext_lc"
    echo -e "  ${CYAN}SHA-256    :${NC} $file_sha256"
    echo ""

    local status_header="FAIL" status_container="SKIPPED" status_clamav="SKIPPED"
    CONTAINER_HAS_WARNINGS=0

    # --- Test 1: Check Header ---
    if _media_check_header "$target_file" "$ext_lc"; then
        status_header="PASS"
    else
        echo ""
        read -r -p "Check 1 failed. Still run ClamAV scan on '$target_dir' to inspect for malware? [y/N]: " force_clam
        if [[ "${force_clam,,}" == "y" ]]; then
            _media_check_clamav "$target_dir" "$target_file"
            case $? in
                0) status_clamav="CLEAN" ;;
                1) status_clamav="INFECTED" ;;
                *) status_clamav="ERROR" ;;
            esac
        fi
        echo ""
        echo -e "  ${RED}${BOLD}VERDICT: DO NOT OPEN — Header check failed!${NC}"
        echo -e "  ${DIM}[1] Header: $status_header | [2] Container: $status_container | [3] ClamAV: $status_clamav${NC}"
        return 1
    fi
    wait_step

    # --- Test 2: Actual Container Structure ---
    if _media_check_container "$target_file" "$ext_lc"; then
        if [ "$CONTAINER_HAS_WARNINGS" -eq 1 ]; then
            status_container="WARN"
        else
            status_container="PASS"
        fi
    else
        echo ""
        read -r -p "Check 2 failed. Still run ClamAV scan on '$target_dir' to inspect for malware? [y/N]: " force_clam2
        if [[ "${force_clam2,,}" == "y" ]]; then
            _media_check_clamav "$target_dir" "$target_file"
            case $? in
                0) status_clamav="CLEAN" ;;
                1) status_clamav="INFECTED" ;;
                *) status_clamav="ERROR" ;;
            esac
        fi
        echo ""
        echo -e "  ${RED}${BOLD}VERDICT: DO NOT OPEN — Container check failed!${NC}"
        echo -e "  ${DIM}[1] Header: $status_header | [2] Container: $status_container | [3] ClamAV: $status_clamav${NC}"
        return 1
    fi
    wait_step

    # --- Test 3: ClamAV Malware Scan ---
    _media_check_clamav "$target_dir" "$target_file"
    case $? in
        0) status_clamav="CLEAN" ;;
        1) status_clamav="INFECTED" ;;
        *) status_clamav="ERROR" ;;
    esac

    echo ""
    echo -e "${BLUE}${BOLD}============================================================${NC}"
    echo -e "   ${BOLD}MEDIA SECURITY REPORT CARD${NC}"
    echo -e "${BLUE}${BOLD}============================================================${NC}"
    echo -e "  ${CYAN}File   :${NC} $target_file ($file_size)"
    echo -e "  ${CYAN}SHA-256:${NC} $file_sha256"
    echo -e "  ${CYAN}[1/3] Header Signature   :${NC} $status_header"
    echo -e "  ${CYAN}[2/3] Container Structure:${NC} $status_container"
    echo -e "  ${CYAN}[3/3] ClamAV Malware Scan:${NC} $status_clamav"
    echo ""

    if [ "$status_clamav" = "INFECTED" ]; then
        echo -e "  ${RED}${BOLD}FINAL VERDICT: INFECTED — DO NOT OPEN! Quarantine or delete immediately.${NC}"
        return 1
    elif [ "$status_container" = "WARN" ] || [ "$status_clamav" = "ERROR" ]; then
        echo -e "  ${YELLOW}${BOLD}FINAL VERDICT: REVIEW WARNINGS BEFORE OPENING.${NC}"
        return 2
    else
        echo -e "  ${GREEN}${BOLD}FINAL VERDICT: ALL 3 CHECKS PASSED — Media file looks clean.${NC}"
        return 0
    fi
}
