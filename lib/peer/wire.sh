peer_activity() {
	if [ -n "${peer_clock-}" ]; then
		cp "$peer_clock" "$work/activity-next" && mv "$work/activity-next" "$work/activity" || return 1
	fi
}
peer_prefix() {
	: > "$work/length" || return 1
	dd bs=1 count=4 <&4 > "$work/length" 3>&- 4<&- 2>/dev/null & read_child=$!
	peer_pending=yes
}
peer_read() {
	peer_activity || return 1
	peer_progress=0
	if [ "${peer_pending-no}" = yes ];then
		[ "$1" -eq 4 ] && [ "$2" = "$work/length" ] || return 1
		peer_pending=no
	else dd bs=1 count="$1" <&4 > "$2" 3>&- 4<&- 2>/dev/null & read_child=$!;fi
	while :; do
		peer_wait_status=0;wait "$read_child" || peer_wait_status=$?
		[ "$peer_wait_status" -ne 0 ] || break
		[ "${peer_poll-no}" = yes ] && [ "$peer_wait_status" -gt 128 ] || return 1
		if ! kill -0 "$read_child" 2>/dev/null; then wait "$read_child" || return 1;break;fi
		peer_size=$(wc -c < "$2") || return 1
		if [ "$peer_size" -gt "$peer_progress" ];then
			peer_progress=$peer_size
			peer_activity || return 1
		fi
		pex_flush || return 1
	done
	read_child=
	[ "$(wc -c < "$2")" -eq "$1" ]
}
peer_number() {
	od -An -v -tu1 "$1" | awk '{ for(i=1;i<=NF;i++) n=n*256+$i } END { printf "%.0f\n",n }'
}
peer_values() {
	od -An -v -j1 -N"$(($2*4))" -tu1 "$1" | awk '
		{for(i=1;i<=NF;i++){v=v*256+$i;if(++n%4==0){printf "%.0f ",v;v=0}}}'
}
peer_send() {
	awk -v kind="$1" -v number="${2-0}" -v offset="${3-0}" -v size="${4-0}" '
		function u32(n, i,b) {
			for(i=3;i>=0;i--) { b[i]=n%256; n=int(n/256) }
			for(i=0;i<4;i++) printf "%c",b[i]
		}
		BEGIN {
			u32(kind>=21 && kind<=23 ? number+1 : kind==6 ? 13 : (kind==7 ? size+9 : (kind==20 ? size+2 : (kind==9 ? 3 : (kind==4 ? 5 : 1))))); printf "%c",kind
			if(kind==6 || kind==7 || kind==4) u32(number)
			if(kind==6 || kind==7) u32(offset)
			if(kind==6) u32(size)
			if(kind==9) printf "%c%c",int(number/256),number%256
			if(kind==20) printf "%c",number
		}
	' >&3
}
peer_frame() {
	if [ "${peer_poll-no}" = yes ]; then pex_flush || return 1;fi
	peer_read 4 "$work/length" || return 1
	length=$(peer_number "$work/length")
	[ "$length" -le 1048576 ] || return 1
	type=-1
	[ "$length" -ne 0 ] || return 0
	peer_read "$length" "$work/message" || return 1
	type=$(od -An -N1 -tu1 "$work/message" | tr -d ' ')
	if [ "$type" -eq 20 ] && [ "${pex_ready-no}" = yes ]; then pex_event || return 1; fi
	if [ "$type" -eq 9 ]; then
		[ "$length" -eq 3 ] || return 1
		dd if="$work/message" bs=1 skip=1 2>/dev/null > "$work/number"
		dht_hint "$(peer_number "$work/number")"
	fi
}
peer_message() {
	messages=$((messages+1)); [ "$messages" -le 256 ] || return 1
	peer_frame || return 1
	case $type in
		21) peer_hashes || return 1 ;;
		0|1)
			[ "$length" -eq 1 ] || return 1
			if [ "$type" -eq 0 ]; then choked=yes; else choked=no; fi ;;
		4)
			[ "$length" -eq 5 ] || return 1
			dd if="$work/message" bs=1 skip=1 2>/dev/null > "$work/number"
			have=$(peer_number "$work/number")
			[ "$have" -lt "$num_pieces" ] || return 1
			printf '%s\n' "$have" >> "$work/available" ;;
		5)
			[ "$length" -eq "$(((num_pieces+7)/8+1))" ] || return 1
			od -An -v -tu1 "$work/message" | awk -v count="$num_pieces" '
				{ for(i=1;i<=NF;i++) bytes[++n]=$i }
				END {
					for(i=0;i<count;i++) if(int(bytes[2+int(i/8)]/(2^(7-i%8)))%2) print i
					if(count%8 && bytes[n]%(2^(8-count%8))) exit 1
				}
			' > "$work/available" || return 1
			known=yes ;;
	esac
}
