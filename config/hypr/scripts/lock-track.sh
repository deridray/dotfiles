#!/usr/bin/env bash
# Keep playerctl's format braces out of Hyprlang and metadata out of Pango markup.
track=$(playerctl metadata --format '{{artist}}  ·  {{title}}' 2>/dev/null) || exit 0
track=${track%%$'\n'*}
if (( ${#track} > 52 )); then track="${track:0:51}…"; fi
printf '%s\n' "$track" | sed 's/\&/\&amp;/g;s/</\&lt;/g;s/>/\&gt;/g'
