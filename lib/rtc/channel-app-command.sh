channel_application_step() {
	[ -f "$root/commands/$application_request" ]||return 0
	mv "$root/commands/$application_request" "$root/command"
	read -r application_verb application_sid application_a application_b < "$root/command"
	case $application_verb in
  rebind)
   channel_rebind_status=0;channel_rebind "$application_sid" "$application_a" "$application_b"||channel_rebind_status=$?
   case $channel_rebind_status in 0|2) ;;*) return 1;;esac
   cp "$root/app.status" "$root/responses/.next";;
		open|send|consume|close|shutdown|retire|peer-limit|peer-limit-ready)
			channel_event "$application_verb" "$(transport_now "$udp_binary")" "$application_sid" "$application_a" "$application_b"
			cp "$root/app.status" "$root/responses/.next" ;;
		*) printf '%s\n' REJECTED > "$root/responses/.next" ;;
	esac
	mv "$root/responses/.next" "$root/responses/$application_request"
	application_request=$((application_request+1))
}
