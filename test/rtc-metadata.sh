set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib;export LIB_DIR
. "$LIB_DIR/core/children.sh"
. "$LIB_DIR/core/clock.sh"
. "$LIB_DIR/native/build-datagram.sh"
. "$LIB_DIR/dht/client.sh"
. "$LIB_DIR/peer/wire.sh"
. "$LIB_DIR/peer/hello.sh"
. "$LIB_DIR/peer/metadata.sh"
. "$LIB_DIR/peer/metadata-client.sh"
. "$LIB_DIR/rtc/metadata.sh"
base=$(mktemp -d /tmp/webtorrent-rtc-metadata.XXXXXXXX)
seed=;rtc_metadata_job=;rtc_metadata_watcher=
clean(){ stop_children "$seed" "$rtc_metadata_job" "$rtc_metadata_watcher";exec 7>&- 8>&-;rm -rf "$base"; }
trap clean 0
trap 'exit 143' INT HUP TERM
build_datagram "$base/clock"
printf hi >"$base/payload"
{
    printf 'd6:lengthi2e4:name4:tiny7:padding20000:'
    awk 'BEGIN{for(i=0;i<20000;i++)printf "%c",i%256}'
    printf '12:piece lengthi16e6:pieces20:'
    openssl dgst -sha1 -binary "$base/payload"
    printf '7:privatei1ee'
} >"$base/info"
for mode in good wrong-peer corrupt;do
    work=$base/$mode;path=$work/contact
    mkdir -p "$path" "$work/seed/peers"
    ln "$base/clock" "$work/udp-pipe"
    cp "$base/info" "$work/seed/info"
    cp "$base/payload" "$work/seed/payload"
    openssl dgst -sha1 -binary "$base/info" >"$work/info-sha"
    cp "$work/info-sha" "$work/seed/info-sha"
    [ "$mode" != corrupt ] || printf Z | dd of="$work/seed/info" bs=1 seek=100 conv=notrunc 2>/dev/null
    printf ABCDEFGHIJKLMNOPQRST >"$work/peer-id"
    printf abcdefghijklmnopqrst >"$work/seed/peer-id"
    printf '16\n' >"$work/seed/piece-length"
    printf '2\n' >"$work/seed/total"
    printf '1\n' >"$work/seed/private";printf '0\n' >"$work/seed/now"
    openssl dgst -sha1 "$base/payload" | sed 's/.*= //' >"$work/seed/hashes"
    mkfifo "$path/receive" "$path/send"
    exec 7<>"$path/receive" 8<>"$path/send"
    "${RTC_METADATA_SHELL-dash}" -c '. "$LIB_DIR/peer/worker.sh";seed_peer_exec "$1"' metadata-seed \
        "$work/seed" <"$path/send" >"$path/receive" 7>&- 8>&- 2>"$work/seed.log" &seed=$!
    printf '%s\n' "$seed" >"$path/stream.owner"
    expected=$(od -An -v -tx1 "$work/seed/peer-id" | tr -d ' \n')
    [ "$mode" != wrong-peer ] || expected=0000000000000000000000000000000000000000
    printf '%s\n' "$expected" >"$path/peer-id"
    private=0;peer_poll=no;peer_clock=
    result=0;rtc_metadata_contact "$path" || result=$?
    if [ "$mode" = good ];then
        [ "$result" -eq 0 ];cmp "$base/info" "$work/metadata"
        [ "$(wc -c <"$work/metadata")" -gt 16384 ]
    else [ "$result" -ne 0 ];fi
    kill -0 "$seed"
    [ -f "$path/release" ] && [ -f "$path/metadata-attached" ]
    [ -z "$rtc_metadata_job" ] && [ -z "$rtc_metadata_watcher" ]
    [ ! -s "$work/pex-state" ]
    stop_children "$seed";seed=
    exec 7>&- 8>&-
done
work=$base/invalid;path=$work/contact;mkdir -p "$path"
for owner in '' 0 1 invalid;do
    printf '%s\n' "$owner" >"$path/stream.owner"
    printf '6162636465666768696a6b6c6d6e6f7071727374\n' >"$path/peer-id"
    if rtc_metadata_contact "$path";then exit 1;fi
    [ -z "$rtc_metadata_job" ] && [ -z "$rtc_metadata_watcher" ]
done
printf '%s\n' "$$" >"$path/stream.owner"
for identity in '' invalid ABCDEF 1234;do
    printf '%s\n' "$identity" >"$path/peer-id"
    if rtc_metadata_contact "$path";then exit 1;fi
    [ -z "$rtc_metadata_job" ] && [ -z "$rtc_metadata_watcher" ]
done
printf 'PASS: RTC metadata stream verifies two binary blocks, rejects wrong identity/hash and malformed owners/pins, releases contact and preserves transport ownership\n'
