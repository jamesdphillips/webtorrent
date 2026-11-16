# SDP and identity for the manual Safari probe.
browser_ufrag=$(awk '/^a=ice-ufrag:/ {sub(/^a=ice-ufrag:/, ""); sub(/\r$/, ""); print; exit}' "$probe_signal/offer.sdp")
awk '/^a=fingerprint:sha-256 / {
    gsub(/[:\r]/,"",$2)
    if (length($2)!=64 || $2 ~ /[^0-9A-F]/) exit 1
    for (i=1; i<=64; i+=2) {
        n=0
        for (j=i; j<i+2; j++) n=n*16+index("0123456789ABCDEF",substr($2,j,1))-1
        printf "%c",n
    }
    exit
}' "$probe_signal/offer.sdp" >"$fingerprint"
local_fingerprint=$("$dtls_openssl" x509 -in "$work/client.pem" -noout -sha256 -fingerprint | sed 's/.*=//')
relay_port=$((port + 1)) dtls_port=$((port + 2))
cat >"$probe_signal/answer.sdp" <<EOF
v=0
o=- 1 1 IN IP4 $local_ip
s=-
t=0 0
a=ice-lite
a=group:BUNDLE 0
m=application $port UDP/DTLS/SCTP webrtc-datachannel
c=IN IP4 $local_ip
a=mid:0
a=ice-ufrag:wtlocal
a=ice-pwd:VOkJxbRl1RmTxUk/WvJxBt
a=fingerprint:sha-256 $local_fingerprint
a=setup:active
a=sctp-port:5000
a=max-message-size:65536
a=candidate:1 1 UDP 2130706431 $local_ip $port typ host
a=end-of-candidates
EOF
