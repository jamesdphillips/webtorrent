. "$ICE_ROOT/browser-pmtu.sh"
. "$ICE_ROOT/browser-wire.sh"
browser_proxy_send() {
	read -r proxy_index < "$root/proxy/controller-out"
	[ ! -f "$root/proxy/out/$proxy_index" ]||return 1
	cat "$1" "$2" > "$root/proxy/out/.next"
	mv "$root/proxy/out/.next" "$root/proxy/out/$proxy_index"
	printf '%s\n' "$(((proxy_index+1)%32))" > "$root/proxy/controller-out"
}
browser_proxy_tick() {
	base=$root/proxy;read -r index < "$base/controller-in"
	[ -f "$base/in/$index" ]||return 0
	udp_dir=$base/received;mkdir -p "$udp_dir"
	mv "$base/in/$index" "$udp_dir/packet"
	printf '%s\n' "$(((index+1)%32))" > "$base/controller-in"
	udp_packet
	first=$(od -An -N1 -tu1 "$udp_dir/body")
	[ "$first" -ge 20 ]&&[ "$first" -le 63 ]||return 0
	endpoint=$(od -An -v -tu1 "$udp_dir/from"|awk -f "$ICE_ROOT/endpoint.awk")
	case $endpoint in 4:7f000001:*:0) ;; *) return 0 ;; esac
	if [ -f "$root/proxy-peer" ];then udp_same_peer "$udp_dir/from" "$root/proxy-peer"||return 0
	else cp "$udp_dir/from" "$root/proxy-peer";fi
	read -r dtls_base < "$root/dtls-base"
	browser_wire_tick
	[ ! -f "$root/restart-data-paused" ]||return 0
	browser_pmtu_wire
	[ -f "$root/dtls-out-first" ]||cp "$udp_dir/body" "$root/dtls-out-first"
	read -r dtls_connection <"$root/dtls-connection"||:
	if [ -n "$dtls_connection" ];then ice_tcp_send "$dtls_connection" "$pmtu_to" "$udp_dir/body"
	else ice_base_send "$dtls_base" "$pmtu_to" "$udp_dir/body";fi
}
