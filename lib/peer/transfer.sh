. "$LIB_DIR/merkle/piece.sh"
peer_transfer() {
	peer_connect extended || exit 1
	pex_contact
	flag=$(od -An -j25 -N1 -tu1 "$work/handshake")
	if [ "$((flag/16%2))" -eq 1 ]; then
		if [ "$private" = 1 ];then printf 'd1:mdee'
		else printf 'd1:md6:ut_pexi2eee';fi > "$work/extension"
		peer_extended 0 "$work/extension" || exit 1
	fi
	peer_send 2 || exit 1
	choked=yes; known=no
	: > "$work/available"
	messages=0
	while [ "$choked" = yes ]; do
		peer_message || exit 1
	done
	while :;do
		if [ "$known" = yes ];then cp "$work/available" "$work/offers-next"
		else printf 'all\n' > "$work/offers-next";fi
		mv "$work/offers-next" "$work/offers"
		: > "$work/ready"
		while [ ! -f "$work/task" ];do
			if [ -f "$work/map" ];then
				[ "${peer_pending-no}" = yes ] || peer_prefix
				if [ "$(wc -c < "$work/length")" -eq 4 ];then peer_message || exit 1;continue;fi
			fi
			kill -0 "$net" 2>/dev/null && pex_flush || exit 1;sleep .1
		done
		read -r index expected remaining height < "$work/task"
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
			if [ "$1" -ne "$index" ] && [ -f "$piece_store/$1" ]; then continue; fi
			offset=$2
			[ "$1" -eq "$index" ] && [ "$offset" -lt "$sent" ] && [ "$((offset%16384))" -eq 0 ] || exit 1
			size=$((remaining-offset)); [ "$size" -le 16384 ] || size=16384
			[ "$length" -eq "$((size+9))" ] || exit 1
			[ ! -f "$work/blocks/$offset" ] || continue
			dd if="$work/message" of="$work/piece" bs=1 skip=9 seek="$offset" conv=notrunc 2>/dev/null || exit 1
			: > "$work/blocks/$offset"
			received=$((received+size)); messages=0
		done
		piece_verify "$work/piece" "$expected" "$height" || exit 1
		if [ "$resume" = yes ]; then resume_save "$work/piece" "$expected" "$remaining" "$height" || exit 1; fi
		mv "$work/piece" "$piece_store/$index" || exit 1
		peer_send 4 "$index" || exit 1
		rm "$work/task"
	done
}
