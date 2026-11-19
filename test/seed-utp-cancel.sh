set -eu
export WEBTORRENT_DHT=no
cd "$(dirname "$0")/.."
. ./lib/core/children.sh
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-seed-utp-cancel.XXXXXXXX")
seeder=;held=;manager=
trap 'stop_children "$held" "$seeder" "$manager";rm -rf "$work"' 0
trap 'exit 143' INT HUP TERM
mkdir "$work/seed" "$work/temp"
TMPDIR=$work/temp;export TMPDIR
printf hi > "$work/seed/tiny"
{
    printf 'd6:lengthi2e4:name4:tiny12:piece lengthi16e6:pieces20:'
    openssl dgst -sha1 -binary "$work/seed/tiny"
    printf e
} > "$work/info"
{ printf d4:info;cat "$work/info";printf e; } > "$work/file.torrent"
port=$((62000+$$%2000))
for signal in TERM KILL;do
    rm -f "$work/held.ready"
    dash bin/webtorrent seed "$work/file.torrent" --out "$work/seed" --port "$port" > "$work/out" 2> "$work/error" & seeder=$!
    tries=0
    until grep 'seeding TCP' "$work/error" >/dev/null;do tries=$((tries+1));[ "$tries" -lt 100 ];sleep .1;done
    root=$(dirname "$(find "$work/temp" -name tcp-ready)")
    manager=$(cat "$root/tcp-ready")
    dash test/seed-utp-hold.sh "$port" "$work/info" "$work/held.ready" "$root/udp-pipe" > "$work/held.out" 2> "$work/held.error" & held=$!
    tries=0
    until [ -f "$work/held.ready" ];do tries=$((tries+1));[ "$tries" -lt 200 ];sleep .1;done
    set -- "$root"/utp/slots/*
    slot=$1
    cat "$slot/controller" "$slot/actors" "$root/workers" "$root/ticker-pid" "$root/dht-shared/socket-pid" > "$work/owned"
    kill -"$signal" "$seeder"
    wait "$seeder" 2>/dev/null || :;seeder=
    tries=0
    while :;do
        alive=no
        for pid in "$manager" $(cat "$work/owned");do
            if kill -0 "$pid" 2>/dev/null;then alive=yes;fi
        done
        [ "$alive" = yes ] || break
        tries=$((tries+1));[ "$tries" -lt 100 ];sleep .1
    done
    manager=
    stop_children "$held";held=
    if [ "$signal" = KILL ];then
        "$root/udp-pipe" "$port" </dev/null > "$work/rebound"
        "$root/udp-pipe" listen "$port" /bin/sh -c :
        rm -rf "$root"
    fi
    port=$((port+1))
done
printf 'PASS: CLI seed TERM/KILL closes active uTP, TCP acceptors, application workers, socket and both ports\n'
