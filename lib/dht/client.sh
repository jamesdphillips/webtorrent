. "$LIB_DIR/native/datagram.sh"
. "$LIB_DIR/core/clock.sh"
. "$LIB_DIR/dht/token.sh"
. "$LIB_DIR/dht/worker.sh"
dht_stop() {
	[ -z "${dht_pid-}" ] || { kill "$dht_pid" 2>/dev/null || :; wait "$dht_pid" 2>/dev/null || :; }
	dht_pid=
}
dht_start() {
	[ "$dht_enabled" = yes ] && [ "${private-0}" != 1 ] || return 1
	if [ -n "${dht_pid-}" ] && [ "$dht_listening" = "$1" ] && kill -0 "$dht_pid" 2>/dev/null; then return 0; fi
	dht_stop
	dht=$work/dht
	rm -rf "$dht"
	mkdir "$dht" || return 1
	if [ -n "$dht_nodes" ]; then printf '%s\n' "$dht_nodes" > "$dht/urls"
	elif [ -s "$work/nodes" ]; then cp "$work/nodes" "$dht/urls"
	else printf '%s\n' udp://dht.transmissionbt.com:6881 udp://router.bittorrent.com:6881 udp://dht.libtorrent.org:25401 > "$dht/urls"
	fi
	: > "$dht/bootstrap"
	(umask 077; mkdir -p "$state") || return 1
	udp_binary=$work/udp-pipe
	[ -x "$udp_binary" ] || build_datagram "$udp_binary" || return 1
	dht_hash=x$(od -An -v -tx1 "$work/info-sha" | tr -d ' \n')
	[ "${#dht_hash}" -eq 41 ] || return 1
	dht_worker "$dht" "$state/dht-routes" "x$(openssl rand -hex 20)" "$dht_hash" "$1" 0 "${2-}" & dht_pid=$!
	dht_listening=$1
	dht_deadline=$(transport_now "$udp_binary") || return 1
	dht_deadline=$((dht_deadline+60000))
}
dht_peers() {
	dht_start 0 || return 1
	[ -f "$work/dht-seen" ] || : > "$work/dht-seen"
	while :; do
		if [ -f "$dht/peers" ]; then
			awk 'FILENAME==ARGV[1]{old[$0]=1;next}!old[$0]' "$work/dht-seen" "$dht/peers" > "$work/dht-new"
			if [ -s "$work/dht-new" ]; then
				cat "$work/dht-new" >> "$work/dht-seen"
				mv "$work/dht-new" "$work/peers"
				return 0
			fi
		fi
		[ ! -f "$dht/ready" ] && kill -0 "$dht_pid" 2>/dev/null || return 1
		[ "$(transport_now "$udp_binary")" -lt "$dht_deadline" ] || return 1
		sleep .1
	done
}
dht_port() {
	[ "${private-0}" != 1 ] && [ -n "${dht_pid-}" ] && kill -0 "$dht_pid" 2>/dev/null || return 1
	cat "$dht/port" 2>/dev/null
}
dht_hint() {
	[ "${local_dht-0}" -gt 0 ] && [ "${dht_hinted-no}" = no ] && [ "$1" -gt 0 ] || return 0
	if [ "${peer_dial-tcp}" = utp ];then
		remote=$(od -An -v -tu1 "${peer_address:-$work/utp/socket/to}" | awk -v format=host -f "$LIB_DIR/pex/contact.awk") || return 0
	else
	remote=$(/usr/sbin/lsof -nP -a -p "$net" -iTCP -Fn 2>/dev/null | awk '/^n.*->/{
		sub(/^.*->/,"");if(substr($0,1,1)=="["){sub(/^\[/,"");sub(/\]:[0-9]+$/,"")}else sub(/:[0-9]+$/,"")
		gsub(/%/,"%25");if(index($0,":"))print "[" $0 "]";else print;exit}')
	fi
	[ -n "$remote" ] || return 0
	hint=$(mktemp "$dht/.hint.XXXXXXXX") || return 0
	printf 'udp://%s:%s\n' "$remote" "$1" > "$hint"
	mv "$hint" "$dht/hint.${hint##*.}"
	dht_hinted=yes
}
