. "$LIB_DIR/peer/hash-fetch.sh"
metadata_peer() (
	net= read_child=
	trap peer_disconnect 0
	trap 'exit 1' INT HUP TERM
	peer_connect extended || exit 1
	flag=$(od -An -j25 -N1 -tu1 "$work/handshake")
	[ "$((flag/16%2))" -eq 1 ] || exit 1
	peer_metadata_map > "$work/extension"
	peer_extended 0 "$work/extension" || exit 1
	remote_id=0; metadata_size=0; part=0; messages=0
	: > "$work/metadata"
	while :; do
		if [ "$remote_id" -eq 0 ]; then
			messages=$((messages+1)); [ "$messages" -le 128 ] || exit 1
			peer_frame || exit 1
			if [ "$type" -eq 21 ];then [ "$length" -eq 49 ] && peer_hash_packet 23 "$work/message" || exit 1;continue;fi
			[ "$type" -eq 20 ] || continue
			event=$(metadata_event) || exit 1
			set -- $event
			[ "$1" = hello ] || continue
			remote_id=$2; metadata_size=$3
			continue
		fi
		printf 'd8:msg_typei0e5:piecei%see' "$part" > "$work/extension"
		peer_extended "$remote_id" "$work/extension" || exit 1
		messages=0
		while :; do
			messages=$((messages+1)); [ "$messages" -le 128 ] || exit 1
			peer_frame || exit 1
			if [ "$type" -eq 21 ];then [ "$length" -eq 49 ] && peer_hash_packet 23 "$work/message" || exit 1;continue;fi
			[ "$type" -eq 20 ] || continue
			event=$(metadata_event) || exit 1
			set -- $event
			case $1 in
				hello) remote_id=$2; metadata_size=$3; [ "$remote_id" -ne 0 ] || exit 1 ;;
				reject) exit 1 ;;
				request)
					printf 'd8:msg_typei2e5:piecei%see' "$2" > "$work/extension"
					peer_extended "$remote_id" "$work/extension" || exit 1 ;;
				data)
					metadata_size=$2
					cat "$work/metadata-block" >> "$work/metadata" || exit 1
					part=$((part+1))
					break ;;
			esac
		done
		[ "$((part*16384))" -lt "$metadata_size" ] || break
	done
	digest=sha1;wanted=$work/info-sha
	if [ -f "$work/magnet-v2" ];then digest=sha256;wanted=$work/info-full;fi
	openssl dgst -"$digest" -binary "$work/metadata" > "$work/metadata-sha" || exit 1
	cmp -s "$work/metadata-sha" "$wanted" || exit 1
	if [ "$digest" = sha1 ] && [ -f "$work/info-full" ];then
		openssl dgst -sha256 -binary "$work/metadata" > "$work/metadata-sha" || exit 1
		cmp -s "$work/metadata-sha" "$work/info-full" || exit 1
		hash_fetch_plan || exit 1
	fi
	if [ "$digest" = sha256 ];then hash_fetch_layers
	else od -An -v -tu1 "$work/metadata" | awk -f "$LIB_DIR/core/bencode.awk" -f "$LIB_DIR/peer/metadata-v1.awk";fi
)
