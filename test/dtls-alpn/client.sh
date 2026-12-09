address=$host:0;[ "$host" != ::1 ]||address=[$host]:0
"$dtls_openssl" s_server -dtls1_2 -accept "$address" -cert "$work/server.pem" -key "$work/server.key" \
 -Verify 1 -verify_return_error -CAfile "$work/client.pem" -quiet -msg -msgfile "$dir/trace" "$@" \
 <"$dir/peer.in" >"$dir/peer.out" 2>"$dir/peer.err" 8>&- 9>&- &client=$!
socket_pid=$client;alpn_port
"$work/pipe" "$host" "$port" dtls_configure dtls_verify dtls_state dtls_receive probe "$host" 0 + \
 <"$dir/native.in" >"$dir/native.out" 3<"$work/client.p12" 4<"$work/server.pin" 5>"$dir/metadata" \
 8>&- 9>&- 2>"$dir/native.err" &native=$!
