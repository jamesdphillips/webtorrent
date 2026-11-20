set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
. "$LIB_DIR/merkle/root.sh"
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-merkle-test.XXXXXXXX")
filter=;owned_reader=
trap 'stop_children "$filter" "$owned_reader";rm -rf "$work"' 0
trap 'exit 143' INT HUP TERM
mkdir "$work/private space"
TMPDIR=$work/private\ space;export TMPDIR
for name in v2_only v2_multiple_files;do
    mkdir "$work/$name"
    od -An -v -tu1 "ref/libtorrent/v2-tests/$name.torrent" | awk -v action=layers -v dir="$work/$name" \
        -f "$LIB_DIR/core/bencode.awk" -f test/v2-fixture.awk > "$work/plan"
    while read -r expected base;do
        merkle_root "$base" < "$work/$name/$expected" > "$work/root"
        [ "$(wc -c < "$work/root")" -eq 32 ]
        [ "$(od -An -v -tx1 "$work/root" | tr -d ' \n')" = "$expected" ]
    done < "$work/plan"
done
layer=$work/v2_only/515ea9181744b817744ded9d2e8e9dc6a8450c0b0c52e24b5077f302ffbd9008
dd if="$layer" bs=32 count=1 of="$work/one" 2>/dev/null
merkle_root 0 < "$work/one" > "$work/root"
cmp "$work/one" "$work/root"
for base in -1 53 08 x '';do
    if merkle_root "$base" < "$layer" > "$work/root";then exit 1;fi
    [ ! -s "$work/root" ]
done
for bytes in 0 1 31 33 63;do
    dd if="$layer" bs=1 count="$bytes" of="$work/short" 2>/dev/null
    if merkle_root 0 < "$work/short" > "$work/root";then exit 1;fi
    [ ! -s "$work/root" ]
done
for fault in cat split openssl;do
    (
        mkdir "$work/fault-$fault"
        printf '#!/bin/sh\nexit 1\n' > "$work/fault-$fault/$fault"
        chmod +x "$work/fault-$fault/$fault"
        PATH=$work/fault-$fault:$PATH;export PATH
        if merkle_root 2 < "$layer" > "$work/root";then exit 1;fi
        [ ! -s "$work/root" ]
    )
done
tree=caller;reader=caller;count=caller;level=caller
before=$PWD
merkle_root 2 < "$layer" > "$work/root"
[ "$before:$tree:$reader:$count:$level" = "$PWD:caller:caller:caller:caller" ]
(
    cd "$work"
    mkdir relative
    TMPDIR=relative;CDPATH=.;export TMPDIR CDPATH
    merkle_root 2 < "$layer" > "$work/root"
    [ "$(wc -c < "$work/root")" -eq 32 ]
    [ "$(od -An -v -tx1 "$work/root" | tr -d ' \n')" = "${layer##*/}" ]
    [ "$(find relative -type d | wc -l)" -eq 1 ]
)
[ "$(find "$TMPDIR" -type d | wc -l)" -eq 1 ]
mkfifo "$work/input"
exec 9<>"$work/input"
LIB_DIR=$LIB_DIR /bin/sh -c '. "$LIB_DIR/merkle/root.sh";merkle_exec "$@"' merkle 0 < "$work/input" > "$work/root" & filter=$!
tries=0
while :;do
    owned_reader=$(ps -axo pid=,ppid=,comm= | awk -v parent="$filter" '$2==parent && ($3=="cat" || $3~/\/cat$/){print $1;exit}')
    [ -z "$owned_reader" ] || break
    tries=$((tries+1));[ "$tries" -lt 1000 ];sleep .01
done
kill -TERM "$filter"
result=0;wait "$filter" || result=$?;filter=
[ "$result" -eq 143 ]
if kill -0 "$owned_reader" 2>/dev/null;then exit 1;fi
owned_reader=
exec 9>&-
[ ! -s "$work/root" ]
[ "$(find "$TMPDIR" -type d | wc -l)" -eq 1 ]
printf 'PASS: pinned Merkle roots, 1000/1001-node padding, malformed input, I/O failures, isolated state and cancellation\n'
