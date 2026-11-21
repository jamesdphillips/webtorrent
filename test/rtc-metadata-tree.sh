set -eu
cd "$(dirname "$0")/.."
project=$PWD;LIB_DIR=$project/lib;export LIB_DIR
. "$LIB_DIR/core/children.sh"
. "$LIB_DIR/core/clock.sh"
. "$LIB_DIR/native/build-datagram.sh"
. "$LIB_DIR/dht/client.sh"
. "$LIB_DIR/peer/wire.sh"
. "$LIB_DIR/peer/hello.sh"
. "$LIB_DIR/peer/metadata.sh"
. "$LIB_DIR/peer/metadata-client.sh"
. "$LIB_DIR/rtc/metadata.sh"
root=$(mktemp -d /tmp/webtorrent-rtc-metadata-tree.XXXXXXXX)
seed=;rtc_metadata_job=;rtc_metadata_watcher=
clean(){
    stop_children "$seed" "$rtc_metadata_job" "$rtc_metadata_watcher"
    exec 7>&- 8>&-;rm -rf "$root"
}
trap clean 0
trap 'exit 143' INT HUP TERM
build_datagram "$root/clock"
for mode in v2-good hybrid-good v2-bad-full hybrid-bad-full bad-layer;do
    base=$root/$mode;seed_root=$base/seed
    mkdir -p "$seed_root/peers"
    rtc_format=v2
    case $mode in hybrid-*) rtc_format=hybrid;;esac
    . "$project/test/rtc-magnet-tree.sh"
    printf abcdefghijklmnopqrst >"$seed_root/peer-id"
    printf '0\n' >"$seed_root/now"
    work=$base/client;path=$work/contact;mkdir -p "$path"
    ln "$root/clock" "$work/udp-pipe"
    cp "$seed_root/info-sha" "$work/info-sha"
    cp "$seed_root/info-full" "$work/info-full"
    printf ABCDEFGHIJKLMNOPQRST >"$work/peer-id"
    [ "$rtc_format" != v2 ] || : >"$work/magnet-v2"
    case $mode in
        *-bad-full)
            dd if=/dev/zero of="$work/info-full" bs=1 seek=20 count=12 conv=notrunc 2>/dev/null
            ! cmp -s "$seed_root/info-full" "$work/info-full" ;;
        bad-layer)
            full_root=$(od -An -v -tx1 "$base/root" | tr -d ' \n')
            dd if=/dev/zero of="$seed_root/layer-$full_root" bs=1 count=32 conv=notrunc 2>/dev/null ;;
    esac
    mkfifo "$path/receive" "$path/send"
    exec 7<>"$path/receive" 8<>"$path/send"
    "${RTC_METADATA_SHELL-dash}" -c '. "$LIB_DIR/peer/worker.sh";seed_peer_exec "$1"' metadata-tree-seed \
        "$seed_root" <"$path/send" >"$path/receive" 7>&- 8>&- 2>"$base/seed.log" &seed=$!
    printf '%s\n' "$seed" >"$path/stream.owner"
    od -An -v -tx1 "$seed_root/peer-id" | tr -d ' \n' >"$path/peer-id"
    printf '\n' >>"$path/peer-id"
    private=0;peer_poll=no;peer_clock=
    result=0;rtc_metadata_contact "$path" || result=$?
    case $mode in
        *-good)
            [ "$result" -eq 0 ];cmp "$seed_root/info" "$work/metadata"
            if [ "$rtc_format" = v2 ];then
                full_root=$(od -An -v -tx1 "$base/root" | tr -d ' \n')
                cmp "$base/layer" "$work/fetch/layer-$full_root"
            else
                [ -s "$work/fetch/v2-requests" ]
                [ ! -e "$work/hash-request" ]
            fi ;;
        *) [ "$result" -ne 0 ] ;;
    esac
    [ -f "$path/release" ] && [ -z "$rtc_metadata_job" ] && [ -z "$rtc_metadata_watcher" ]
    stop_children "$seed";seed=
    exec 7>&- 8>&-
done
printf 'PASS: RTC v2/hybrid metadata verifies full hashes and layers, rejects wrong trailing digest bytes and corrupt seed layers\n'
