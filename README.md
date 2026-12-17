# Wordle Bash Solver

Interactive Bash + `awk` Wordle helper that simulates exact green/yellow/gray feedback (including duplicate letters), dynamically re-scores surviving candidates by positional letter frequency, and pins the highest-scoring pick in bold red above the prompt.

## Usage
```bash
chmod +x solve.sh
./solve.sh
```

Provide a word list (`words-nyt.txt` or `words.txt` with one 5-letter lowercase word per line) in the same directory.

## Notes from Building It
- **Hidden Unicode:** Pasting code from web articles introduced `U+2003` em spaces (`0xE2 0x80 0x83`), breaking Bash word-splitting until replaced with ASCII spaces.
- **Frequency vs. Instinct:** On a real NYT Wordle run after an all-gray `SALET` opener, following the script's dynamic positional pick solved the puzzle in 4 guesses vs. 5 with a manual vowel-clearing guess (`CURIO`).
