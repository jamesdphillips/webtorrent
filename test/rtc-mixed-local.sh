. "$PROJECT_TEST_ROOT/rtc-loopback-local.sh"
. "$ICE_ROOT/browser-tcp-local.sh"
browser_local_open() {
 case $root in
  */restart[0-9]*/gather)
   own_ufrag=$(openssl rand -hex 4);own_password=$(openssl rand -hex 16);own_tie=$(openssl rand -hex 8);;
  *) browser_loopback_udp||return 1;;
 esac
 printf '127.0.0.1 loopback\n' >"$root/hosts"
 browser_tcp_local
}
