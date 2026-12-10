# Same restart identity/credential contract; UDP has no TCP connection attribute.
rtc_restart_sdp(){
 for restart_attr in ice-ufrag ice-pwd;do
  old_value=$(sed -n "s/^a=$restart_attr://p" "$1")
  new_value=$(sed -n "s/^a=$restart_attr://p" "$2")
  [ -n "$new_value" ]&&[ "$old_value" != "$new_value" ]||return 1
 done
 for restart_attr in fingerprint sctp-port;do
  [ "$(sed -n "s/^a=$restart_attr://p" "$1")" = "$(sed -n "s/^a=$restart_attr://p" "$2")" ]||return 1
 done
 grep -q '^m=.*UDP/DTLS/SCTP' "$2"&& ! grep -q '^a=connection:' "$2"
}
