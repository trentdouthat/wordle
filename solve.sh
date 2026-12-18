#!/bin/bash

# Use trimmed NYT list if present, otherwise fall back to words.txt
WORDFILE="words-nyt.txt"
if [[ ! -f "$WORDFILE" ]]; then
    WORDFILE="words.txt"
fi

if [[ ! -f "$WORDFILE" ]]; then
    echo "Error: Neither words-nyt.txt nor words.txt found in $(pwd)."
    exit 1
fi

TMP_CANDIDATES=$(mktemp)
TMP_NEXT=$(mktemp)
trap 'rm -f "$TMP_CANDIDATES" "$TMP_NEXT"' EXIT

# Start with clean 5-letter lowercase words
grep -E '^[a-z]{5}$' "$WORDFILE" | sort -u > "$TMP_CANDIDATES"

RED='\033[1;31m'
RESET='\033[0m'

echo "Loaded $(wc -l < "$TMP_CANDIDATES") candidate words from $WORDFILE."
echo "Feedback format: g = green, y = yellow, b (or .) = gray. Type 'q' to quit."
echo

turn=1
while (( turn <= 6 )); do
    read -r -p "Turn $turn guess  (5 letters, or q): " guess
    guess=$(echo "$guess" | tr '[:upper:]' '[:lower:]')
    [[ "$guess" == "q" ]] && break

    if [[ ! "$guess" =~ ^[a-z]{5}$ ]]; then
        echo "Please enter exactly 5 letters."
        continue
    fi

    read -r -p "Turn $turn result (g/y/b, e.g. bbgby): " result
    result=$(echo "$result" | tr '[:upper:]' '[:lower:]' | tr '.x-' 'bbb')

    if [[ "$result" == "ggggg" ]]; then
        echo -e "\nSolved in $turn! Answer: ${RED}${guess}${RESET}"
        break
    fi

    if [[ ! "$result" =~ ^[gyb]{5}$ ]]; then
        echo "Please enter 5 characters using g (green), y (yellow), or b/. (gray)."
        continue
    fi

    # Filter candidates by exact Wordle feedback simulation
    awk -v g="$guess" -v target_fb="$result" '
    function get_feedback(secret, gs,    i, j, res, used, s_ch, g_ch) {
        for (i = 1; i <= 5; i++) {
            res[i] = "b"
            used[i] = 0
        }
        # Pass 1: exact (green) matches
        for (i = 1; i <= 5; i++) {
            s_ch = substr(secret, i, 1)
            g_ch = substr(gs, i, 1)
            if (s_ch == g_ch) {
                res[i] = "g"
                used[i] = 1
            }
        }
        # Pass 2: wrong-position (yellow) matches
        for (i = 1; i <= 5; i++) {
            if (res[i] == "g") continue
            g_ch = substr(gs, i, 1)
            for (j = 1; j <= 5; j++) {
                if (!used[j] && substr(secret, j, 1) == g_ch) {
                    res[i] = "y"
                    used[j] = 1
                    break
                }
            }
        }
        return res[1] res[2] res[3] res[4] res[5]
    }
    {
        if (get_feedback($0, g) == target_fb) print $0
    }' "$TMP_CANDIDATES" > "$TMP_NEXT"

    mv "$TMP_NEXT" "$TMP_CANDIDATES"
    count=$(wc -l < "$TMP_CANDIDATES")

    if (( count == 0 )); then
        echo -e "\nNo matching words left in $WORDFILE."
        break
    fi

    echo -e "\n--- $count possible solution(s) remaining ---"

    # Score remaining words by positional letter frequency and highlight #1 in red
    awk '
    {
        words[NR] = $0
        for (i = 1; i <= 5; i++) {
            pos_freq[i, substr($0, i, 1)]++
        }
    }
    END {
        for (w = 1; w <= NR; w++) {
            word = words[w]
            score = 0
            for (i = 1; i <= 5; i++) {
                score += pos_freq[i, substr(word, i, 1)]
            }
            printf "%d %s\n", score, word
        }
    }' "$TMP_CANDIDATES" | sort -nr | head -n 10 | sort -n | awk -v red="$RED" -v reset="$RESET" -v total="$count" '
    {
        scores[NR] = $1
        words[NR] = $2
        if (NR == 1 || $1 > max) max = $1
    }
    END {
        if (total > NR) {
            printf "  ... (%d lower-scoring hidden)\n", total - NR
        }
        for (i = 1; i <= NR; i++) {
            if (scores[i] == max) {
                printf "%s%6d  %s  (top pick)%s\n", red, scores[i], words[i], reset
            } else {
                printf "%6d  %s\n", scores[i], words[i]
            }
        }
    }'
    echo
    (( turn++ ))
done