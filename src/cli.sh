LIB_DIR=$SRC_DIR/../lib
. "$LIB_DIR/torrent/api.sh"
fail() { printf 'webtorrent: %s\n' "$*" >&2; exit 1; }
usage() { printf '%s\n' 'Usage: webtorrent [download] SOURCE [--out DIR | --stdout]' '       webtorrent info SOURCE' '       webtorrent seed SOURCE [--out DIR] [--port NUMBER]' 'Options: --dht-node HOST:PORT, --state DIR, --no-dht, --resume' '         --transport auto|tcp|utp (outgoing peers)' 'SOURCE: torrent file, HTTP/HTTPS URL, or v1/v2 magnet URI.'; }
mode=download
out=$PWD
out_set=no
stream=no
resume=no
peer_transport=auto
listen_port=6881
port_set=no
source=
state=
dht_nodes=
dht_enabled=${WEBTORRENT_DHT:-yes}
case ${1-} in info|download|seed) mode=$1; shift ;; esac
while [ "$#" -gt 0 ]; do
	case $1 in
		-h|--help) usage; exit 0 ;;
		--port)
			[ "$#" -ge 2 ] || fail '--port needs a number'
			listen_port=$2; port_set=yes; shift ;;
		--no-dht) dht_enabled=no ;;
		--resume) resume=yes ;;
		--transport)
			[ "$#" -ge 2 ] || fail '--transport needs auto, tcp, or utp'
			peer_transport=$2;shift ;;
		--transport=*) peer_transport=${1#*=} ;;
		--dht-node)
			[ "$#" -ge 2 ] || fail '--dht-node needs HOST:PORT'
			dht_nodes="$dht_nodes
udp://$2"; shift ;;
		--state)
			[ "$#" -ge 2 ] && [ -n "$2" ] || fail '--state needs a directory'
			state=$2; shift ;;
		--stdout) [ "$out_set" = no ] || fail 'choose --out or --stdout'; stream=yes ;;
		-o|--out)
			[ "$#" -ge 2 ] || fail '--out needs a directory'
			[ "$stream" = no ] || fail 'choose --out or --stdout'
			out=$2; out_set=yes; shift ;;
		--out=*) [ "$stream" = no ] || fail 'choose --out or --stdout'; out=${1#*=}; out_set=yes ;;
		--) shift; [ "$#" -eq 1 ] && [ -z "$source" ] || fail 'one source required'; source=$1; break ;;
		-*) fail "unknown option: $1" ;;
		*) [ -z "$source" ] || fail 'one source required'; source=$1 ;;
	esac
	shift
done
[ -n "$source" ] || { usage >&2; exit 1; }
[ -n "$out" ] || fail 'empty output directory'
case $out in /*) ;; *) out=$PWD/$out ;; esac
[ -n "$state" ] || state=$out/.webtorrent-state
case $state in /*) ;; *) state=$PWD/$state ;; esac
case $source in [Mm][Aa][Gg][Nn][Ee][Tt]:\?*) source=magnet:${source#*:} ;; esac
case $source in magnet:\?*|http://*|https://*) ;; /*) ;; *) source=$PWD/$source ;; esac
case $source in
	magnet:\?*|http://*|https://*) ;;
	*) [ -f "$source" ] && [ -r "$source" ] || fail 'needs a readable local torrent file' ;;
esac
if [ "$mode" = info ]; then
	[ "$stream" = no ] && [ "$out_set" = no ] || fail 'info takes no output option'
fi
if [ "$mode" = seed ]; then
	[ "$stream" = no ] || fail 'seed takes no --stdout option'
	case $listen_port in ''|*[!0-9]*|????????*) fail 'invalid port' ;; esac
	[ "$listen_port" -gt 0 ] && [ "$listen_port" -le 65535 ] || fail 'invalid port'
else [ "$port_set" = no ] || fail '--port is only for seed'
fi
torrent_exec "$mode" "$source" "$out" "$stream" "$state" "$listen_port" "$dht_enabled" "$dht_nodes" "$resume" "$peer_transport"
