peer_transfer() (
	net=
	trap 'stop_children "$net"' 0
	trap 'exit 1' INT HUP TERM
	peer_open && peer_hello extended || exit 1
	flag=$(od -An -j25 -N1 -tu1 "$work/handshake")
	if [ "$((flag/16%2))" -eq 1 ] && [ "$private" != 1 ]; then
		printf 'd1:md6:ut_pexi2eee' > "$work/extension"
		peer_extended 0 "$work/extension" || exit 1
	fi
	peer_send 2 || exit 1
	choked=yes; known=no
	: > "$work/available"
	messages=0
	while [ "$choked" = yes ]; do
		peer_message || exit 1
	done
	index=0
	while IFS= read -r expected; do
		if [ -f "$work/pieces/$index" ] || { [ "$known" = yes ] && ! grep -Fx "$index" "$work/available" >/dev/null; }; then
			index=$((index+1)); continue
		fi
		remaining=$((total-index*piece_length))
		[ "$remaining" -le "$piece_length" ] || remaining=$piece_length
		sent=0; received=0; messages=0
		rm -rf "$work/blocks"; mkdir "$work/blocks" || exit 1
		: > "$work/piece"
		while [ "$received" -lt "$remaining" ]; do
			while [ "$sent" -lt "$remaining" ] && [ "$((sent-received))" -lt 131072 ]; do
				size=$((remaining-sent)); [ "$size" -le 16384 ] || size=16384
				peer_send 6 "$index" "$sent" "$size" || exit 1
				sent=$((sent+size))
			done
			peer_message || exit 1
			[ "$type" -ne 0 ] || exit 1
			[ "$type" -eq 7 ] || continue
			[ "$length" -ge 9 ] || exit 1
			set -- $(peer_values "$work/message" 2)
			if [ "$1" -lt "$index" ] && [ -f "$work/pieces/$1" ]; then continue; fi
			offset=$2
			[ "$1" -eq "$index" ] && [ "$offset" -lt "$sent" ] && [ "$((offset%16384))" -eq 0 ] || exit 1
			size=$((remaining-offset)); [ "$size" -le 16384 ] || size=16384
			[ "$length" -eq "$((size+9))" ] || exit 1
			[ ! -f "$work/blocks/$offset" ] || continue
			dd if="$work/message" of="$work/piece" bs=1 skip=9 seek="$offset" conv=notrunc 2>/dev/null || exit 1
			: > "$work/blocks/$offset"
			received=$((received+size)); messages=0
		done
		actual=$(openssl dgst -sha1 "$work/piece") || exit 1
		[ "${actual##* }" = "$expected" ] || exit 1
		if [ "$resume" = yes ]; then resume_save "$work/piece" "$expected" "$remaining" || exit 1; fi
		mv "$work/piece" "$work/pieces/$index" || exit 1
		peer_send 4 "$index" || exit 1
		index=$((index+1))
	done < "$work/hashes"
)
