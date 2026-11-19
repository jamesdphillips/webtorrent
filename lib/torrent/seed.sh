seed_snapshot() {
	name=$(cat "$work/name")
	multi=$(cat "$work/multi")
	tab=$(printf '\t')
	: > "$work/payload"
	while IFS="$tab" read -r index size path suffix; do
		if [ "$multi" = yes ]; then relative=$name/$path; else relative=$name; fi
		check=$out; rest=$relative
		while :; do
			check=$check/${rest%%/*}
			[ ! -L "$check" ] || fail 'seed data must not use symbolic links'
			case $rest in */*) rest=${rest#*/} ;; *) break ;; esac
		done
		[ -f "$check" ] && [ "$(wc -c < "$check")" -eq "$size" ] || fail "missing or wrong-length seed file: $relative"
		cat "$check" >> "$work/payload" || exit 1
	done < "$work/files"
	verify_pieces || fail 'seed files failed torrent piece checks'
}
seed_close() {
	trap '' INT HUP TERM
	stop_children "${read_child-}" "$net" "$ticker"
	if [ -f "$work/workers" ]; then
		for worker in $(cat "$work/workers");do seed_group_stop "$worker";done
	fi
	if [ -s "$work/ticker-pid" ]; then stop_children "$(cat "$work/ticker-pid")";fi
	dht_stop
	[ ! -f "$work/seed-ready" ] || seed_announce stopped 3 || :
	work_close
}
torrent_seed() {
	seed_snapshot
	. "$LIB_DIR/tracker/client.sh"
	. "$LIB_DIR/tracker/seed.sh"
	. "$LIB_DIR/peer/seed.sh"
	. "$LIB_DIR/peer/wire.sh"
	. "$LIB_DIR/peer/hello.sh"
	. "$LIB_DIR/peer/metadata.sh"
	. "$LIB_DIR/peer/metadata-seed.sh"
	. "$LIB_DIR/peer/jobs.sh"
	. "$LIB_DIR/native/build-datagram.sh"
	tracker_identity || exit 1
	piece_length=$(cat "$work/piece-length")
	num_pieces=$(wc -l < "$work/hashes")
	[ "$piece_length" -le 4294967295 ] && [ "$num_pieces" -le 4294967295 ] || fail 'torrent exceeds peer wire limits'
	net= ticker= read_child=
	upload_total=0
	printf '0\n' > "$work/uploaded"
	trap seed_close 0
	trap '' PIPE
	udp_binary=$work/udp-pipe
	[ -x "$udp_binary" ] || build_datagram "$udp_binary" || fail 'cannot build socket helper'
	SEED_ROOT=$work
	export LIB_DIR SEED_ROOT
	printf '%s\n' "$listen_port" > "$work/listen-port"
	"$udp_binary" listen "$listen_port" /bin/sh -c '. "$LIB_DIR/torrent/accept.sh";seed_accept_exec "$SEED_ROOT"' & net=$!
	while [ ! -f "$work/tcp-ready" ]; do
		kill -0 "$net" 2>/dev/null || fail 'cannot listen on seed port'
		sleep .1
	done
	dht_start "$listen_port" "$work/dht-shared" || :
	printf '%s\n' "$dht_pid" > "$work/dht-pid"
	: > "$work/announce-ready"
	while [ ! -f "$work/seed-ready" ]; do
		kill -0 "$net" 2>/dev/null || fail 'seed tracker worker failed'
		sleep 1
	done
	printf 'webtorrent: verified %s; seeding TCP/uTP port %s (Ctrl-C to stop)\n' "$name" "$listen_port" >&2
	wait "$net" || :
	fail 'seed listener stopped'
}
