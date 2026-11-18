set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-resume-store.XXXXXXXX")
children=
cleanup() {
    for child in $children; do kill "$child" 2>/dev/null || :; wait "$child" 2>/dev/null || :; done
    rm -rf "$work"
}
trap cleanup 0
trap 'exit 130' INT
trap 'exit 143' TERM HUP
. ./test/resume-store-prototype.sh
awk 'BEGIN{for(i=0;i<40001;i++)printf "%c",i%256}' > "$work/source"
hash=$(openssl dgst -sha1 "$work/source"); hash=${hash##* }
resume_open "$work/state"
resume_save "$work/source" "$hash" 40001
cmp "$work/source" "$resume_root/$hash.40001"
resume_load "$hash" 40001 "$work/result"
cmp "$work/source" "$work/result"
printf preserved > "$work/result"
# Failed reads never publish or alter the destination.
for kind in absent truncated corrupt wrong-size symlink; do
    case $kind in
        absent) rm "$resume_root/$hash.40001" ;;
        truncated) dd if="$work/source" bs=1 count=40000 of="$resume_root/$hash.40001" 2>/dev/null ;;
        corrupt) cp "$work/source" "$resume_root/$hash.40001"; printf X | dd of="$resume_root/$hash.40001" bs=1 seek=32768 conv=notrunc 2>/dev/null ;;
        wrong-size) cp "$work/source" "$resume_root/$hash.40001"; printf X >> "$resume_root/$hash.40001" ;;
        symlink) rm "$resume_root/$hash.40001"; ln -s "$work/source" "$resume_root/$hash.40001" ;;
    esac
    if resume_load "$hash" 40001 "$work/result"; then exit 1; fi
    [ "$(cat "$work/result")" = preserved ]
done
# Publishing replaces a cache symlink without following it.
resume_save "$work/source" "$hash" 40001
[ ! -L "$resume_root/$hash.40001" ]
cmp "$work/source" "$resume_root/$hash.40001"
printf invalid > "$work/bad"
if resume_save "$work/bad" "$hash" 40001; then exit 1; fi
cmp "$work/source" "$resume_root/$hash.40001"
for key in '../outside' "${hash}f" ''; do
    if resume_save "$work/source" "$key" 40001; then exit 1; fi
done
for size in 0 -1 4294967296 4/1 ''; do
    if resume_save "$work/source" "$hash" "$size"; then exit 1; fi
done
mkdir "$work/linked"
ln -s "$work/state/pieces" "$work/linked/pieces"
if resume_open "$work/linked"; then exit 1; fi
resume_open "$work/state"
# Readers racing atomic writers only receive complete, checked snapshots.
writer() { i=0;while [ "$i" -lt 12 ];do resume_save "$work/source" "$hash" 40001 || return 1;i=$((i+1));done; }
writer & first=$!; children=$first
writer & second=$!; children="$children $second"
i=0
while [ "$i" -lt 12 ]; do
    resume_load "$hash" 40001 "$work/result"
    cmp "$work/source" "$work/result"
    i=$((i+1))
done
wait "$first"; wait "$second"; children=
[ "$(find "$work" -name '.resume.*' | wc -l)" -eq 0 ]
printf 'PASS: resume storage proof, binary snapshots, rechecks, atomic races, invalid keys, links\n'
