. "$ICE_ROOT/browser-tcp-local.sh"
browser_local_open() {
 own_ufrag=$(openssl rand -hex 4);own_password=$(openssl rand -hex 16);own_tie=$(openssl rand -hex 8)
 tcp_test_host=${RTC_TCP_HOST-127.0.0.1}
 case $tcp_test_host in 127.0.0.1|::1) ;;*) return 1;;esac
 printf '%s loopback\n' "$tcp_test_host" >"$root/hosts"
 browser_tcp_local
}
