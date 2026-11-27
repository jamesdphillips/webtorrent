set -eu
cd "$(dirname "$0")/.."
if [ "$#" = 0 ];then
 for mode in plain reader;do "${UDP_CLOSE_SHELL-dash}" "$0" "$mode";done
 exit
fi
LIB_DIR=$PWD/lib
. "${UDP_CLOSE_SOURCE-$LIB_DIR/native/datagram.sh}"
work=$(mktemp -d /private/tmp/webtorrent-udp-close.XXXXXXXX)
udp_pid=;udp_reader=;guard=;armed=no;mode=$1
check_close(){
 [ -f "$work/eof" ]||return 1
 [ ! -f "$work/forced" ]||return 1
 if kill -0 "$socket_pid" 2>/dev/null;then return 1;fi
 if [ -n "$reader_pid" ]&&kill -0 "$reader_pid" 2>/dev/null;then return 1;fi
 if ( : >&7 ) 2>/dev/null;then return 1;fi
 if ( : <&8 ) 2>/dev/null;then return 1;fi
}
clean(){
 result=$?;trap - 0;trap '' HUP INT TERM
 if [ "$result" = 0 ]&&[ "$armed" = yes ];then
  udp_close
  stop_children "$guard";guard=
  check_close||result=1
 fi
 stop_children "$guard"
 [ -z "$udp_pid" ]||kill -KILL "$udp_pid" 2>/dev/null||:
 stop_children "$udp_reader" "$udp_pid"
 exec 7>&- 8<&-
 if [ "$result" = 0 ];then
  printf 'PASS: %s EXIT cleanup retires a TERM-ignoring UDP helper by EOF, stops its reader and closes pipes\n' "$mode"
 fi
 if [ "$result" = 0 ]&&[ "${KEEP_WORK-no}" != yes ];then rm -rf "$work"
 else printf 'UDP close files: %s\n' "$work" >&2;fi
 exit "$result"
}
trap clean 0
trap 'exit 143' HUP INT TERM
mkfifo "$work/in" "$work/out"
exec 7<>"$work/in" 8<>"$work/out"
"${UDP_CLOSE_SHELL-dash}" -c '
 trap "" TERM
 : >"$1/ready"
 while IFS= read -r line;do :;done
 : >"$1/eof"
' socket "$work" <"$work/in" 7>&- 8<&- &udp_pid=$!
socket_pid=$udp_pid;udp_reader=
case $mode in
 plain) ;;
 reader) dd bs=1 count=1 <&8 >"$work/read" 2>/dev/null &udp_reader=$!;;
 *) exit 2;;
esac
reader_pid=$udp_reader
spins=0
until [ -f "$work/ready" ];do spins=$((spins+1));[ "$spins" -lt 500 ];sleep .01;done
(
 trap - 0
 nap=
 trap 'stop_children "$nap"' 0
 trap 'exit 143' HUP INT TERM
 sleep 1 &nap=$!;wait "$nap"||exit
 : >"$work/forced";kill -KILL "$socket_pid" 2>/dev/null||:
) 7>&- 8<&- &guard=$!
armed=yes
exit 0
