set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
peer_shell=${PEER_STREAM_SHELL:-dash}
. "$LIB_DIR/core/children.sh"
. "$LIB_DIR/core/clock.sh"
. "$LIB_DIR/native/build-datagram.sh"
. "$LIB_DIR/peer/pool.sh"
base=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-peer-stream.XXXXXXXX")
peer_jobs=;pool_jobs=;seed=;publisher=
clean(){ stop_children $peer_jobs "$publisher" "$seed";exec 7>&- 8>&-;rm -rf "$base"; }
trap clean 0
trap 'exit 143' INT HUP TERM
. "$LIB_DIR/rtc/pool.sh"
for mode in good wrong-id;do
    work=$base/$mode
    mkdir -p "$work/pieces" "$work/seed/peers"
    awk 'BEGIN{for(i=0;i<40000;i++)printf "%c",i%256}' >"$work/seed/payload"
    {
        printf 'd6:lengthi40000e4:name7:payload12:piece lengthi32768e6:pieces40:'
        dd if="$work/seed/payload" bs=32768 count=1 2>/dev/null | openssl dgst -sha1 -binary
        dd if="$work/seed/payload" bs=32768 skip=1 count=1 2>/dev/null | openssl dgst -sha1 -binary
        printf e
    } >"$work/seed/info"
    openssl dgst -sha1 -binary "$work/seed/info" >"$work/info-sha"
    cp "$work/info-sha" "$work/seed/info-sha"
    printf ABCDEFGHIJKLMNOPQRST >"$work/peer-id"
    printf abcdefghijklmnopqrst >"$work/seed/peer-id"
    printf '32768\n' >"$work/piece-length";printf '40000\n' >"$work/total"
    printf '0\n' >"$work/private";printf '\n' >"$work/dht-pid"
    printf '1\n' >"$work/seed/private";printf '0\n' >"$work/seed/now"
    for piece in 0 1;do
        dd if="$work/seed/payload" bs=32768 skip="$piece" count=1 2>/dev/null | openssl dgst -sha1 | sed 's/.*= //'
    done >"$work/hashes"
    for file in piece-length total hashes;do cp "$work/$file" "$work/seed/$file";done
    piece_length=32768;total=40000;num_pieces=2
    build_datagram "$work/udp-pipe"
    rtc_root=$work/rtc;rtc_path=$rtc_root/1/peers/1
    mkdir -p "$rtc_path"
    mkfifo "$rtc_path/receive" "$rtc_path/send"
    exec 7<>"$rtc_path/receive" 8<>"$rtc_path/send"
    LIB_DIR=$LIB_DIR "$peer_shell" -c '. "$LIB_DIR/peer/worker.sh";seed_peer_exec "$1"' stream-seed \
        "$work/seed" <"$rtc_path/send" >"$rtc_path/receive" 7>&- 8>&- & seed=$!
    expected=$(od -An -v -tx1 "$work/seed/peer-id" | tr -d ' \n')
    [ "$mode" = good ] || expected=0000000000000000000000000000000000000000
    printf '%s\n' "$expected" >"$rtc_path/peer-id"
    printf '%s\n' "$seed" >"$rtc_path/stream.owner"
    : >"$work/peers"
    rtc_jobs=$seed;rtc_deadline=$(($(transport_now "$work/udp-pipe")+1000));resume=no;state=
    (exec 7>&- 8>&-;sleep .2;: >"$rtc_path/transport.ready") & publisher=$!
    result=0;peer_pool_run || result=$?
    wait "$publisher";publisher=
    kill -0 "$seed"
    [ -z "$peer_jobs" ] && [ -z "$pool_jobs" ]
    if [ "$mode" = good ];then
        [ "$result" -eq 0 ];cat "$work/pieces/0" "$work/pieces/1" >"$work/actual"
        cmp "$work/seed/payload" "$work/actual"
    else [ "$result" -ne 0 ];set -- "$work"/pieces/*;[ ! -f "$1" ];fi
    [ ! -s "$work/pex-live" ]
    [ -f "$rtc_path/release" ] && [ -f "$rtc_path/attached" ]
    stop_children "$seed";seed=
    exec 7>&- 8>&-
done
. "$LIB_DIR/peer/connect.sh"
peer_dial=stream
for peer_stream_owner in '' 0 1 invalid;do
    if peer_open;then exit 1;fi
done
printf 'PASS: late stream discovery, verified pool transfer, identity rejection, release, owner survival and no PEX\n'
