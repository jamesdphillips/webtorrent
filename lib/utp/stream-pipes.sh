utp_input() {
	exec 1>&-
	utp_read_child=
	trap 'stop_children "$utp_read_child"' 0
	trap 'exit 143' INT HUP TERM
	while :;do
		dd bs=1000 count=1 <&6 > "$utp_root/input-next" 2>/dev/null & utp_read_child=$!
		printf '%s\n' "$utp_read_child" > "$utp_root/input-pid"
		wait "$utp_read_child" || exit 1
		utp_read_child=
		rm -f "$utp_root/input-pid"
		if [ ! -s "$utp_root/input-next" ];then : > "$utp_root/input-eof";return;fi
		mv "$utp_root/input-next" "$utp_root/input"
		IFS= read -r utp_credit <&5
	done
}
utp_output() {
	utp_write_child=
	trap 'stop_children "$utp_write_child"' 0
	trap 'exit 143' INT HUP TERM
	while :;do
		IFS= read -r utp_delivery <&9
		if [ -f "$utp_root/delivery" ];then
			cat "$utp_root/delivery" & utp_write_child=$!
			wait "$utp_write_child" || exit 1
			utp_write_child=
			rm "$utp_root/delivery"
		elif [ -f "$utp_root/remote-eof" ];then : > "$utp_root/output-done";return
		fi
	done
}
utp_stage() {
	utp_have_input=0;utp_want_finish=0;utp_can_drain=0
	if [ -f "$utp_root/input" ];then
		od -An -v -tu1 "$utp_root/input" > "$utp_root/bytes" || return 1
		utp_have_input=1
	elif [ -f "$utp_root/input-eof" ] && [ "$utp_fin" -eq 0 ];then utp_want_finish=1
	fi
	[ -f "$utp_root/delivery" ] || utp_can_drain=1
	utp_step tick || return 1
	if [ -s "$utp_root/queued" ];then
		if [ -s "$utp_root/remaining" ];then mv "$utp_root/remaining" "$utp_root/input" || return 1
		else rm "$utp_root/input" && printf '\n' >&5 || return 1;fi
	fi
	if [ -f "$utp_root/delivery-next" ];then
		mv "$utp_root/delivery-next" "$utp_root/delivery" && printf '\n' >&9 || return 1
	fi
}
utp_stream_close() {
	trap '' INT HUP TERM
	stop_children "$utp_watcher" "$utp_reader" "$utp_writer"
	exec 5>&- 9>&-
	udp_close
}
utp_step() {
	utp_now=$(transport_now "$udp_binary") || return 1
	awk -v action="$1" -v role="$utp_role" -v now="$utp_now" -v id="$utp_id" -v first="$utp_first" \
		-v have_input="$utp_have_input" -v want_finish="$utp_want_finish" -v can_drain="$utp_can_drain" \
		-v receipt="${udp_received-0}" \
		-v dir="$utp_root" -v saved="$utp_root/state-next" \
		-f "$LIB_DIR/core/bytes.awk" -f "$LIB_DIR/core/rto.awk" -f "$LIB_DIR/utp/wire.awk" \
		-f "$LIB_DIR/utp/session.awk" -f "$LIB_DIR/utp/receive.awk" -f "$LIB_DIR/utp/send.awk" \
		-f "$LIB_DIR/utp/congestion.awk" -f "$LIB_DIR/utp/stream-io.awk" -f "$LIB_DIR/utp/stream-step.awk" \
		"$utp_root/state" "$utp_root/bytes" || return 1
	mv "$utp_root/state-next" "$utp_root/state" || return 1
	IFS=' ' read -r utp_phase utp_pending utp_fin utp_eof utp_ready utp_activity utp_rto < "$utp_root/status"
	while IFS= read -r utp_seq;do rm -f "$utp_root/payload-$utp_seq";done < "$utp_root/release"
	if [ -s "$utp_root/send" ] && [ -f "$udp_dir/to" ];then udp_send "$udp_dir/to" "$utp_root/send" || return 1;fi
}
