. "$SRC_DIR/udp-tracker.sh"
percent_bytes() {
	od -An -v -tu1 "$1" | awk '{ for (i=1;i<=NF;i++) printf "%%%02X",$i }'
}
tracker_identity() {
	if [ ! -f "$work/info-sha" ]; then
		openssl dgst -sha1 -binary "$work/info" > "$work/info-sha" || return 1
	fi
	if [ ! -f "$work/peer-id" ]; then openssl rand 20 > "$work/peer-id" || return 1; fi
	info_query=$(percent_bytes "$work/info-sha")
	peer_query=$(percent_bytes "$work/peer-id")
	total=$(cat "$work/total")
	private=$(cat "$work/private" 2>/dev/null || printf 0)
}
tracker_peers() {
	tracker_identity || return 1
	: > "$work/peers"
	if [ "$private" = 0 ] && [ -f "$work/magnet-peers" ]; then cat "$work/magnet-peers" >> "$work/peers" || return 1; fi
	while IFS= read -r tracker; do
		case $tracker in
			udp://*)
				if udp_tracker "$tracker" 2 "$total" 0 6881 30 "$work/tracker-interval" > "$work/tracker-peers"; then
					cat "$work/tracker-peers" >> "$work/peers"
					[ "$private" != 1 ] || return 0
				fi
				continue ;;
		esac
		case $tracker in *\?*) separator='&' ;; *) separator='?' ;; esac
		query="info_hash=$info_query&peer_id=$peer_query&port=6881&uploaded=0&downloaded=0&left=$total&compact=1&event=started"
		if fetch_file "$tracker$separator$query" 1048576 "$work/announce" 30; then
			od -An -v -tu1 "$work/announce" > "$work/announce-bytes" || continue
			if awk -f "$SRC_DIR/../lib/utf8.awk" -f "$SRC_DIR/../lib/bencode.awk" \
				-f "$SRC_DIR/../lib/bencode-json.awk" -f "$SRC_DIR/tracker-response.awk" \
				"$work/announce-bytes" > "$work/tracker-peers"; then
				cat "$work/tracker-peers" >> "$work/peers"
				[ "$private" != 1 ] || return 0
			fi
		fi
	done < "$work/trackers"
	[ -s "$work/peers" ]
}
