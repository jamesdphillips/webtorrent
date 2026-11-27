set -eu
cd "$(dirname "$0")/.."
ICE_ROOT=$PWD/lib/rtc;LC_ALL=C;export LC_ALL
work=$(mktemp -d /tmp/webtorrent-tcp-frame-codec.XXXXXXXX)
trap 'rm -rf "$work"' 0
mkdir "$work/good"
awk 'BEGIN{
    print "time 1000\n0\ntime 1001\n20"
    for(i=0;i<20;i++)printf "%d%s",i,(i%7==6?"\n":" ")
    print "\n0 0\ntime 1002\n255\n255"
    for(i=0;i<65535;i++)printf "%d%s",(i?i%256:23),(i%23==22?"\n":" ")
    print "\n0 1 23\n0 0\nend"
}' >"$work/bytes"
awk -v directory="$work/good" -f "$ICE_ROOT/tcp-frame.awk" "$work/bytes"
awk 'BEGIN{for(i=0;i<20;i++)printf "%c",i}' >"$work/control"
awk 'BEGIN{for(i=0;i<65535;i++)printf "%c",(i?i%256:23)}' >"$work/data"
printf '\027' >"$work/one"
cmp "$work/control" "$work/good/control0.body"
cmp "$work/data" "$work/good/data0.body";cmp "$work/one" "$work/good/data1.body"
[ "$(cat "$work/good/control0.ready")" = 1001 ]
[ ! -f "$work/good/control1.ready" ] && [ ! -f "$work/good/data2.ready" ]
for bad in prefix payload byte negative after-end backwards time missing-end;do
    mkdir "$work/$bad"
    { printf 'time 1000\n';case $bad in
        prefix) printf '0\nend\n';;
        payload) printf '0 2 23\nend\n';;
        byte) printf '256\nend\n';;
        negative) printf '%s\n' -1 end;;
        after-end) printf 'end\n0 0\n';;
        backwards) printf 'time 999\nend\n';;
        time) printf 'time 9007199254740992\nend\n';;
        missing-end) printf '0 0\n';;
    esac; } >"$work/invalid"
    if awk -v directory="$work/$bad" -f "$ICE_ROOT/tcp-frame.awk" "$work/invalid";then exit 1;fi
    [ -f "$work/$bad/failed" ]
done
for byte in 0 23;do
    mkdir "$work/full$byte"
    awk -v byte="$byte" 'BEGIN{print "time 1000";for(i=0;i<33;i++)print "0 1",byte;print "end"}' >"$work/full"
    code=0;awk -v directory="$work/full$byte" -f "$ICE_ROOT/tcp-frame.awk" "$work/full" || code=$?
    if [ "$byte" = 0 ];then [ "$code" != 0 ] && [ -f "$work/full$byte/failed" ]
    else [ "$code" = 0 ] && [ "$(cat "$work/full$byte/dropped")" = 1 ];fi
done
printf 'PASS: TCP packet lengths, null/max frames, split/coalesced input, queue bounds and malformed EOF\n'
