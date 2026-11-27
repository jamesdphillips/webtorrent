rtc_mixed_path() {
 for mixed_sdp in "$answer/offer.sdp" "$answer/answer.sdp";do
  awk '
   /^m=/{media++;if($3!="UDP/DTLS/SCTP")bad=1;port=$2}
   /^c=/{connections++;if($2!="IP4"||$3!="127.0.0.1")bad=1}
   /^a=candidate:/{
    if($5!="127.0.0.1")bad=1
    if(tolower($3)=="udp"){udp++;if($6==port)default_udp=1}
    else if(tolower($3)=="tcp")tcp++
    else bad=1
   }
   END{exit bad||media!=1||connections!=1||udp!=1||tcp!=2||!default_udp}
  ' "$mixed_sdp"||return 1
 done
 for mixed_side in client answer;do
  mixed_root=$contact;[ "$mixed_side" != answer ]||mixed_root=$answer
  read -r mixed_socket <"$mixed_root/dtls-connection"||return 1
  [ -z "$mixed_socket" ]||return 1
  read -r mixed_local mixed_peer <"$mixed_root/selected"||return 1
  [ "$(cat "$mixed_root/dtls-base")" = "$mixed_local" ]||return 1
  mixed_id=$(awk -v endpoint="$mixed_local" 'NF==4&&$2==endpoint{print $1;n++}END{if(n!=1)exit 1}' "$mixed_root/active-bases")||return 1
  mixed_base=$mixed_root/base$mixed_id
  mixed_bound=$(od -An -v -tu1 "$mixed_base/host/socket/local"|awk -f "$ICE_ROOT/endpoint.awk")||return 1
  mixed_remote=$(od -An -v -tu1 "$mixed_root/dtls-remote"|awk -f "$ICE_ROOT/endpoint.awk")||return 1
  [ "$mixed_bound $mixed_remote" = "$mixed_local $mixed_peer" ]||return 1
  cmp "$mixed_root/dtls-remote" "$mixed_base/consent-peer"||return 1
  read -r mixed_expiry mixed_consent_local mixed_consent_peer <"$mixed_root/consent-path"||return 1
  [ "$mixed_consent_local $mixed_consent_peer" = "$mixed_local $mixed_peer" ]||return 1
  read -r mixed_owner <"$mixed_base/owner-pid"||return 1
  kill -0 "$mixed_owner"||return 1
  printf 'udp %s %s\n' "$mixed_local" "$mixed_peer" >"$tracker/$mixed_side-initial-carrier"
 done
 printf 'PASS: mixed SDP advertises UDP and TCP, defaults to UDP, and selects owned UDP sockets matching consent/DTLS endpoints\n'
}
