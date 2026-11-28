browser_identity() {
    if [ -f "$root/identity-ready" ];then
        [ -s "$root/key.pem" ] && [ -s "$root/cert.pem" ] && [ -s "$root/tls-id" ];return
    fi
    if [ -e "$root/key.pem" ] || [ -e "$root/cert.pem" ];then return 1;fi
    openssl ecparam -name prime256v1 -genkey -noout -out "$root/key.pem" || return 1
    openssl req -new -x509 -key "$root/key.pem" -days 1 -subj /CN=webtorrent-ice-probe \
        -out "$root/cert.pem" > "$root/cert.log" 2>&1 || return 1
    openssl rand -hex 16 >"$root/tls-id" || return 1
    : >"$root/identity-ready"
}
browser_description() {
    case $1 in
        offer) setup=actpass;;
        answer) [ -s "${description_remote_offer-$root/offer.sdp}" ] || return 1;setup=${DTLS_SETUP-active};case $setup in active|passive) ;;*) return 1;;esac;;
        *) return 1;;
    esac
    browser_identity || return 1
    fingerprint=$(openssl x509 -in "$root/cert.pem" -noout -sha256 -fingerprint) || return 1
    fingerprint=${fingerprint#*=}
    description_list=${description_bases-$root/bases};description_path=${description_target-$root/$1}
    first_base=$(awk 'NR==1{first=$1}NF==4{first=$1;exit}END{print first}' "$description_list") || return 1
    read -r ignored ignored description_transport ignored address port ignored < "$root/base$first_base/host/candidate" || return 1
    description_proto=UDP;case $description_transport in tcp|TCP) description_proto=TCP;;esac
    family=IP4;case $address in *:*) family=IP6 ;; esac
    {
    cat <<EOF
v=0
o=- 1 ${description_version-1} IN $family $address
s=-
t=0 0
a=group:BUNDLE $mid
a=ice-options:ice2
m=application $port $description_proto/DTLS/SCTP webrtc-datachannel
c=IN $family $address
a=mid:$mid
a=ice-ufrag:$own_ufrag
a=ice-pwd:$own_password
a=fingerprint:sha-256 $fingerprint
a=setup:$setup
a=sctp-port:${description_sctp_port-${CHANNEL_LOCAL_PORT-5000}}
a=max-message-size:65536
EOF
    [ "$description_proto" != TCP ]||printf 'a=connection:%s\n' "${description_connection-new}"
    if [ "$1" = offer ] || grep -q '^a=tls-id:' "${description_remote_offer-$root/offer.sdp}";then
        printf 'a=tls-id:%s\n' "$(cat "$root/tls-id")"
    fi
    for id in $(awk '{print $1}' "$description_list");do
        sed 's/^/a=/' "$root/base$id/host/candidate"
        if [ -s "$root/base$id/srflx.candidate" ];then sed 's/^/a=/' "$root/base$id/srflx.candidate";fi
    done
    printf 'a=end-of-candidates\n'
    } > "$description_path.next" || return 1
    mv "$description_path.next" "$description_path.sdp" || return 1
    : > "$description_path-ready"
}
