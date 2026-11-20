ice_hosts_fixture() {
cat <<'IFCONFIG'
lo0: flags=8049<UP,LOOPBACK,RUNNING,MULTICAST> mtu 16384
    inet 127.0.0.1 netmask 0xff000000
    inet6 ::1 prefixlen 128
    inet6 fe80::1%lo0 prefixlen 64 scopeid 0x1
en0: flags=8863<UP,BROADCAST,RUNNING,MULTICAST> mtu 1500
    inet 10.0.0.8 netmask 0xffffff00
    inet 10.0.0.8 netmask 0xffffff00
    inet6 2001:db8:1::20 prefixlen 64 autoconf secured
    inet6 2001:db8:1::30 prefixlen 64 temporary
    inet6 2001:db8:1::40 prefixlen 64 deprecated temporary
    inet6 2001:db8:1::fffe:1122 prefixlen 64 autoconf
    inet6 2001:db8:1::fffe:3344 prefixlen 128 autoconf
    inet6 2001:db8:1::50 prefixlen 64 tentative temporary
    inet6 2001:db8:1::60 prefixlen 64 duplicated
    inet6 2001:db8:1::70 prefixlen 64 detached
    inet6 2001:db8:1::80 prefixlen 64 anycast
    inet6 2001:db8:1::90 prefixlen 64 optimistic
    inet6 fd00:1::20 prefixlen 64 secured
    inet6 fd00:1::fffe:1122 prefixlen 64
    inet6 fe80::22%en0 prefixlen 64 scopeid 0xe
    inet6 fec0::1 prefixlen 64
    inet6 ::ffff:192.0.2.1 prefixlen 128
    inet6 ::192.0.2.2 prefixlen 128
    inet6 ff02::1 prefixlen 64
    inet6 :: prefixlen 128
    inet6 2001:::1 prefixlen 64
    inet6 2001:db8:9::1
    inet 0.0.0.0 netmask 0xffffffff
    inet 224.0.0.1 netmask 0xffffffff
    inet 255.255.255.255 netmask 0xffffffff
    status: active
en1: flags=8863<UP,BROADCAST,RUNNING,MULTICAST> mtu 1500
    inet 192.0.2.1 netmask 0xffffff00
    inet6 2001:db8:9::1 prefixlen 64
    status: active
en2: flags=8863<UP,BROADCAST,RUNNING,MULTICAST> mtu 1500
    inet 192.0.2.2 netmask 0xffffff00
    status: inactive
down0: flags=2<BROADCAST> mtu 1500
    inet 192.0.2.3 netmask 0xffffff00
IFCONFIG
}
