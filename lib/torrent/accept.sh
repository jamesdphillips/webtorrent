if [ -r "$LIB_DIR/rtc/seed-rtc.sh" ];then . "$LIB_DIR/rtc/seed-rtc.sh"
else seed_rtc_open(){ :; };seed_rtc_close(){ :; };fi
seed_accept_publish() {
	rtc_uploaded=0
	if [ -s "$root/rtc-uploaded" ];then IFS= read -r rtc_uploaded <"$root/rtc-uploaded"||return 1;fi
	sum=$((retired+utp_retired+rtc_uploaded))
	: > "$root/pex-live-next"
	for contact in "$root"/peers/*/contact; do
		[ ! -s "$contact" ]||cat "$contact" >> "$root/pex-live-next" 2>/dev/null||:
	done
	mv "$root/pex-live-next" "$root/pex-live"
	for counter in "$root"/peers/*/uploaded; do
		[ -f "$counter" ]||continue
		IFS= read -r value < "$counter"
		sum=$((sum+value))
	done
	printf '%s\n' "$sum" > "$root/uploaded-next"&&mv "$root/uploaded-next" "$root/uploaded"
}
seed_accept_close() {
	stop_children "$sleeper" "$ticker"
	seed_rtc_close
	seed_udp_close
	for worker in $workers; do seed_group_stop "$worker";done
	seed_accept_publish||:
	rm -f "$root/workers" "$root/ticker-pid"
}
seed_accept_exec() {
	set -eu
	root=$1;work=$1;workers=;sleeper=;ticker=;retired=0;stopping=no
	. "$LIB_DIR/peer/jobs.sh"
	. "$LIB_DIR/core/http.sh"
	. "$LIB_DIR/tracker/client.sh"
	. "$LIB_DIR/tracker/seed.sh"
	. "$LIB_DIR/torrent/udp-seed.sh"
	seed_udp_guard=;utp_retired=0;udp_pid=;udp_reader=;rtc_seed_pid=
	trap seed_accept_close 0
	trap 'stopping=yes' INT TERM HUP
	launcher=$(ps -o ppid= -p "$$"|tr -d '[:space:]')
	[ "$launcher" -gt 1 ]||exit 1
	binary=$root/udp-pipe
	listen_port=$(cat "$root/listen-port")
	tracker_identity
	mkdir "$root/peers"
	: > "$root/pex-live"
	seed_udp_open||exit 1
	seed_rtc_open
	while [ "$stopping" = no ]&&kill -0 "$launcher" 2>/dev/null; do
		now=$(transport_now "$binary") || exit 1
		printf '%s\n' "$now" > "$root/now-next";mv "$root/now-next" "$root/now"
		alive=;count=0
		for worker in $workers; do
			if [ -f "$root/peers/$worker/activity" ]; then
				IFS= read -r activity < "$root/peers/$worker/activity"
				if [ "$((now-activity))" -ge 120000 ]; then seed_group_stop "$worker";fi
			fi
			if kill -0 "$worker" 2>/dev/null; then alive="$alive $worker";count=$((count+1))
			else
				seed_group_stop "$worker"
				if [ -f "$root/peers/$worker/uploaded" ]; then
					IFS= read -r value < "$root/peers/$worker/uploaded"
					retired=$((retired+value))
				fi
				rm -rf "$root/peers/$worker"
			fi
		done
		workers=$alive
		while [ "$count" -lt 16 ]&&[ "$stopping" = no ]; do
			"$binary" accept /bin/sh -c '. "$LIB_DIR/peer/worker.sh";seed_peer_exec "$SEED_ROOT"' 7>&- 8<&- &
			workers="$workers $!";count=$((count+1))
		done
		printf '%s\n' "$workers" > "$root/workers-next";mv "$root/workers-next" "$root/workers"
		seed_accept_publish
		printf '%s\n' "$$" > "$root/tcp-ready"
		if [ -z "$ticker" ]&&[ -f "$root/announce-ready" ]; then
			seed_tracker_loop & ticker=$!
			printf '%s\n' "$ticker" > "$root/ticker-pid"
		fi
		[ -z "$ticker" ]||kill -0 "$ticker" 2>/dev/null||exit 1
		seed_udp_step||exit 1
		if [ -n "$rtc_seed_pid" ]&&! kill -0 "$rtc_seed_pid" 2>/dev/null;then
			wait "$rtc_seed_pid" 2>/dev/null||:;rtc_seed_pid=
		fi
	done
}
