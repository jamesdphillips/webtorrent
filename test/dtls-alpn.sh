# Independent OpenSSL peers verify DTLS ALPN and exact binary records.
DTLS_OPENSSL=${DTLS_OPENSSL-$(command -v openssl)};export DTLS_OPENSSL
. "$(dirname "$0")/dtls-server-fixture.sh"
"$dtls_openssl" pkcs12 -export -inkey "$work/client.key" -in "$work/client.pem" -passout pass:probe -out "$work/client.p12"
"$dtls_openssl" x509 -in "$work/server.pem" -outform DER|"$dtls_openssl" dgst -sha256 -binary >"$work/server.pin"
. test/dtls-alpn/transport.sh
for direction in ${ALPN_DIRECTIONS-client server};do
 for host in ${ALPN_HOSTS-127.0.0.1 ::1};do
  for selection in ${ALPN_CASES-both reversed webrtc c-webrtc legacy mismatch};do
   dir=$work/$direction-$host-$selection;mkdir "$dir"
   mkfifo "$dir/native.in" "$dir/peer.in"
   exec 8<>"$dir/native.in" 9<>"$dir/peer.in"
   set -- -alpn "$selection"
   case $selection in
    both) set -- -alpn webrtc,c-webrtc;expected=webrtc;;
    reversed) set -- -alpn c-webrtc,webrtc;expected=webrtc;[ "$direction" != client ]||expected=c-webrtc;;
    legacy) set --;expected=none;;mismatch) set -- -alpn http/1.1;expected=reject;;
    webrtc|c-webrtc) expected=$selection;;*)exit 2;;
   esac
   . "test/dtls-alpn/$direction.sh"
   if [ "$selection" = mismatch ];then
    wait_failed
    status=0;wait "$native"||status=$?;native=
    [ "$status" = 3 ]&&[ ! -s "$dir/native.out" ]&&[ ! -s "$dir/metadata" ]
   else
    wait_bytes "$dir/native.out" 4
    dd if="$dir/native.out" of="$dir/ready" bs=4 count=1 2>/dev/null
    cmp "$work/notice" "$dir/ready"
    printf '\004\000\000\000' >&8;cat "$work/from-server" >&8
    wait_bytes "$dir/peer.out" 4;cmp "$work/from-server" "$dir/peer.out"
    cat "$work/from-client" >&9
    wait_bytes "$dir/native.out" 12
    printf '\377\377\377\377\004\000\000\000' >"$dir/expected"
    cat "$work/from-client" >>"$dir/expected";cmp "$dir/expected" "$dir/native.out"
    exec 8>&-
    status=0;wait "$native"||status=$?;native=
    case $status in 0|3) ;;*)exit 1;;esac
   fi
   exec 8>&- 9>&-
   stop_children "$client";client=
   awk -v expected="$expected" -v direction="$direction" -f test/dtls-alpn/trace.awk "$dir/trace" >"$dir/alpn"
   printf 'PASS: native DTLS %s %s ALPN %s, expected %s; binary payload or rejected handshake\n' "$direction" "$host" "$selection" "$expected"
  done
 done
done
