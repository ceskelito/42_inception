#!/usr/bin/env bash
set -eu -o pipefail

max=6
while getopts ":d:" opt; do
    case $opt in
        d) max=$OPTARG ;;
        *) echo "Usage: $0 [-d depth] file.md" >&2; exit 1 ;;
    esac
done
shift $((OPTIND - 1))
[ $# -eq 1 ] || { echo "Usage: $0 [-d depth] file.md" >&2; exit 1; }

# Stream A: indentazione + testo del titolo
# Stream B: anchor GitHub-style (minuscole, spazi -> '-', non-alnum rimossi)
paste -d "$(printf '\t')" \
    <(sed -E -n "/^#{1,${max}}[[:space:]]/p" "$1" | \
        sed -E -e 's/# /- /' -e 's/#/\t/g') \
    <(sed -E -n "/^#{1,${max}}[[:space:]]/p" "$1" | \
        sed -E -e 's/^#+[[:space:]]+//' \
            -e "s/[^[:alnum:] -]//g" \
            -e 's/ /-/g' \
            -e 's/-+/-/g' \
            -e 's/^-+//; s/-$//' | \
        tr 'A-Z' 'a-z') |
# Assembla la riga TOC
    sed -E 's/^(\t*)- (.*)\t(.*)$/\1- [\2](#\3)/'
