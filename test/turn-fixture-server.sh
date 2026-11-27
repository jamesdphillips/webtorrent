set -eu
LIB_DIR=${LIB_DIR:?};ICE_ROOT=${ICE_ROOT:?};export LC_ALL=C
. "$LIB_DIR/native/datagram.sh"
. "$LIB_DIR/core/clock.sh"
. "$ICE_ROOT/turn-helper.sh"
. "$ICE_ROOT/turn-fixture-replies.sh"
. "$ICE_ROOT/turn-fixture-df.sh"
. "$ICE_ROOT/turn-fixture-requests.sh"
. "$ICE_ROOT/turn-fixture-redirect.sh"
root=$1;turn_dir=$root/parse;mkdir "$turn_dir"
udp_binary=$root/udp;udp_pid= udp_reader= relay=
if [ "${TURN_FIXTURE_RELIABLE-no}" = yes ];then . "$ICE_ROOT/turn-fixture-tcp.sh";fi
trap 'stop_children "$relay";udp_close' 0
trap 'exit 143' INT HUP TERM
control_host=${TURN_FIXTURE_CONTROL_HOST-127.0.0.1};relay_host=${TURN_FIXTURE_RELAY_HOST-127.0.0.1}
for fixture_host in "$control_host" "$relay_host";do case $fixture_host in 127.0.0.1|::1) ;;*) exit 1;;esac;done
relay_family=4;[ "$relay_host" != ::1 ] || relay_family=6
"$udp_binary" resolve "$control_host" 0 >"$root/bind"
udp_open "$root/control" 0 "$root/bind"
cp "$udp_dir/local" "$root/server-address"
(exec 7>&- 8<&-;BROWSER_STUN_ENDPOINTS= "${ICE_PEER_SHELL-dash}" "$ICE_ROOT/base-worker.sh" "$root/relay" "$relay_host" 0 relay "$$" "$udp_binary" proxy) >"$root/relay.log" 2>&1 &relay=$!
tries=0
until [ -f "$root/relay/ready" ];do tries=$((tries+1));[ "$tries" -lt 500 ];kill -0 "$relay";sleep .01;done
read -r relay_endpoint <"$root/relay/endpoint"
fixture_key=$(printf 'user:example.org:pass' | openssl dgst -sha256 | sed 's/.*= //')
fixture_realm=6578616d706c652e6f7267
fixture_nonce=$(printf 'obMatJos2gAAAinitial' | od -An -v -tx1 | tr -d ' \n')
relay_in=0;relay_out=0;allocated=no
: >"$root/ready"
while [ ! -f "$root/stop" ];do
    fixture_relay_in
    udp_timeout 25
    result=0;udp_receive || result=$?
    case $result in 2) continue;;0) ;;*) exit 1;;esac
    if [ "$allocated" = yes ];then udp_same_peer "$udp_dir/from" "$root/client-to" || continue
    else cp "$udp_dir/from" "$root/client-to";fi
    turn_fields "$udp_dir/body" >"$root/fields" || continue
    turn_load_fields "$root/fields"
    fixture_df_read
    request_method=;request_transaction=;request_nonce=;request_algorithm=;request_algorithms=;request_user=
    while read -r field value;do
        case $field in
            METHOD) request_method=$value;;TRANSACTION) request_transaction=$value;;NONCE) request_nonce=$value;;
            ALGORITHM) request_algorithm=$value;;ALGORITHMS) request_algorithms=$value;;USERNAME) request_user=$value;;
        esac
    done <"$root/fields"
    printf '%s %s %s\n' "$request_method" "$request_transaction" "$turn_integrity" >>"$root/requests"
    if [ "$request_method:$turn_class" = 6:1 ];then fixture_send;continue;fi
    [ "$turn_class" = 0 ] || continue
    if [ "${TURN_DF_TEST-support}:$turn_integrity:$request_df" = unsigned:no:1 ];then fixture_df_error no;continue;fi
    if [ "$turn_integrity" = no ];then [ "$request_method" = 3 ];fixture_challenge 00000401 no;continue;fi
    [ "$turn_integrity" = sha256 ] && \
        [ "$request_algorithm" = 00020000 ] && [ "$request_algorithms" = 0001000000020000 ] && [ "$request_user" = 75736572 ] || exit 1
    turn_crypto auth "$fixture_key" sha256 <"$udp_dir/body" >"$root/authenticated" || exit 1
    if [ "$request_nonce" != "$fixture_nonce" ];then fixture_challenge 00000426 sha256;continue;fi
    case $request_method in
        3) fixture_allocate;;8) fixture_permission;;4) fixture_refresh;;*) exit 1;;
    esac
done
