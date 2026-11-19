. "$LIB_DIR/native/datagram.sh"
. "$LIB_DIR/core/clock.sh"
. "$LIB_DIR/utp/stream-pipes.sh"
utp_stream() (
	export LIB_DIR
	exec /bin/sh -c '. "$LIB_DIR/utp/stream.sh";utp_stream_exec "$@"' utp-stream "$@"
)
utp_stream_exec() {
	set -eu
	LC_ALL=C;export LC_ALL
	[ "$#" -eq 5 ] || exit 1
	umask 077
	utp_root=$1;utp_role=$2;utp_host=$3;utp_port=$4;udp_binary=$5
	case $utp_role in connect|listen) ;; *) exit 1 ;; esac
	case $utp_port in ''|*[!0-9]*|????????*) exit 1 ;; esac
	[ "$utp_port" -le 65535 ] || exit 1
	if [ "$utp_role" = connect ];then [ "$utp_port" -gt 0 ] || exit 1;fi
	mkdir "$utp_root"
	utp_reader=;utp_writer=;utp_watcher=;udp_reader=;udp_pid=;utp_linger=
	utp_have_input=0;utp_want_finish=0;utp_can_drain=0
	trap utp_stream_close 0
	trap 'exit 143' INT HUP TERM
	if [ "$utp_role" = connect ];then utp_bind=0;else utp_bind=$utp_port;fi
	udp_open "$utp_root/socket" "$utp_bind"
	if [ "$utp_role" = connect ];then "$udp_binary" resolve "$utp_host" "$utp_port" > "$udp_dir/to";fi
	od -An -N4 -tu2 /dev/urandom > "$utp_root/random"
	read -r utp_id utp_first < "$utp_root/random"
	: > "$utp_root/state";: > "$utp_root/bytes"
	utp_step start
	utp_started=$utp_now
	mkfifo "$utp_root/input-credit" "$utp_root/output-ready"
	exec 5<>"$utp_root/input-credit" 9<>"$utp_root/output-ready"
	exec 6<&0
	utp_input <&6 & utp_reader=$!
	utp_output 6<&- & utp_writer=$!
	exec 6<&- 0<&- 1>&-
	watch_parent "$$" "$utp_reader" "$utp_writer" "$udp_pid" & utp_watcher=$!
	printf '%s\n' "$udp_pid" "$utp_reader" "$utp_writer" "$utp_watcher" > "$utp_root/children"
	: > "$utp_root/ready"
	while :;do
		utp_have_input=0;utp_want_finish=0;utp_can_drain=0
		if [ -f "$utp_root/input" ];then
			od -An -v -tu1 "$utp_root/input" > "$utp_root/bytes"
			utp_have_input=1
		elif [ -f "$utp_root/input-eof" ] && [ "$utp_fin" -eq 0 ];then utp_want_finish=1
		fi
		[ -f "$utp_root/delivery" ] || utp_can_drain=1
		utp_step tick
		if [ -s "$utp_root/queued" ];then
			if [ -s "$utp_root/remaining" ];then mv "$utp_root/remaining" "$utp_root/input"
			else rm "$utp_root/input";printf '\n' >&5;fi
		fi
		if [ -f "$utp_root/delivery-next" ];then
			mv "$utp_root/delivery-next" "$utp_root/delivery";printf '\n' >&9
		fi
		[ "$((utp_now-utp_activity))" -lt 120000 ]
		case $utp_phase in listen|syn-sent) [ "$((utp_now-utp_started))" -lt 30000 ] ;; esac
		kill -0 "$utp_reader" 2>/dev/null || [ -f "$utp_root/input-eof" ]
		kill -0 "$utp_writer" 2>/dev/null || [ -f "$utp_root/output-done" ]
		kill -0 "$utp_watcher" 2>/dev/null
		if [ "$utp_eof" -eq 1 ] && [ "$utp_ready" -eq 0 ] && [ ! -f "$utp_root/delivery" ];then
			if [ ! -f "$utp_root/remote-eof" ];then : > "$utp_root/remote-eof";printf '\n' >&9;fi
			if [ "$utp_fin" -eq 1 ] && [ "$utp_pending" -eq 0 ];then
				[ -n "$utp_linger" ] || utp_linger=$((utp_now+2*utp_rto+1000))
				[ "$utp_now" -lt "$utp_linger" ] || break
			fi
		fi
		utp_batch=0;utp_wait=25
		while [ "$utp_batch" -lt 16 ];do
		udp_timeout "$utp_wait"
		utp_status=0;udp_receive || utp_status=$?
		if [ "$utp_status" -eq 0 ];then
			od -An -v -tu1 "$udp_dir/body" > "$utp_root/bytes"
			if [ -f "$udp_dir/to" ];then
				if udp_same_peer "$udp_dir/from" "$udp_dir/to";then utp_step packet;fi
			else
				utp_step accept
				if [ "$utp_phase" != listen ];then
					cp "$udp_dir/from" "$udp_dir/to"
					udp_send "$udp_dir/to" "$utp_root/send"
				fi
			fi
		else [ "$utp_status" -eq 2 ];break
		fi
		utp_batch=$((utp_batch+1));utp_wait=0
		done
	done
	wait "$utp_writer"
}
