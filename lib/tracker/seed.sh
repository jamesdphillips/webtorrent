seed_tracker_loop() {
	trap - 0
	exec 3>&- 7>&- 8<&-
	sleeper= fetch_child= udp_request=
	trap 'stop_children "$sleeper" "$fetch_child" "$udp_request"' 0
	trap 'exit 143' TERM INT HUP
	: > "$work/seed-ready"
	seed_announce started 30 || :
	while :; do
		sleep "$announce_delay" & sleeper=$!;wait "$sleeper" || exit;sleeper=
		seed_announce '' 30 || :
	done
}
seed_select() {
	[ "$private" = 1 ] || return 1
	printf '%s\n' "$tracker" > "$work/private-tracker-next" && mv "$work/private-tracker-next" "$work/private-tracker" || exit 1
}
seed_announce() {
	announce_delay=0
	announce_list=$work/trackers
	if [ "$private" = 1 ]; then
		if [ -s "$work/private-tracker" ]; then announce_list=$work/private-tracker
		else [ "$1" != stopped ] || return 0
		fi
	fi
	while IFS= read -r tracker; do
		case $tracker in *\?*) separator='&' ;; *) separator='?' ;; esac
		uploaded=$(cat "$work/uploaded")
		case $tracker in
			ws://*|wss://*) continue ;;
			udp://*)
				case $1 in started) event=2 ;; stopped) event=3 ;; completed) event=1 ;; *) event=0 ;; esac
				if udp_tracker "$tracker" "$event" 0 "$uploaded" "$listen_port" "$2" "$work/seed-interval" > /dev/null && [ "$1" != stopped ]; then
					interval=$(cat "$work/seed-interval")
					[ "$interval" -le "$announce_delay" ] || announce_delay=$interval
					seed_select && break
				fi
				continue ;;
		esac
		query="info_hash=$info_query&peer_id=$peer_query&port=$listen_port&uploaded=$uploaded&downloaded=0&left=0&compact=1"
		[ -z "$1" ] || query=$query\&event=$1
		if fetch_file "$tracker$separator$query" 1048576 "$work/seed-announce-$1" "$2" && [ "$1" != stopped ]; then
			od -An -v -tu1 "$work/seed-announce-$1" > "$work/seed-announce-bytes"
			if awk -v interval_file="$work/seed-interval" \
				-f "$LIB_DIR/core/bencode.awk" -f "$LIB_DIR/tracker/response.awk" \
				"$work/seed-announce-bytes" > /dev/null; then
				interval=$(cat "$work/seed-interval")
				[ "$interval" -le "$announce_delay" ] || announce_delay=$interval
				seed_select && break
			fi
		fi
	done < "$announce_list"
	[ "$announce_delay" -gt 0 ] || announce_delay=1800
}
