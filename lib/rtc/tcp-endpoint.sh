# Read one owned established TCP endpoint; write the native address on stdout.
tcp_socket_endpoint() (
 [ "$#" = 3 ]||exit 1
 case $1 in ''|*[!0-9]*) exit 1;;esac
 tcp_fd=$2
 case $tcp_fd in -) ;;''|*[!0-9]*) exit 1;;esac
 case $3 in local) tcp_side=1;;peer) tcp_side=2;;listen) tcp_side=0;;*) exit 1;;esac
 tcp_state=ESTABLISHED;[ "$tcp_side" != 0 ]||tcp_state=LISTEN
 set -- -nP -a -p "$1" -iTCP "-sTCP:$tcp_state" -Fn
 [ "$tcp_fd" = - ]||set -- "$@" -d "$tcp_fd"
 tcp_names=$(/usr/sbin/lsof "$@" 2>/dev/null)||exit 1
 printf '%s\n' "$tcp_names"|awk -v side="$tcp_side" '
 /^n/{
  if(++n!=1)exit 1
  text=substr($0,2)
  if(side){if(split(text,pair,"->")!=2)exit 1;text=pair[side]}
  if(!match(text,/:[0-9]+$/))exit 1
  host=substr(text,1,RSTART-1);port=substr(text,RSTART+1)
  sub(/^\[/,"",host);sub(/\]$/,"",host)
  if(host~/^::ffff:[0-9.]+$/)sub(/^::ffff:/,"",host)
 }
 END{if(n!=1||host==""||port<1||port>65535)exit 1;print host,port}
 '|{
  read -r tcp_host tcp_port||exit 1
  "$udp_binary" resolve "$tcp_host" "$tcp_port"
 }
)
