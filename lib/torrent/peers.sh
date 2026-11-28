peer_download() {
	. "$LIB_DIR/peer/pool.sh"
	. "$LIB_DIR/tracker/client.sh"
	. "$LIB_DIR/peer/hello.sh"
	tracker_peers||:
	piece_length=$(cat "$work/piece-length")
	num_pieces=$(wc -l < "$work/hashes")
	[ "$piece_length" -le 4294967295 ]&&[ "$num_pieces" -le 4294967295 ]||return 1
	mkdir -p "$work/pieces"||return 1
	[ -x "$work/udp-pipe" ]||build_datagram "$work/udp-pipe"||return 1
	if [ -r "$LIB_DIR/rtc/pool.sh" ];then . "$LIB_DIR/rtc/pool.sh"
	else rtc_pool_open(){ :; };rtc_pool_close(){ :; };fi
	rtc_pool_open||return 1
	rm -f "$work/dht-seen" "$work/pex-seen"
	while :; do
		printf '%s\n' "${dht_pid-}" > "$work/dht-pid"
		if peer_pool_run;then
			index=0; : > "$work/payload"
			while [ "$index" -lt "$num_pieces" ]&&[ -f "$work/pieces/$index" ]; do
				cat "$work/pieces/$index" >> "$work/payload"||return 1
				index=$((index+1))
			done
			if [ "$index" -eq "$num_pieces" ]&&verify_pieces; then
				rm -rf "$work/pieces"
				rtc_pool_close
				return 0
			fi
		fi
		pex_next||dht_peers||break
	done
	rtc_pool_close
	return 1
}
peer_pool_launch() {
	printf 'webtorrent: contacting peer %s:%s\n' "$host" "$port" >&2
	LIB_DIR=$LIB_DIR /bin/sh -c '. "$LIB_DIR/peer/fetch.sh";peer_fetch_exec "$@"' peer-fetch \
		"$work" "$1" "$host" "$port" "$expected_id" "$resume" "$state" "$peer_transport" 5<&- & pool_pid=$!
}
