set -eu
V2_PROJECT=${V2_PROJECT-$(cd "$(dirname "$0")/../.." && pwd)}
V2_TEST_DIR=$V2_PROJECT/test/v2;export V2_PROJECT V2_TEST_DIR
. "$V2_TEST_DIR/common.sh"
LIB_DIR="$V2_PROJECT/lib"
. "$LIB_DIR/core/children.sh"
. "$LIB_DIR/peer/wire.sh"
. "$LIB_DIR/peer/hello.sh"
. "$LIB_DIR/merkle/piece.sh"
. "$LIB_DIR/merkle/proof.sh"
. "$LIB_DIR/merkle/tree.sh"
. "$LIB_DIR/peer/hash-wire.sh"
root=$1;work=$root/server
mkdir "$work"
ln "$root/map" "$work/map"
read_child=;net=$$;private=0;peer_poll=no
trap 'stop_children "$read_child"' 0
trap 'exit 143' INT HUP TERM
dht_port(){ return 1; }
exec 3>&1 4<&0
peer_read 68 "$work/handshake"
{ peer_header extended;cat "$root/info-sha" "$root/peer-id"; } >&3
printf '\000\000\000\002\005\340' >&3
peer_send 1
hash_root=$(od -An -v -tx1 "$V2_FIXTURE/b-root" | tr -d ' \n')
make_request(){
    awk -v root="$hash_root" -v base="$1" -v start="$2" -v count=2 -v proof="$3" \
        -f "$LIB_DIR/core/bytes.awk" -f "$LIB_DIR/peer/hashes.awk" -f "$LIB_DIR/peer/hash-emit.awk" > "$work/request"
}
reply(){
    while :;do peer_frame;case $type in 22|23) break ;; esac;done
    [ "$type" -eq "$1" ]
    dd if="$work/request" of="$work/wanted" bs=1 skip=1 count=48 2>/dev/null
    dd if="$work/message" of="$work/got" bs=1 skip=1 count=48 2>/dev/null
    cmp "$work/wanted" "$work/got"
    if [ "$type" -eq 22 ];then
        dd if="$work/message" of="$work/proof" bs=1 skip=49 2>/dev/null
        v2_proof "$2" "$3" 2 "$4" 3 "$hash_root" < "$work/proof"
    else [ "$length" -eq 49 ];fi
}
request(){
    make_request "$1" "$2" "$3"
    { printf '\000\000\000\061';cat "$work/request"; } >&3
    reply "$4" "$1" "$2" "$3"
}
task(){
    until [ -f "$root/downloads/1/ready" ];do sleep .01;done
    hash=$(sed -n "$(($1+1))p" "$root/hashes")
    geometry=$(sed -n "$(($1+1))p" "$root/map")
    set -- "$1" $geometry
    printf '%s %s %s %s\n' "$1" "$hash" "$3" "$4" > "$root/downloads/1/task-next"
    rm "$root/downloads/1/ready"
    mv "$root/downloads/1/task-next" "$root/downloads/1/task"
}
get_block(){
    while :;do peer_frame;[ "$type" -ne 21 ];[ "$type" -ne 6 ] || break;done
    peer_values "$work/message" 3
    printf '\n'
}
send_block(){
    peer_send 7 "$1" "$2" "$3"
    base=0;[ "$1" -eq 1 ] || base=65536
    file_range "$V2_FIXTURE/data/root/b" "$((base+$2))" "$3" >&3
}
block(){ set -- $(get_block);send_block "$@"; }
have(){
    while :;do peer_frame;[ "$type" -ne 4 ] || break;done
    [ "$(peer_values "$work/message" 1)" -eq "$1" ]
}
request 2 0 0 22
request 0 0 2 23
task 1
block;block;block;block
have 1
request 0 0 2 22
request 0 4 2 23
make_request 2 0 0
printf '\000\000' >&3
sleep .2
task 2
get_block > "$work/pending"
get_block >> "$work/pending"
{ printf '\000\061';cat "$work/request"; } >&3
reply 22 2 0 0
while read -r index offset size;do send_block "$index" "$offset" "$size";done < "$work/pending"
have 2
request 0 4 2 22
sleep .3
request 0 6 2 22
: > "$root/passed"
