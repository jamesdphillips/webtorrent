# A rejected shutdown may race the reactor's direct stats publication.
set -eu
cd "$(dirname "$0")/../.."
LIB_DIR=$PWD/lib
. "$LIB_DIR/core/children.sh"
. "$LIB_DIR/rtc/channel-stream-close.sh"
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-stream-shutdown.XXXXXXXX")
clean(){
 result=$?
 if [ "$result" = 0 ]&&[ "${KEEP_WORK-no}" != yes ];then rm -rf "$work"
 else printf 'Stream shutdown check files: %s\n' "$work" >&2;fi
}
trap clean 0
trap 'exit 143' HUP INT TERM
for mode in empty partial shutdown closed established cookie closed-marker command-error owner-dead;do
 root=$work/$mode;stream=$root/stream
 mkdir -p "$stream" "$root/commands" "$root/responses"
 : >"$stream/shutdown";: >"$stream/input-drained"
 : >"$stream/channel-closed";: >"$stream/remote-eof"
 reader=;sid=0;commands=0
 case $mode in
  empty) : >"$root/channel.stats";;
  partial) printf '1 2 0 0 3 0 SHUTDOWN-SENT\n' >"$root/channel.stats";;
  shutdown) printf '1 2 0 0 3 0 SHUTDOWN-SENT 4\n' >"$root/channel.stats";;
  closed) printf '1 2 0 0 3 0 CLOSED 4\n' >"$root/channel.stats";;
  established) printf '1 2 0 0 3 0 ESTABLISHED 4\n' >"$root/channel.stats";;
  cookie) printf '1 2 0 0 3 0 COOKIE-WAIT 4\n' >"$root/channel.stats";;
  closed-marker) printf '1 2 0 0 3 0 CLOSED 4\n' >"$root/channel.stats";: >"$root/channel.closed";;
  command-error|owner-dead) printf '1 2 0 0 3 0 SHUTDOWN-SENT 4\n' >"$root/channel.stats";;
 esac
 channel_stream_command(){ commands=$((commands+1));[ "$mode" != command-error ]||return 1;return 2; }
 if [ "$mode" = owner-dead ];then
  . "$LIB_DIR/rtc/channel-stream-io.sh"
  broker=99999999;request=0
  if kill -0 "$broker" 2>/dev/null;then exit 1;fi
 fi
 status=0;channel_stream_shutdown_tick||status=$?
 expected=1;mark=no
 case $mode in empty|partial) expected=0;;shutdown|closed) expected=0;mark=yes;;esac
 [ "$status" = "$expected" ]
 case $mark in yes) [ -f "$stream/shutdown-requested" ];;no) [ ! -f "$stream/shutdown-requested" ];;esac
 if [ "$mode" = empty ]||[ "$mode" = partial ];then
  printf '1 2 0 0 3 0 SHUTDOWN-SENT 4\n' >"$root/channel.stats"
  channel_stream_shutdown_tick
  [ -f "$stream/shutdown-requested" ]&&[ "$commands" = 2 ]
  channel_stream_shutdown_tick;[ "$commands" = 2 ]
 fi
 printf 'PASS: rejected shutdown %s preserves progress, rejection and owner guards\n' "$mode"
done
