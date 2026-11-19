dht_resolve() {
	mkdir -p resolve
	printf '%s\n' "$1" | awk -v directory=resolve -f "$LIB_DIR/core/udp-url.awk" || return 1
	"$udp_binary" resolve "$(cat "resolve/host")" "$(cat "resolve/port")" all > resolved & resolver=$!
	while kill -0 "$resolver" 2>/dev/null; do
		kill -0 "$$" 2>/dev/null || exit 0
		sleep .1
	done
	if wait "$resolver"; then
		od -An -v -tx1 resolved | awk -v dir=. -v probe="${2-}" '
		{for(i=1;i<=NF;i++){s=s $i;if(length(s)==56){if(n++<32){print "- x" s >> (dir "/bootstrap");if(probe)print "x" s >> (dir "/probes")};s=""}}}'
	fi
	resolver=
}
dht_persist() {
	[ -n "$cache" ] && [ -s routes ] || return 0
	cache_temp=$(mktemp "$cache.XXXXXXXX") || return 1
	if cat routes > "$cache_temp" && mv "$cache_temp" "$cache"; then return 0; fi
	rm -f "$cache_temp"; return 1
}
# Background job; owns descriptors.
dht_worker() {
	trap - 0
	set -eu
	exec 3>&- 4<&-
	umask 077
	cache=$2;own=$3;target=$4;listen=$5
	[ "${#own}" -eq 41 ] || exit 1
	cd "$1" || exit 1
	udp_pid= udp_reader= resolver=
	shared_root=${7-}
	[ -z "$shared_root" ] || . "$LIB_DIR/dht/shared-worker.sh"
	trap 'stop_children "$resolver"; dht_persist || :; udp_close; : > closed' 0
	trap 'exit 143' HUP INT TERM
	if [ -n "$cache" ] && [ -f "$cache" ]; then cat "$cache" >> bootstrap; fi
	if [ -f urls ]; then
		while IFS= read -r url; do [ -z "$url" ] || dht_resolve "$url" || :; done < urls
	fi
	seed=$(od -An -N4 -tu4 /dev/urandom | tr -d ' \n')
	udp_open socket "${6-0}" || exit 1
	printf '%s\n' "$udp_pid" > native-pid
	od -An -v -tu1 "$udp_dir/local" | awk '{for(i=1;i<=NF;i++)b[++n]=$i}END{print b[3]*256+b[4]}' > port
	mode=tick;: > input
	secret= previous_token= current_token= issued=0
	while :; do
		# $$ is the launcher PID.
		kill -0 "$$" 2>/dev/null || exit 0
		for hint in hint.*; do
			[ -f "$hint" ] || continue
			dht_resolve "$(cat "$hint")" probe || :
			rm -f "$hint"
		done
		now=$(transport_now "$udp_binary") || exit 1
		if [ "$mode" = packet ]; then dht_tokens "$udp_dir/from" "$now" || exit 1; fi
		od -An -v -tu1 input > bytes
		if awk -v dir=. -v own="$own" -v target="$target" -v listen="$listen" \
			-v now="$now" -v mode="$mode" -v seed="$seed" \
			-v current_token="$current_token" -v previous_token="$previous_token" \
			-f "$LIB_DIR/core/bytes.awk" -f "$LIB_DIR/core/bencode.awk" -f "$LIB_DIR/dht/wire.awk" \
			-f "$LIB_DIR/dht/table.awk" -f "$LIB_DIR/dht/packet.awk" -f "$LIB_DIR/dht/step.awk" bytes 2>/dev/null; then
			mv next state
			mv peers-next peers
			mv routes-next routes
			mv probes-next probes
			if [ -s ready-next ]; then mv ready-next ready; fi
			while read -r address message; do
				printf '%s\n' "$address" | dht_unhex > to
				printf '%s\n' "$message" | dht_unhex > send-packet
				udp_send to send-packet || exit 1
			done < send
		fi
		udp_timeout 1000
		if udp_receive; then cp "$udp_dir/packet" input; mode=packet
		else [ "$?" -eq 2 ] || exit 1; : > input; mode=tick
		fi
	done
}
dht_unhex() {
	awk '{for(i=2;i<=length($0);i+=2)printf "%c",(index("0123456789abcdef",substr($0,i,1))-1)*16+index("0123456789abcdef",substr($0,i+1,1))-1}'
}
