transport_dtls_drain() {
    phase=transport-drain
    until [ -f "$root/dtls-drained" ];do
        [ "$(transport_now "$root/udp")" -lt "$close_deadline" ] || { : >"$root/release-timeout";return 1; }
        transport_alive "$browser" browser || return 1
        sleep .01
    done
}
