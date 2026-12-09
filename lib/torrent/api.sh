. "$LIB_DIR/core/work.sh"
. "$LIB_DIR/core/http.sh"
. "$LIB_DIR/peer/dht.sh"
. "$LIB_DIR/metainfo/read.sh"
torrent_run() ( torrent_exec "$@"; )
torrent_exec() {
	fail() { printf 'webtorrent: %s\n' "$*" >&2; exit 1; }
	[ "$#" -ge 8 ]&&[ "$#" -le 10 ]||fail 'torrent_run needs MODE SOURCE OUT STREAM STATE PORT DHT NODES [RESUME [TRANSPORT]]'
	resume=${9-no}
	peer_transport=${10-auto}
	case $peer_transport in auto|tcp) ;; utp) [ -r "$LIB_DIR/utp/stream.sh" ]||fail 'uTP module is not included' ;; *) fail 'invalid peer transport' ;; esac
	peer_clock=
	peer_poll=no
	case $resume in yes|no) ;; *) fail 'invalid resume setting' ;; esac
	mode=$1; source=$2; out=$3; stream=$4; state=$5; listen_port=$6; dht_enabled=$7; dht_nodes=$8
	case $mode in info|download|seed) ;; *) fail 'invalid torrent mode' ;; esac
	case $mode:$resume in download:*|*:no) ;; *) fail '--resume requires download mode' ;; esac
	LC_ALL=C
	export LC_ALL
	work_open webtorrent-info
	case $source in
		magnet:\?*) . "$LIB_DIR/torrent/magnet.sh"; magnet_resolve ;;
		http://*|https://*)
			fetch_file "$source" 16777216 "$work/source.torrent" 60||fail 'cannot fetch torrent metadata'
			source=$work/source.torrent ;;
	esac
	od -An -v -tu1 "$source" > "$work/bytes"||fail 'cannot read torrent'
	metainfo_read "$work" "$([ "$mode" != info ] && printf yes)" "$([ -f "$work/magnet-v2" ] && printf yes)" > "$work/json" || exit 1
	private=$(cat "$work/private")
	[ "$private" != 1 ]||dht_stop
	digest=sha1;hash_size=40
	if [ -f "$work/v2" ];then
		export LIB_DIR
		base=$(cat "$work/v2");digest=sha256;hash_size=64
		while IFS= read -r root;do
			/bin/sh -c '. "$LIB_DIR/merkle/root.sh";merkle_exec "$@"' merkle "$base" < "$work/layer-$root" > "$work/root-hash" & peer_jobs=$!
			wait "$peer_jobs"||fail 'invalid piece layer'
			peer_jobs=
			[ "$(od -An -v -tx1 "$work/root-hash" | tr -d ' \n')" = "$root" ]||fail 'piece layer root mismatch'
		done < "$work/v2-layers"
		openssl dgst -sha256 -binary "$work/info" > "$work/info-full"||exit 1
		dd if="$work/info-full" of="$work/info-sha" bs=20 count=1 2>/dev/null||exit 1
	fi
	if [ "$mode" != info ]; then
		. "$LIB_DIR/torrent/download.sh"
		if [ "$mode" = seed ]; then
			. "$LIB_DIR/torrent/seed.sh"
			torrent_seed
			return
		fi
		torrent_download
		return
	fi
	hash=$(openssl dgst -"$digest" "$work/info") || fail 'cannot hash torrent info'
	hash=${hash##* }
	[ "${#hash}" -eq "$hash_size" ]||fail 'invalid info hash'
	case $hash in *[!0123456789abcdef]*) fail 'invalid info hash' ;; esac
	printf '{"InfoHash":"%s",' "$hash"
	cat "$work/json"
}
