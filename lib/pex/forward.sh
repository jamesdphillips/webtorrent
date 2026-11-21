pex_contact() {
	[ "${peer_dial-tcp}" != stream ] || return 0
	[ "${private-0}" != 1 ] && [ -n "${pex_root-}" ] || return 0
	if [ -n "${pex_fixed_port-}" ];then pex_port=$pex_fixed_port
	elif [ -s "$work/pex-port" ];then IFS= read -r pex_port < "$work/pex-port"
	else return 0;fi
	[ "$pex_port" != "${pex_listen-0}" ] || return 0
	if [ "$pex_port" -eq 0 ]; then rm -f "$work/contact";pex_listen=0;return;fi
	rm -f "$work/contact"
	if [ "${peer_dial-tcp}" = utp ];then
		cp "${peer_address:-$work/utp/socket/to}" "$work/pex-address" || return 0
	else
	pex_host=$(/usr/sbin/lsof -nP -a -p "$net" -iTCP -Fn 2>/dev/null | awk '/^n.*->/{
		sub(/^.*->/,"");if(substr($0,1,1)=="["){sub(/^\[/,"");sub(/\]:[0-9]+$/,"")}else sub(/:[0-9]+$/,"")
		print;exit}')
	case $pex_host in ''|*%*) return 0 ;; esac
	"$pex_root/udp-pipe" resolve "$pex_host" "$pex_port" > "$work/pex-address" || return 0
	fi
	pex_compact=$(od -An -v -tu1 "$work/pex-address" | awk -v port="$pex_port" -f "$LIB_DIR/pex/contact.awk") || return 0
	printf '%s %s\n' "$$" "$pex_compact" > "$work/contact-next"
	mv "$work/contact-next" "$work/contact"
	pex_listen=$pex_port
}
pex_flush() {
	[ "${private-0}" != 1 ] && [ "${pex_id-0}" -gt 0 ] || return 0
	IFS= read -r pex_now < "$peer_clock"
	[ "$pex_now" -ge "$pex_due" ] || return 0
	[ "$pex_now" -ge "${pex_scan-0}" ] || return 0
	pex_now=$(transport_now "$pex_root/udp-pipe") || return 1
	[ "$pex_now" -ge "$pex_due" ] || return 0
	awk -v owner="$$" -v state="$work/pex-sent" -v next_state="$work/pex-sent-next" \
		-f "$LIB_DIR/pex/update.awk" "$pex_root/pex-live" > "$work/pex-update" || return 1
	if [ ! -s "$work/pex-update" ]; then pex_scan=$((pex_now+1000));return 0;fi
	peer_extended "$pex_id" "$work/pex-update" || return 1
	mv "$work/pex-sent-next" "$work/pex-sent" || return 1
	pex_now=$(transport_now "$pex_root/udp-pipe") || return 1
	pex_due=$((pex_now+60000))
}
pex_timer() {
	trap - 0
	sleeper=
	trap 'stop_children "$sleeper"' 0
	trap 'exit 143' INT HUP TERM
	while :;do
		sleep 1 & sleeper=$!;wait "$sleeper" || exit;sleeper=
		kill -USR1 "$1" 2>/dev/null || exit
	done
}
