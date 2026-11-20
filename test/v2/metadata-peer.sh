set -eu
V2_PROJECT=${V2_PROJECT-$(cd "$(dirname "$0")/../.." && pwd)}
V2_TEST_DIR=$V2_PROJECT/test/v2;export V2_PROJECT V2_TEST_DIR
. "$V2_TEST_DIR/common.sh"
LIB_DIR="$V2_PROJECT/lib";export LIB_DIR
. "$LIB_DIR/core/children.sh"
. "$LIB_DIR/peer/wire.sh"
. "$LIB_DIR/peer/hello.sh"
. "$LIB_DIR/peer/metadata.sh"
. "$LIB_DIR/peer/metadata-seed.sh"
. "$LIB_DIR/merkle/piece.sh"
. "$LIB_DIR/peer/hashes.sh"
if [ -n "${V2_HASH_FAULT-}" ];then
    faulted=no
    peer_hash_packet(){
        kind=$1;header=$2;body=${3-}
        if [ "$kind" -eq 22 ] && [ "$faulted" = no ];then
            faulted=yes
            case $V2_HASH_FAULT in
                corrupt)
                    od -An -N1 -tu1 "$body" | awk '{printf "%c",($1+1)%256}' > "$work/flip"
                    dd if="$work/flip" of="$body" bs=1 count=1 conv=notrunc 2>/dev/null ;;
                short)
                    dd if="$body" of="$work/short" bs=1 count="$(($(wc -c < "$body")-1))" 2>/dev/null
                    body=$work/short ;;
                fields)
                    cp "$header" "$work/wrong-fields"
                    printf '\001' | dd of="$work/wrong-fields" bs=1 seek=40 count=1 conv=notrunc 2>/dev/null
                    header=$work/wrong-fields ;;
                reject) kind=23;body= ;;
            esac
        fi
        bytes=48
        [ -z "$body" ] || bytes=$((bytes+$(wc -c < "$body")))
        peer_send "$kind" "$bytes" || return 1
        dd if="$header" bs=1 skip=1 count=48 >&3 2>/dev/null || return 1
        [ -z "$body" ] || cat "$body" >&3
    }
fi
seed_root=$1;work=$seed_root/peers/$$
mkdir "$work"
read_child=;net=$$;private=0;peer_poll=no
trap 'stop_children "$read_child";rm -rf "$work"' 0
trap 'exit 143' INT HUP TERM
dht_port(){ return 1; }
for file in info info-sha peer-id;do ln "$seed_root/$file" "$work/$file";done
: > "$work/magnet-v2"
exec 3>&1 4<&0
peer_read 68 "$work/handshake"
printf '\023BitTorrent protocol' > "$work/expected"
dd if="$work/handshake" of="$work/protocol" bs=1 count=20 2>/dev/null
cmp "$work/expected" "$work/protocol"
dd if="$work/handshake" of="$work/remote" bs=1 skip=28 count=20 2>/dev/null
cmp "$work/info-sha" "$work/remote"
{ peer_header extended;cat "$work/info-sha" "$work/peer-id"; } >&3
remote_id=0;metadata_size=0;part=0
peer_metadata_map "$(wc -c < "$work/info" | tr -d ' ')" > "$work/extension"
peer_extended 0 "$work/extension"
while peer_frame;do
    case $type in
        20) seed_metadata ;;
        21) peer_hashes
            printf '%s %s %s %s %s %s\n' "$hash_root" "$hash_base" "$hash_index" "$hash_length" "$hash_proof" "$hash_kind" >> "$seed_root/hash-log" ;;
    esac
done
