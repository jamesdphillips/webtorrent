"$work/pipe" - 0 dtls_configure dtls_verify dtls_state dtls_receive probe "$host" 0 + \
 <"$dir/native.in" >"$dir/native.out" 3<"$work/identity.p12" 4<"$work/client.pin" 5>"$dir/metadata" \
 8>&- 9>&- 2>"$dir/native.err" &native=$!
socket_pid=$native;alpn_port
family=-4;[ "$host" != ::1 ]||family=-6
"$dtls_openssl" s_client "$family" -dtls1_2 -host "$host" -port "$port" -CAfile "$work/server.pem" \
 -cert "$work/client.pem" -key "$work/client.key" -verify_return_error -quiet -msg -msgfile "$dir/trace" "$@" \
 <"$dir/peer.in" >"$dir/peer.out" 2>"$dir/peer.err" 8>&- 9>&- &client=$!
