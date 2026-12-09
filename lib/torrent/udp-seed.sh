. "$LIB_DIR/native/datagram.sh"
. "$LIB_DIR/core/clock.sh"
if [ -r "$LIB_DIR/utp/listener.sh" ];then . "$LIB_DIR/utp/listener.sh"
else utp_pool_open(){ :; };utp_pool_poll(){ :; };utp_pool_close(){ :; };utp_pool_packet(){ return 1; };fi
if [ -r "$LIB_DIR/dht/shared.sh" ];then . "$LIB_DIR/dht/shared.sh"
else dht_shared_open(){ :; };dht_shared_in(){ :; };dht_shared_out(){ :; };fi
utp_pool_application() {
	exec /bin/sh -c '. "$LIB_DIR/peer/worker.sh";seed_peer_exec "$@"' seed-peer "$SEED_ROOT" "$utp_root/to"
}
seed_udp_open() {
	udp_binary=$binary;udp_pid=;udp_reader=;seed_udp_guard=;utp_retired=0
	[ -r "$LIB_DIR/utp/listener.sh" ]||[ -r "$LIB_DIR/dht/shared.sh" ]||return 0
	mkdir "$root/utp-peers"
	udp_open "$root/udp-socket" "$listen_port"||return 1
	(exec 3>&- 7>&- 8<&-;watch_parent "$$" "$udp_pid") & seed_udp_guard=$!
	dht_shared_open "$root/dht-shared"||return 1
	utp_pool_open "$root/utp"
}
seed_udp_collect() {
	for udp_record in "$root"/utp-peers/*;do
		[ -f "$udp_record" ]||continue
		udp_worker=${udp_record##*/}
		kill -0 "$udp_worker" 2>/dev/null&&continue
		if [ -f "$root/peers/$udp_worker/uploaded" ];then
			IFS= read -r udp_uploaded < "$root/peers/$udp_worker/uploaded"
			utp_retired=$((utp_retired+udp_uploaded))
		fi
		rm -rf "$root/peers/$udp_worker"
		rm "$udp_record"
	done
}
seed_udp_step() {
	[ -n "$udp_pid" ]||{ sleep .025;return; }
	seed_udp_collect
	dht_shared_out||return 1
	utp_pool_poll
	seed_udp_batch=0;seed_udp_delay=25
	while [ "$seed_udp_batch" -lt 16 ];do
		udp_timeout "$seed_udp_delay"
		seed_udp_status=0;udp_receive||seed_udp_status=$?
		if [ "$seed_udp_status" -eq 2 ];then break;fi
		[ "$seed_udp_status" -eq 0 ]||return 1
		utp_pool_packet||dht_shared_in||return 1
		seed_udp_batch=$((seed_udp_batch+1));seed_udp_delay=0
	done
}
seed_udp_close() {
	[ -n "$udp_pid" ]||return 0
	stop_children "$seed_udp_guard"
	[ ! -d "$root/utp" ]||utp_pool_close
	udp_close
	seed_udp_collect
}
