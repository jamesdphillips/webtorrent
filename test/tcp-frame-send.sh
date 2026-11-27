set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib;ICE_ROOT=$LIB_DIR/rtc;LC_ALL=C;export LC_ALL
. "$LIB_DIR/native/datagram.sh"
. "$LIB_DIR/core/frame.sh"
. "$ICE_ROOT/stream-write.sh"
. "$ICE_ROOT/tcp-frame-send.sh"
work=$(mktemp -d /private/tmp/webtorrent-tcp-send.XXXXXXXX)
trap 'rm -rf "$work"' 0
turn_stream=$work;mkdir "$work/tx" "$work/read"
address() {
    awk -v f="$1" -v port="$2" 'BEGIN{
        b[1]=(f==2?16:28);b[2]=f;b[3]=35;b[4]=port
        if(f==2){b[5]=127;b[8]=1}else b[24]=1
        for(i=1;i<=28;i++)printf "%c",b[i]
    }'
}
for family in 2 30;do
    address "$family" 40 >"$work/server";cp "$work/server" "$work/peer"
    address "$family" 41 >"$work/other"
    for encoding in native packet;do
    for length in 0 1 20 255 256 4094 4095 4096 65535;do
        awk -v n="$length" 'BEGIN{for(i=0;i<n;i++)printf "%c",i%256}' >"$work/body"
        case $length in
            0) printf '\000\000';;1) printf '\000\001';;20) printf '\000\024';;
            255) printf '\000\377';;256) printf '\001\000';;
            4094) printf '\017\376';;4095) printf '\017\377';;
            4096) printf '\020\000';;65535) printf '\377\377';;
        esac >"$work/expected"
        cat "$work/body" >>"$work/expected"
        exec 7>"$work/ipc";tcp_frame_send "$work/peer" "$work/body" "$encoding";exec 7>&-
        if [ "$encoding" = native ];then
        : >"$work/actual";blocks=0
        while :;do
            code=0;frame_read "$work/read"||code=$?
            [ "$code" != 1 ]||break
            [ "$code" = 0 ];blocks=$((blocks+1));cat "$work/read/payload" >>"$work/actual"
        done <"$work/ipc"
        [ "$blocks" = "$(((length+2+4095)/4096))" ]
        else cp "$work/ipc" "$work/actual";fi
        cmp "$work/expected" "$work/actual"
        exec 7>"$work/rejected"
        if tcp_frame_send "$work/other" "$work/body" "$encoding";then exit 1;fi
        exec 7>&-;[ ! -s "$work/rejected" ]
    done
    dd if=/dev/zero of="$work/large" bs=65536 count=1 2>/dev/null
    exec 7>"$work/rejected"
    if tcp_frame_send "$work/peer" "$work/large" "$encoding";then exit 1;fi
    exec 7>&-;[ ! -s "$work/rejected" ]
done
done
exec 7>"$work/rejected"
if tcp_frame_send "$work/peer" "$work/body" invalid;then exit 1;fi
exec 7>&-;[ ! -s "$work/rejected" ]
printf 'PASS: native/packet TCP send vectors, null/max frames, IPC boundaries and wrong-peer/oversize rejection across both address families\n'
