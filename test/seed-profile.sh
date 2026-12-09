if [ ! -r lib/utp/listener.sh ]&&[ ! -r lib/dht/shared.sh ];then
 [ ! -e "$root/udp-socket" ]&&[ ! -e "$root/utp" ]
 grep 'seeding TCP port' "$work/seed.error" >/dev/null
fi
