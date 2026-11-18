set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-binary-keys.XXXXXXXX")
trap 'rm -rf "$work"' 0
cat > "$work/check.awk" <<'AWK'
END {
    root=b_parse(0)
    if(b_type[root]!="d" || b_pos!=b_size+1 || b_count[root]!=3) exit 1
    if(b_hex(b_key[root,1])!="00" || b_hex(b_key[root,2])!="0000" || b_hex(b_key[root,3])!="6964") exit 1
    if(b_value[b_field[root,"id"]]!="3" || b_field[root,""]) exit 1
}
AWK
printf 'd1:\000i1e2:\000\000i2e2:idi3ee' > "$work/input"
od -An -v -tu1 "$work/input" > "$work/bytes"
LC_ALL=C awk -f lib/bencode.awk -f "$work/check.awk" "$work/bytes"
cat > "$work/alias.awk" <<'AWK'
END {
    root=b_parse(0)
    if(b_pos!=b_size+1 || b_field[root,"id"] || b_hex(b_key[root,1])!="690064") exit 1
}
AWK
printf 'd3:i\000di9ee' > "$work/input"
od -An -v -tu1 "$work/input" > "$work/bytes"
LC_ALL=C awk -f lib/bencode.awk -f "$work/alias.awk" "$work/bytes"
printf 'd2:\000\000i1e1:\000i2ee' > "$work/input"
od -An -v -tu1 "$work/input" > "$work/bytes"
if LC_ALL=C awk -f lib/bencode.awk -f "$work/alias.awk" "$work/bytes" 2> "$work/error"; then exit 1; fi
grep 'unsorted or duplicate' "$work/error" >/dev/null
printf 'PASS: binary dictionary keys, exact ordering, no NUL alias to text keys\n'
