#!/bin/bash
# ==============================================================================
# SRT Clipper (sclip) — SRT Subtitle Parser & Timestamp Calculator
# ==============================================================================

# Parse an .srt file into a tab-delimited manifest:
#   clip_idx \t cue_id \t ss_sec \t dur_sec \t srt_range \t dialogue
# Prints summary line to stdout: "<valid_count> <skipped_count>"
srt_parse_manifest() {
    local srt_file="$1"
    local pad_sec="${2:-0.15}"
    local manifest_file="$3"

    awk -v pad_sec="$pad_sec" -v out_file="$manifest_file" '
        function trim(s) {
            sub(/^[[:space:]]+/, "", s)
            sub(/[[:space:]]+$/, "", s)
            return s
        }
        function strip_tags(s) {
            gsub(/<[^>]*>/, "", s)
            gsub(/\{\\[^}]*\}/, "", s)
            gsub(/\t/, " ", s)
            gsub(/[[:space:]]+/, " ", s)
            return trim(s)
        }
        function ts_to_ms(ts,    hms, frac, parts, h, m, sec, ms) {
            gsub(/,/, ".", ts)
            split(ts, parts, ".")
            split(parts[1], hms, ":")
            h = hms[1] + 0
            m = hms[2] + 0
            sec = hms[3] + 0
            frac = (length(parts) >= 2 ? parts[2] : "0")
            while (length(frac) < 3) frac = frac "0"
            ms = substr(frac, 1, 3) + 0
            return ((h * 3600 + m * 60 + sec) * 1000) + ms
        }
        function flush_cue(    start_ms, end_ms, ss_ms, end_pad_ms, dur_ms, clean_txt) {
            if (!in_cue) return
            in_cue = 0

            start_ms = ts_to_ms(cur_start)
            end_ms   = ts_to_ms(cur_end)

            if (end_ms <= start_ms) {
                skipped++
                return
            }

            clean_txt = strip_tags(cur_text)
            if (clean_txt == "") {
                skipped++
                return
            }

            ss_ms = start_ms - pad_ms
            if (ss_ms < 0) ss_ms = 0
            end_pad_ms = end_ms + pad_ms
            dur_ms = end_pad_ms - ss_ms
            if (dur_ms <= 0) {
                skipped++
                return
            }

            valid++
            printf "%d\t%s\t%.3f\t%.3f\t%s --> %s\t%s\n", \
                valid, (cur_id == "" ? valid : cur_id), \
                ss_ms / 1000.0, dur_ms / 1000.0, \
                cur_start, cur_end, clean_txt > out_file
        }
        BEGIN {
            pad_ms = int((pad_sec + 0) * 1000 + 0.5)
            if (pad_ms < 0) pad_ms = 0
            in_cue = 0
            valid = 0
            skipped = 0
            pending_id = ""
            cur_id = ""
            cur_start = ""
            cur_end = ""
            cur_text = ""
            printf "" > out_file
        }
        {
            if (NR == 1) {
                gsub(/^\xef\xbb\xbf/, "", $0)
            }
            gsub(/\r/, "", $0)
            line = trim($0)

            if (line == "") {
                flush_cue()
                pending_id = ""
                next
            }

            if (line ~ /^[0-9]{1,2}:[0-9]{2}:[0-9]{2}[,.][0-9]{1,3}[[:space:]]*-->[[:space:]]*[0-9]{1,2}:[0-9]{2}:[0-9]{2}[,.][0-9]{1,3}/) {
                if (in_cue) {
                    flush_cue()
                }
                split(line, arr, /[[:space:]]*-->[[:space:]]*/)
                cur_start = arr[1]
                # End timestamp may have positioning tags after whitespace
                split(arr[2], end_arr, /[[:space:]]+/)
                cur_end = end_arr[1]
                cur_id = pending_id
                pending_id = ""
                cur_text = ""
                in_cue = 1
                next
            }

            if (!in_cue) {
                if (line ~ /^[0-9]+$/) {
                    pending_id = line
                } else {
                    pending_id = ""
                }
                next
            }

            if (cur_text == "") {
                cur_text = line
            } else {
                cur_text = cur_text " " line
            }
        }
        END {
            flush_cue()
            close(out_file)
            printf "%d %d\n", valid, skipped
        }
    ' "$srt_file"
}
