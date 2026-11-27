. "$(dirname "$0")/dtls-server-fixture.sh"
case ${DTLS_SERVER_START_DELAY-0} in 0|12) ;;*) exit 1;;esac
for host in ${DTLS_SERVER_HOSTS-127.0.0.1 ::1};do
    case $host in 127.0.0.1|::1) ;;*) exit 1;;esac
    for mode in ${DTLS_SERVER_CASES-good wrong-pin no-certificate};do
        dir=$work/$host-$mode;mkdir "$dir" "$dir/rx"
        mkfifo "$dir/native.in" "$dir/native.out" "$dir/client.in"
        exec 8<>"$dir/native.in" 9<>"$dir/client.in"
        pin=$work/client.pin
        if [ "$mode" = wrong-pin ];then dd if=/dev/zero bs=32 count=1 >"$dir/wrong.pin" 2>/dev/null;pin=$dir/wrong.pin;fi
        "$work/pipe" - 0 dtls_configure dtls_verify dtls_state dtls_receive probe "$host" 0 + \
            <"$dir/native.in" >"$dir/native.out" 3<"$work/identity.p12" 4<"$pin" \
            5>"$dir/metadata" 8>&- 9>&- 2>"$dir/native.err" &native=$!
        exec 5<"$dir/native.out"
        listen_port
        if [ "${DTLS_SERVER_START_DELAY-0}" -eq 12 ];then
            sleep 12 &timer=$!;wait "$timer";timer=
            kill -0 "$native"
        fi
        family=-4;[ "$host" != ::1 ] || family=-6
        set -- -cert "$work/client.pem" -key "$work/client.key"
        [ "$mode" != no-certificate ] || set --
        "$dtls_openssl" s_client "$family" -dtls1_2 -host "$host" -port "$port" -CAfile "$work/server.pem" -verify_return_error \
            -quiet "$@" <"$dir/client.in" >"$dir/client.out" 2>"$dir/client.err" 8>&- 9>&- &client=$!
        if [ "$mode" = good ];then
            dd bs=1 count=4 <&5 >"$dir/notice" 2>/dev/null
            cmp "$work/notice" "$dir/notice"
            set -- $(od -An -v -tu2 "$dir/metadata")
            [ "$#" -eq 2 ] && [ "$1" -gt 0 ] && [ "$2" -eq 65277 ]
            printf '\004\000\000\000' >&8;cat "$work/from-server" >&8
            wait_client_bytes;cmp "$work/from-server" "$dir/client.out"
            cat "$work/from-client" >&9
            frame_read "$dir/rx" <&5
            cmp "$work/from-client" "$dir/rx/payload"
            exec 8>&-
            status=0;wait "$native" || status=$?;native=
            case $status in 0|3) ;;*) exit 1;;esac
        else
            cat <&5 >"$dir/rejected"
            status=0;wait "$native" || status=$?;native=
            [ "$status" -eq 3 ] && [ ! -s "$dir/metadata" ] && [ ! -s "$dir/rejected" ] && [ ! -s "$dir/client.out" ]
            exec 8>&-
        fi
        exec 5<&- 9>&-
        stop_children "$client";client=
        printf 'PASS: OS DTLS listener %s %s\n' "$host" "$mode"
    done
done
for mode in tls tcp -;do
    status=0
    "$work/pipe" - 0 "$mode" dtls_verify dtls_state dtls_receive - 127.0.0.1 0 + \
        </dev/null >"$work/invalid" || status=$?
    [ "$status" -eq 1 ] && [ ! -s "$work/invalid" ]
done
status=0
"$work/pipe" - 0 dtls_configure dtls_verify dtls_state dtls_receive probe + \
    </dev/null >"$work/invalid" || status=$?
[ "$status" -eq 1 ] && [ ! -s "$work/invalid" ]
printf 'PASS: selected OS DTLS listener cases\n'
