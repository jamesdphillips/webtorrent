magnet_resolve() {
	printf '%s\n' "$source" | awk -v directory="$work" -f "$LIB_DIR/metainfo/magnet.awk" || exit 1
	. "$LIB_DIR/tracker/client.sh"
	. "$LIB_DIR/peer/wire.sh"
	. "$LIB_DIR/peer/hello.sh"
	. "$LIB_DIR/peer/metadata.sh"
	. "$LIB_DIR/peer/metadata-client.sh"
	tracker_peers || :
	acquired=no
	while :; do
	while read -r host port expected_id; do
		if metadata_peer; then acquired=yes; break; fi
	done < "$work/peers"
	[ "$acquired" = no ] && { pex_next || dht_peers; } || break
	done
	[ "$acquired" = yes ] || fail 'no peer supplied hash-verified magnet metadata'
	{ cat "$work/magnet-prefix" "$work/metadata"; printf e; } > "$work/source.torrent"
	source=$work/source.torrent
}
