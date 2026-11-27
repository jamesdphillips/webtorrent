set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
. "$LIB_DIR/core/children.sh"
. "$LIB_DIR/peer/wire.sh"
. "$LIB_DIR/peer/connect.sh"
. "${RTC_METADATA_RUNTIME-$LIB_DIR/rtc/metadata.sh}"
base=$(mktemp -d /private/tmp/webtorrent-metadata-control.XXXXXXXX)
contact=;work=
clean(){
    test_result=$?
    stop_children "$contact"
    if [ -n "$work" ]&&[ -f "$work/body-pid" ];then read -r body_pid <"$work/body-pid";stop_children "$body_pid";fi
    exec 7>&- 8>&-
    if [ "$test_result" = 0 ]&&[ "${KEEP_WORK-no}" != yes ];then rm -rf "$base"
    else printf 'Metadata control files: %s\n' "$base" >&2;fi
}
trap clean 0
trap 'exit 143' INT HUP TERM
transport_now(){ cat "$work/time"; }
metadata_body(){
    net=$peer_stream_owner;peer_dial=stream;read_child=
    trap 'peer_disconnect;: >"$work/body-done"' 0
    trap 'exit 1' INT HUP TERM
    sleep 1 & witness=$!
    ps -p "$witness" -o ppid= | tr -d ' ' >"$work/body-pid"
    stop_children "$witness"
    [ "$mode" != worker-fail ]||return 2
    exec 3>&1 4<&0
    peer_read "$wanted" "$work/$target"
}
# Both callback forms let this regression reproduce the old launch contract.
metadata_peer() ( metadata_body; )
metadata_peer_exec(){ metadata_body;exit; }
wait_path(){
    spins=0
    until [ -f "$1" ];do
        kill -0 "$contact";spins=$((spins+1));[ "$spins" -lt 1000 ];sleep .01
    done
}
for mode in ${1-cancel progress worker-fail handshake prefix};do
    case $mode in cancel|progress|worker-fail|handshake|prefix) ;;*) exit 2;;esac
    work=$base/$mode;path=$work/contact;mkdir -p "$path"
    printf '0\n' >"$work/time"
    printf '%s\n' "$$" >"$path/stream.owner"
    printf '6162636465666768696a6b6c6d6e6f7071727374\n' >"$path/peer-id"
    mkfifo "$path/receive" "$path/send";exec 7<>"$path/receive" 8<>"$path/send"
    target=message;wanted=512;pulse_size=128
    case $mode in handshake) target=handshake;;prefix) target=length;wanted=4;pulse_size=1;;esac
    peer_poll=no
    (trap - 0;rtc_metadata_contact "$path" 7>&- 8>&-) >"$work/contact.log" 2>&1 &contact=$!
    wait_path "$work/body-pid"
    [ "$mode" = worker-fail ]||wait_path "$work/$target"
    if [ "$mode" = cancel ];then
        printf '40000\n' >"$work/time-next";mv "$work/time-next" "$work/time"
    elif [ "$mode" != worker-fail ];then
        for pulse in 1 2 3 4;do
            awk -v count="$pulse_size" 'BEGIN{for(i=1;i<=count;i++)printf "%c",i}' >&7
            printf '%s\n' "$((pulse*20000))" >"$work/time-next";mv "$work/time-next" "$work/time"
            [ "$pulse" -ne 4 ]||break
            spins=0
            until [ "$(cat "$work/rtc-metadata-now")" -ge "$((pulse*20000))" ];do
                kill -0 "$contact";spins=$((spins+1));[ "$spins" -lt 1000 ];sleep .01
            done
            sleep .1
        done
    fi
    spins=0
    while kill -0 "$contact" 2>/dev/null;do spins=$((spins+1));[ "$spins" -lt 1000 ];sleep .01;done
    result=0;wait "$contact"||result=$?;contact=
    if [ "$mode" = cancel ];then [ "$result" -ne 0 ]
    elif [ "$mode" != worker-fail ];then [ "$result" -eq 0 ]&&[ "$(wc -c <"$work/$target")" -eq "$wanted" ]
    else [ "$result" -eq 2 ];fi
    [ -f "$path/release" ]&&[ -f "$work/body-done" ]
    read -r body_pid <"$work/body-pid"
    if kill -0 "$body_pid" 2>/dev/null;then exit 1;fi
    exec 7>&- 8>&-
    printf 'PASS: metadata %s, actual worker retired and FIFO writer released\n' "$mode"
done
