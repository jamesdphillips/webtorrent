browser_dtls_in() {
 [ ! -f "$root/media-pending" ]||return 0
 browser_identity_receive "$1"||return 0
	[ -f "$root/proxy-peer" ]||return 0
	ice_event path-valid "$(transport_now "$udp_binary")" "$1" "$source_endpoint" "${tcp_connection:--}"||return 1
	[ "$event" = VALID ]||return 0
	first=$(od -An -N1 -tu1 "$udp_dir/body"|awk 'NF{print $1;exit}')
	[ "$first" -ge 20 ]&&[ "$first" -le 63 ]||return 0
	[ -f "$root/dtls-in-first" ]||cp "$udp_dir/body" "$root/dtls-in-first"
	browser_proxy_send "$root/proxy-peer" "$udp_dir/body"
}
browser_dtls_update() {
	read -r dtls_connection <"$root/dtls-connection"||:
	read -r dtls_base < "$root/dtls-base"
	ice_route "$2" "$root/dtls-next"
	if [ "$1" != "$dtls_base" ]||[ "${3-}" != "$dtls_connection" ]||! cmp -s "$root/dtls-next" "$root/dtls-remote";then
		mv "$root/dtls-next" "$root/dtls-remote"
		browser_pmtu_route "$1" "$route_host" "$2" "${3-}"
		printf '%s\n' "$1" > "$root/dtls-base"
		printf '%s\n' "${3-}" >"$root/dtls-connection"
		printf '%s %s\n' "$1" "$2" >> "$root/path-updates"
	else rm "$root/dtls-next";[ ! -f "$root/restart-data-paused" ]||browser_pmtu_route "$1" "$route_host" "$2" "${3-}";fi
}
