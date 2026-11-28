browser_dtls_replace() {
 [ -n "${channel-}" ]&&[ "${dtls_replacing-no}" != yes ]||return 1
 case ${CHANNEL_DTLS_CLIENT-yes} in yes|no) ;;*) return 1;;esac
 dtls_serial=$((${dtls_serial-0}+1));dtls_old=$root/dtls-retired$dtls_serial
 mkdir "$dtls_old"
 cp "$root/dtls-actors" "$dtls_old/actors"
 stop_children "$dtls_guard";dtls_guard=
 exec 6>&-
 dtls_status=0;wait "$client"||dtls_status=$?;client=
 printf '%s\n' "$dtls_status" >"$dtls_old/client.status"
 stop_children "$proxy";browser_owned_wait "$proxy";proxy=
 mv "$root/proxy" "$dtls_old/proxy";mv "$root/app.in" "$dtls_old/app.in"
 for dtls_file in dtls-info proxy-peer dtls-ready dtls-server-bound dtls-in-first dtls-out-first;do
  [ ! -f "$root/$dtls_file" ]||mv "$root/$dtls_file" "$dtls_old/$dtls_file"
 done
 mv "$root/wire-map" "$dtls_old/wire-map";mkdir "$root/wire-map"
 dtls_boundary=$(wc -c <"$root/app.out");dtls_replacing=yes
 browser_dtls_client
 printf '%s\n' "$client" "$dtls_guard" "$proxy" "$channel" "$channel_guard" >"$root/dtls-actors"
 read -r dtls_base dtls_peer <"$root/selected"
 read -r dtls_connection <"$root/dtls-connection"||:
 ice_route "$dtls_peer" "$root/dtls-remote"
 browser_pmtu_route "$dtls_base" "$route_host" "$dtls_peer" "$dtls_connection"
 pmtu_bound=0;pmtu_lost=no
}
browser_dtls_resume() {
 [ "$(wc -c <"$root/app.out")" -ge "$((dtls_boundary+4))" ]||return 0
 marker=$(dd if="$root/app.out" bs=1 skip="$dtls_boundary" count=4 2>/dev/null|od -An -v -tx1|tr -d ' \n')
 [ "$marker" = ffffffff ]||return 1
 channel_offset=$((dtls_boundary+4))
 dtls_client_bit=1;[ "${CHANNEL_DTLS_CLIENT-yes}" != no ]||dtls_client_bit=0
 channel_event transport "$(transport_now "$udp_binary")" "$dtls_client_bit"
 [ "$(cat "$root/app.status")" = ACCEPTED ]||return 1
 dtls_replacing=no
 printf '%s\n' "${CHANNEL_DTLS_CLIENT-yes}" >"$root/dtls-client"
 printf '%s\n' "$(transport_now "$udp_binary")" >"$root/dtls-ready"
 printf '%s\n' "$dtls_serial" >"$root/dtls-generation"
}
