rtc_tcp_path() {
 for tcp_sdp in "$answer/offer.sdp" "$answer/answer.sdp";do
  awk '/^m=/{if($3!="TCP/DTLS/SCTP")exit 1}/^a=candidate:/{if(tolower($3)!="tcp")exit 1;n++}END{if(n!=2)exit 1}' "$tcp_sdp"||return 1
 done
 rtc_tcp_selected
}
rtc_tcp_selected() {
 for tcp_side in client answer;do
  tcp_path_root=$contact;[ "$tcp_side" != answer ]||tcp_path_root=$answer
  read -r tcp_sid <"$tcp_path_root/dtls-connection"||return 1
  case $tcp_sid in ''|*[!0-9]*) return 1;;esac
  [ -f "$tcp_path_root/tcp-meta/$tcp_sid/ready" ]&&[ ! -f "$tcp_path_root/tcp-meta/$tcp_sid/lost" ]||return 1
  cmp "$tcp_path_root/dtls-remote" "$tcp_path_root/tcp/$tcp_sid/peer.address"||return 1
  read -r tcp_selected_local tcp_selected_peer <"$tcp_path_root/selected"||return 1
  [ "$(cat "$tcp_path_root/tcp/$tcp_sid/local.endpoint")" = "$tcp_selected_local" ]||return 1
  [ "$(cat "$tcp_path_root/tcp/$tcp_sid/peer.endpoint")" = "$tcp_selected_peer" ]||return 1
  read -r tcp_expires tcp_consent_local tcp_consent_peer <"$tcp_path_root/consent-path"||return 1
  [ "$tcp_consent_local $tcp_consent_peer" = "$tcp_selected_local $tcp_selected_peer" ]||return 1
  printf '%s\n' "$tcp_sid" >"$tracker/$tcp_side-tcp-connection"
  printf '%s %s\n' "$tcp_selected_local" "$tcp_selected_peer" >"$tracker/$tcp_side-tcp-path"
  read -r tcp_local_role ignored ignored <"$tcp_path_root/tcp-meta/$tcp_sid/route"||return 1
  printf '%s\n' "$tcp_local_role" >"$tracker/$tcp_side-tcp-role"
 done
 printf 'PASS: phase %s uses selected TCP sockets and matching consent/DTLS endpoints\n' "$rtc_phase"
}
rtc_tcp_metadata_snapshot() {
 [ "$rtc_phase" = 1 ]||return 0
 tcp_metadata_work=${contact%/rtc-metadata/*}
 mkdir "$tracker/metadata-snapshot"||return 1
 [ ! -f "$contact/metadata.status" ]||cp "$contact/metadata.status" "$tracker/metadata-snapshot/result"||return 1
 for tcp_endpoint in "$contact" "$answer";do
  tcp_snapshot=$tracker/metadata-snapshot/${tcp_endpoint##*/};mkdir "$tcp_snapshot"||return 1
  for tcp_file in packet.trace carrier.trace app.out events.audit transcript channel.stats app.metrics selected dtls-connection stream/delivery.serial stream/ack stream/input stream/input-next stream/delivery stream/phases;do
   [ ! -f "$tcp_endpoint/$tcp_file" ]||cp "$tcp_endpoint/$tcp_file" "$tcp_snapshot/${tcp_file##*/}"||return 1
  done
 done
 for tcp_file in metadata metadata-sha info-full message hash-request hash-response handshake activity rtc-metadata-now fetch/v2-requests;do
  [ ! -f "$tcp_metadata_work/$tcp_file" ]||cp "$tcp_metadata_work/$tcp_file" "$tracker/metadata-snapshot/${tcp_file##*/}"||return 1
 done
}
