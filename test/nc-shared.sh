set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-nc-shared.XXXXXXXX")
children=
stop() {
    for child in $children; do kill "$child" 2>/dev/null || :; wait "$child" 2>/dev/null || :; done
    children=
}
cleanup() { stop; rm -rf "$work"; }
trap cleanup 0
trap 'exit 130' INT
trap 'exit 143' TERM HUP
base=$((42000+$$%10000))
start() {
    mkdir "$phase/$1"
    dash test/nc-shared-peer.sh "$phase/$1" "$port" "$host" "$2" > "$phase/$1/log" 2>&1 & children="$children $!"
}
wait_data() {
    tries=0
    while :; do
        count=0
        for file in "$phase"/"$1"*/out; do [ ! -s "$file" ] || count=$((count+1)); done
        [ "$count" -eq "$2" ] && return 0
        tries=$((tries+1)); [ "$tries" -lt 100 ] || { printf 'FAIL: shared nc %s: %s of %s sockets received data\n' "$host" "$count" "$2" >&2; return 1; }
        sleep .1
    done
}
round=0
printf 'OS: %s %s\n' "$(sw_vers -productVersion)" "$(uname -m)"
for host in 127.0.0.1 ::1; do
    phase=$work/$round; mkdir "$phase"
    port=$((base+round)); round=$((round+1))
    i=0
    while [ "$i" -lt 4 ]; do start "s$i" listen; i=$((i+1)); done
    i=0
    while [ "$i" -lt 4 ]; do
        file=$phase/s$i/pid
        tries=0
        while [ ! -s "$file" ] || ! /usr/sbin/lsof -nP -a -p "$(cat "$file")" -iTCP -sTCP:LISTEN -t > /dev/null 2>&1; do
            tries=$((tries+1)); [ "$tries" -lt 50 ] || { cat "$phase"/s*/log; exit 1; }; sleep .1
        done
        i=$((i+1))
    done
    i=0
    while [ "$i" -lt 2 ]; do
        start "c$i" connect
        tries=0
        while [ ! -p "$phase/c$i/in" ]; do tries=$((tries+1)); [ "$tries" -lt 50 ]; sleep .1; done
        printf 'client%s\n' "$i" > "$phase/c$i/in"
        if [ "$i" -eq 0 ]; then wait_data s 1; fi
        i=$((i+1))
    done
    for i in 0 1; do
        file=$phase/c$i/pid; tries=0
        while [ ! -s "$file" ] || ! /usr/sbin/lsof -nP -a -p "$(cat "$file")" -iTCP -sTCP:ESTABLISHED -t >/dev/null 2>&1; do
            tries=$((tries+1)); [ "$tries" -lt 50 ]; sleep .1
        done
    done
    sleep 1
    receiving=0; idle=0
    i=0
    while [ "$i" -lt 4 ]; do
        if [ -s "$phase/s$i/out" ]; then
            receiving=$((receiving+1)); printf 'reply\n' > "$phase/s$i/in"
        else
            /usr/sbin/lsof -nP -a -p "$(cat "$phase/s$i/pid")" -iTCP -sTCP:LISTEN -t >/dev/null
            idle=$((idle+1))
        fi
        i=$((i+1))
    done
    [ "$receiving" -eq 1 ] || [ "$receiving" -eq 2 ]
    wait_data c "$receiving"
    printf 'Shared nc %s: established_clients=2 receiving_servers=%s idle_listeners=%s\n' "$host" "$receiving" "$idle"
    for file in "$phase"/*/pid; do kill -0 "$(cat "$file")" 2>/dev/null; done
    stop
        for file in "$phase"/*/pid; do if kill -0 "$(cat "$file")" 2>/dev/null; then exit 1; fi; done
done
printf 'Probe complete; all owned socket processes stopped.\n'
