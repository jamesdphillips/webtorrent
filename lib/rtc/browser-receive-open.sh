. "$ICE_ROOT/browser-receive.sh"
udp_dir=$root/received;mkdir "$udp_dir"
. "$ICE_ROOT/nomination-buffer.sh"
nomination_buffer_open
case ${BROWSER_REVERSE_RECEIVE-no} in
	yes) sort -k1,1nr "$root/bases" > "$root/receive-bases" ;;
	no) cp "$root/bases" "$root/receive-bases" ;;
	*) exit 1 ;;
esac
browser_receive_tick() {
 tcp_connection=;tcp_receive_base=
 while read -r id local_endpoint ignored ignored;do browser_receive_base||return 1;done <"$root/receive-bases"
 browser_tcp_poll
}
browser_early_tick() {
 [ ! -f "$root/stop" ]&&[ ! -f "$root/release" ]||return 1
 for child in $agent $jobs;do kill -0 "$child"||return 1;done
 browser_receive_tick
}
