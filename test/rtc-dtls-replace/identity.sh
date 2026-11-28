for identity_side in a b;do
 identity_root=$base/new-$identity_side;mkdir "$identity_root"
 cp "$base/$identity_side/cert.pem" "$base/old-$identity_side/cert.pem"
 openssl ecparam -name prime256v1 -genkey -noout -out "$identity_root/key.pem"
 openssl req -new -x509 -key "$identity_root/key.pem" -days 1 -subj /CN=webtorrent-dtls-replacement -out "$identity_root/cert.pem" >"$identity_root/cert.log" 2>&1
 cp "$identity_root/key.pem" "$base/$identity_side/key.pem";cp "$identity_root/cert.pem" "$base/$identity_side/cert.pem"
done
for identity_side in a b;do
 identity_peer=b;[ "$identity_side" != b ]||identity_peer=a
 identity_pin=$(openssl x509 -in "$base/new-$identity_peer/cert.pem" -noout -sha256 -fingerprint);identity_pin=${identity_pin#*=}
 awk -v pin="$identity_pin" '{if(/^a=fingerprint:sha-256 /)$0="a=fingerprint:sha-256 "pin;print}' "$base/$identity_side/remote-current.sdp" >"$base/$identity_side/remote.next"
 mv "$base/$identity_side/remote.next" "$base/$identity_side/remote-current.sdp"
 ! cmp -s "$base/$identity_side/cert.pem" "$base/old-$identity_side/cert.pem"||exit 1
done
