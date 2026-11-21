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
	if [ "$acquired" != yes ] && [ -r "$LIB_DIR/rtc/metadata.sh" ];then
		. "$LIB_DIR/rtc/metadata.sh"
		if rtc_metadata_resolve;then acquired=yes;fi
	fi
	[ "$acquired" = yes ] || fail 'no peer supplied hash-verified magnet metadata'
	{
		cat "$work/magnet-prefix" "$work/metadata" || exit 1
		if [ -f "$work/magnet-v2" ];then
			LC_ALL=C sort "$work/fetch/v2-requests" > "$work/fetch/ordered" || exit 1
			printf '12:piece layersd'
			while read -r root base top count;do
				printf '32:';cat "$work/fetch/root-$root" || exit 1
				printf '%s:' "$((count*32))";cat "$work/fetch/layer-$root" || exit 1
			done < "$work/fetch/ordered"
			printf e
		fi
		printf e
	} > "$work/source.torrent"
	[ "$(wc -c < "$work/source.torrent")" -le 16777216 ] || fail 'resolved metadata exceeds budget'
	source=$work/source.torrent
}
