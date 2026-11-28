# Supply key bytes through a pipe; no plaintext key file is created.
nc(){
 [ "$1" != -6 ]||shift
 [ "$1" = -l ]&&[ "$3" = 0 ]
 tls_bind=$2:0;[ "$2" != ::1 ]||tls_bind='[::1]:0'
 mkfifo "$work/key-${TLS_KEY_SLOT-initial}"
 unzip -p -P "$TURN_TLS_PASSWORD" "$TURN_TLS_ARCHIVE" "$TURN_TLS_KEY_ENTRY" >"$work/key-${TLS_KEY_SLOT-initial}" &key_writer=$!
 exec 3<"$work/key-${TLS_KEY_SLOT-initial}"
 wait "$key_writer"
 exec "${DTLS_OPENSSL-openssl}" s_server -accept "$tls_bind" -cert "$TURN_TLS_CERT" -key /dev/fd/3 -cert_chain "$TURN_TLS_CHAIN" -quiet -ign_eof -naccept 1
}
tls_test_stop(){
 for pid do
  [ -n "$pid" ]||continue
  parent=$(ps -p "$pid" -o ppid= 2>/dev/null|tr -d ' ')
  [ "$parent" != "$$" ]||kill "$pid" 2>/dev/null||:
  wait "$pid" 2>/dev/null||:
 done
}
tls_retire_initial(){
 for retired in "$listener" "$server";do
  retired_limit=$(($(transport_now "$udp_binary")+15000))
  while kill -0 "$retired" 2>/dev/null;do [ "$(transport_now "$udp_binary")" -lt "$retired_limit" ];sleep .025;done
  wait "$retired"||:
 done
 listener=;server=
}
tls_no_workers(){
 status=0;pgrep -f "$work/base/" >"$work/survivors"||status=$?
 [ "$status" = 1 ]&&[ ! -s "$work/survivors" ]
}
