pex_event() {
	[ "${private-0}" != 1 ] || return 0
	[ "$length" -ge 2 ] || return 1
	extension=$(od -An -j1 -N1 -tu1 "$work/message" | tr -d ' ')
	case $extension in 0|2) ;; *) return 0 ;; esac
	[ "$length" -le 32768 ] || return 1
	od -An -v -tu1 "$work/message" > "$work/pex-bytes"
	pex_id=$(awk -v old_id="$pex_id" -v initial="$((pex_messages==0))" -v source="$pex_source" \
		-v port_file="$work/pex-port" \
		-v state="$work/pex-state" -v next_state="$work/pex-next" \
		-f "$LIB_DIR/core/bencode.awk" -f "$LIB_DIR/pex/wire.awk" "$work/pex-bytes") || return 1
	if [ "$extension" -eq 2 ] && [ "$pex_id" -gt 0 ]; then
		mv "$work/pex-next" "$work/pex-state" || return 1
		pex_messages=$((pex_messages+1))
	fi
	if [ "$extension" -eq 0 ] && [ "${peer_poll-no}" = yes ]; then pex_contact;fi
}
pex_next() {
	[ "${private-0}" != 1 ] && [ -s "$work/pex-state" ] || return 1
	[ -f "$work/pex-seen" ] || : > "$work/pex-seen"
	awk -v seen_file="$work/pex-seen" '
		FILENAME==ARGV[1]{seen[$2]=1;used[$1]++;n++;next}
		!seen[$2] && used[$1]<16 && n<64 {
			print $2,$3,"-";print $1,$2,$3 >> seen_file;seen[$2]=1;used[$1]++;n++
		}' "$work/pex-seen" "$work/pex-state" > "$work/pex-peers" || return 1
	[ -s "$work/pex-peers" ] && mv "$work/pex-peers" "$work/peers"
}
peer_metadata_map() {
	printf 'd1:md11:ut_metadatai1e'
	[ "${private-0}" = 1 ] || printf '6:ut_pexi2e'
	printf e
	[ "$#" -eq 0 ] || printf '13:metadata_sizei%se' "$1"
	printf e
}
