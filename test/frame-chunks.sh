set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib;export LIB_DIR
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-frame-chunks.XXXXXXXX")
trap 'rm -rf "$work"' 0
trap 'exit 143' HUP INT TERM
mkdir "$work/tx"
for size in 0 1 4095 4096 4097 65536 65552 65553 131073;do
 awk -v n="$size" 'BEGIN{for(i=0;i<n;i++)printf "%c",(i*17+255)%256}' >"$work/payload"
 awk -v n="$size" 'BEGIN{
  for(at=0;at<n;at+=4096){
   count=n-at;if(count>4096)count=4096
   v=count;for(j=0;j<4;j++){printf "%c",v%256;v=int(v/256)}
   for(j=0;j<count;j++)printf "%c",((at+j)*17+255)%256
  }
 }' >"$work/expected"
 for runner in dash /bin/sh;do
  for mode in rtc ws;do
   expected=0
   if [ "$size" = 0 ];then expected=1;[ "$mode" != ws ]||expected=2
   elif [ "$mode" = rtc ]&&[ "$size" -gt 65552 ];then expected=1;fi
   result=0
   "$runner" -c '
    set -eu
    . "$LIB_DIR/core/frame.sh"
    . "$LIB_DIR/rtc/stream-write.sh"
    . "$LIB_DIR/ws/live-session.sh"
    work=$1
    if [ "$2" = rtc ];then stream_write "$work" "$work/payload";else wss_send;fi
   ' frame-case "$work" "$mode" 7>"$work/actual"||result=$?
   [ "$result" = "$expected" ]
   if [ "$expected" = 0 ];then cmp "$work/expected" "$work/actual"
   else [ ! -s "$work/actual" ];fi
  done
 done
done
printf 'PASS: both-shell RTC/WSS binary frame boundaries, exact chunk bytes, empty/oversize statuses\n'
