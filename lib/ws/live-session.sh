wss_build() {
    . "$LIB_DIR/native/build-transport.sh"
    build_transport "$@"
}
wss_clean() {
    exec 7>&-
    if [ -n "$client" ];then kill "$client" 2>/dev/null || :;wait "$client" 2>/dev/null || :;fi
    if [ -n "$reader" ];then wait "$reader" 2>/dev/null || :;fi
    printf 'WSS proof files: %s\n' "$work"
}
wss_open() {
    WS_WORK=$(mktemp -d "${WS_PARENT-${TMPDIR:-/tmp}}/webtorrent-wss-live.XXXXXXXX") || return 1
    work=$WS_WORK;client= reader=
    trap wss_clean 0
    trap 'exit 143' INT HUP TERM
    wss_start "$work" "$@"
}
# The caller creates this tree and owns traps for reconnecting sessions.
wss_start() {
    WS_WORK=$1;shift;work=$WS_WORK;client= reader=
    LIB_DIR=${LIB_DIR-$PWD/lib};export LIB_DIR
    WS_ROOT=${WS_ROOT-$LIB_DIR/ws}
    JSON_ROOT=${JSON_ROOT-$LIB_DIR/json}
    export WS_ROOT WS_WORK JSON_ROOT
    LC_ALL=C;export LC_ALL
    . "$WS_ROOT/endpoint.sh"
    wss_endpoint "$work" "${2-wss://tracker.openwebtorrent.com/}" || return 1
    wss_build "$work/pipe" || return 1
    . "$WS_ROOT/challenge.sh"
    . "$LIB_DIR/core/frame.sh"
    wsh_challenge "$work" || return 1
    WS_EXPECTED=$wsh_expected;WS_KEY=$wsh_key;export WS_EXPECTED WS_KEY
    awk -f "$WS_ROOT/request.awk" -f - >"$work/payload" <<'AWK' || return 1
BEGIN{printf "%s",wsh_request(ENVIRON["WSS_AUTHORITY"],ENVIRON["WSS_TARGET"],ENVIRON["WS_KEY"])}
AWK
    [ -s "$work/payload" ] || return 1
    mkfifo "$work/input" "$work/output" || return 1
    exec 7<>"$work/input" || return 1
    "$work/pipe" "$wss_host" "$wss_port" "$wss_mode" dtls_verify dtls_state dtls_receive - \
        <"$work/input" >"$work/output" 2>"$work/client.err" 7>&- & client=$!
    "${WS_SHELL:-dash}" "$WS_ROOT/$1" <"$work/output" >"$work/reader.log" 2>&1 7>&- & reader=$!
    exec 7>"$work/input" || return 1
    wss_send || return 1
    wss_wait upgraded
}
wss_wait() {
    tries=0
    until [ -s "$work/$1" ];do
        [ ! -f "$work/failed" ] && kill -0 "$client" && kill -0 "$reader" || return 1
        tries=$((tries+1));[ "$tries" -lt 100 ] || return 1
        sleep .2
    done
}
wss_mask() {
    /usr/bin/openssl rand 4 >"$work/mask"
    od -An -v -tu1 "$work/mask" >"$work/mask.bytes"
}
wss_send() {
    wss_size=$(wc -c <"$work/payload")
    [ "$wss_size" -gt 0 ] || return 2
    mkdir -p "$work/tx"
    wss_block=0;wss_blocks=$(((wss_size+4095)/4096))
    while [ "$wss_block" -lt "$wss_blocks" ];do
        dd if="$work/payload" of="$work/tx/payload" bs=4096 skip="$wss_block" count=1 2>/dev/null || return 1
        frame_wrap "$work/tx" || return 1
        cat "$work/tx/header" "$work/tx/payload" >&7 || return 1
        wss_block=$((wss_block+1))
    done
}
wss_finish() {
    exec 7>&-
    result=0;wait "$client" || result=$?;client=
    case $result in 0|3) ;; *) return 1;;esac
    wait "$reader" || { reader=;return 1; };reader=
}
