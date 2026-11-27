. "$ICE_ROOT/browser-tcp-check.sh"
. "$ICE_ROOT/browser-tcp-poll.sh"
browser_tcp_open() {
 mkdir "$root/tcp" "$root/tcp-meta" "$root/tcp-owned"||return 1
 tcp_serial=0;tcp_jobs=
}
browser_tcp_clean() {
 stop_children ${tcp_jobs-}
}
browser_tcp_register() {
 tcp_serial=$((tcp_serial+1));tcp_send_serial=$tcp_serial
 tcp_meta=$root/tcp-meta/$tcp_serial
 mkdir "$tcp_meta"||return 1
 ln -s "$tcp_directory" "$root/tcp/$tcp_serial"||return 1
 printf '%s %s %s\n' "$tcp_local_role" "$tcp_logical" "$tcp_peer" >"$tcp_meta/route"
 ice_event tcp-open "$tcp_serial" "$tcp_local_role" "$tcp_logical" "$tcp_peer"||return 1
 if [ "$event" != TCP-OPEN ];then
  rm "$root/tcp/$tcp_serial"||return 1
  rm -rf "$tcp_meta"
  printf 'rejected\n' >"$tcp_directory/registry"
  : >"$tcp_directory/stop"
  return 2
 fi
 : >"$tcp_meta/open"
 printf '%s\n' "$tcp_serial" >"$tcp_directory/registry"
}
browser_tcp_ready() {
 tcp_meta=$root/tcp-meta/$1;tcp_directory=$root/tcp/$1
 [ ! -f "$tcp_meta/ready" ]||return 0
 read -r tcp_source <"$tcp_directory/local.endpoint"||return 1
 ice_event tcp-ready "$1" "$tcp_source"||return 1
 [ "$event" = TCP-READY ]||return 1
 : >"$tcp_meta/ready"
}
browser_tcp_endpoints() {
 for tcp_side in local peer;do
  od -An -v -tu1 "$tcp_directory/$tcp_side.address"|awk -f "$ICE_ROOT/endpoint.awk" >"$tcp_directory/$tcp_side.endpoint"||return 1
 done
}
ice_tcp_send() {
 case $1 in ''|*[!0-9]*) return 1;;esac
 [ -f "$root/tcp-meta/$1/ready" ]&&[ ! -f "$root/tcp-meta/$1/lost" ]||return 1
 ice_queue_send "$root/tcp/$1" "$2" "$3"
}
