peer_fetch_close() {
	trap '' INT HUP TERM USR1
	stop_children "$peer_timer"
	peer_disconnect
	stop_children "$watcher"
	rm -f "$work/contact"
}
peer_fetch_exec() {
	set -eu
	pool_root=$1;work=$1/downloads/$2;host=$3;port=$4;expected_id=$5;resume=$6;state=$7
	peer_transport=${8-auto}
	peer_stream_owner=${9-}
	. "$LIB_DIR/dht/client.sh"
	. "$LIB_DIR/peer/hello.sh"
	read_child=;net=;watcher=;peer_timer=;peer_poll=yes
	pex_root=$pool_root;pex_fixed_port=$port;pex_due=0;pex_scan=0;pex_listen=0
	: > "$work/pex-sent"
	trap peer_fetch_close 0
	trap 'exit 143' INT HUP TERM
	trap ':' USR1
	launcher=$(ps -o ppid= -p "$$" | tr -d '[:space:]')
	[ "$launcher" -gt 1 ] || exit 1
	while [ ! -f "$work/launched" ];do
		[ -d "$work" ] && kill -0 "$launcher" 2>/dev/null || exit 1
		sleep .01
	done
	watch_parent "$launcher" "$$" & watcher=$!
	. "$LIB_DIR/peer/wire.sh"
	. "$LIB_DIR/peer/transfer.sh"
	. "$LIB_DIR/peer/hashes.sh"
	seed_root=$pool_root
	. "$LIB_DIR/pex/forward.sh"
	for file in info-sha peer-id;do ln "$pool_root/$file" "$work/$file";done
	[ ! -f "$pool_root/map" ] || ln "$pool_root/map" "$work/map"
	piece_length=$(cat "$pool_root/piece-length")
	num_pieces=$(wc -l < "$pool_root/hashes")
	total=$(cat "$pool_root/total")
	private=$(cat "$pool_root/private")
	piece_store=$pool_root/pieces
	peer_clock=$pool_root/now
	dht=$pool_root/dht;dht_pid=$(cat "$pool_root/dht-pid")
	if [ "$resume" = yes ];then . "$LIB_DIR/resume/store.sh";resume_open "$state" || exit 1;fi
	pex_timer "$$" & peer_timer=$!
	peer_transfer
}
