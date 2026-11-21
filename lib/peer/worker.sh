seed_peer_exec() {
	set -eu
	case $# in 1|2|3) ;;*) exit 1;;esac
	seed_root=$1
	peer_dial=tcp;peer_address=;expected_id=-
	case $# in
		2) peer_dial=utp;peer_address=$2 ;;
		3) [ "$2" = stream ] || exit 1
		   expected_id=$3;case $expected_id in *[!0-9a-f]*) exit 1;;esac
		   [ "${#expected_id}" -eq 40 ] || exit 1;peer_dial=stream ;;
	esac
	pex_root=$1;pex_fixed_port=
	work=$seed_root/peers/$$
	umask 077
	mkdir "$work"
	if [ "$#" -eq 2 ];then
		: > "$seed_root/utp-peers/$$"
	fi
	printf '0\n' > "$work/uploaded"
	. "$LIB_DIR/dht/client.sh"
	. "$LIB_DIR/peer/wire.sh"
	. "$LIB_DIR/peer/hello.sh"
	. "$LIB_DIR/peer/metadata.sh"
	. "$LIB_DIR/peer/metadata-seed.sh"
	. "$LIB_DIR/peer/seed.sh"
	. "$LIB_DIR/pex/forward.sh"
	read_child=;peer_timer=;net=$$;upload_total=0;pex_due=0;pex_scan=0;peer_poll=yes
	: > "$work/pex-sent"
	trap 'trap "" USR1;stop_children "$peer_timer" "$read_child";rm -f "$work/contact"' 0
	trap 'exit 143' INT HUP TERM
	trap ':' USR1
	for file in info info-sha peer-id payload;do ln "$seed_root/$file" "$work/$file";done
	[ ! -f "$seed_root/map" ] || ln "$seed_root/map" "$work/map"
	piece_length=$(cat "$seed_root/piece-length")
	num_pieces=$(wc -l < "$seed_root/hashes")
	total=$(cat "$seed_root/total")
	private=$(cat "$seed_root/private")
	dht=$seed_root/dht
	dht_port() {
		[ "$private" != 1 ] && [ -s "$seed_root/dht-pid" ] || return 1
		dht_pid=$(cat "$seed_root/dht-pid")
		kill -0 "$dht_pid" 2>/dev/null || return 1
		cat "$dht/port" 2>/dev/null
	}
	peer_clock=$seed_root/now
	exec 3>&1 4<&0
	pex_timer "$$" & peer_timer=$!
	if peer_read 68 "$work/handshake"; then seed_exchange || :;fi
}
