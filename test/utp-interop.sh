set -eu
cd "$(dirname "$0")/.."
[ "${WEBTORRENT_INTEROP-no}" = yes ] || { printf 'SKIP: set WEBTORRENT_INTEROP=yes for installed Transmission checks\n';exit 0; }
app=/Applications/Transmission.app
app_binary=$app/Contents/MacOS/Transmission
[ -x "$app_binary" ] || { printf 'SKIP: no installed Transmission app\n';exit 0; }
if ps -axo comm= | awk -v app="$app_binary" '$0==app{found=1}END{exit !found}';then
    printf 'SKIP: quit Transmission before its isolated interoperability check\n';exit 0
fi
expected_version=$(plutil -extract CFBundleGetInfoString raw -o - "$app/Contents/Info.plist")
interop_interface=$(/sbin/route -n get default | awk '/interface:/{print $2;exit}')
interop_host=$(/usr/sbin/ipconfig getifaddr "$interop_interface")
[ -n "$interop_host" ] || exit 1
umask 077
app_root=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-utp-interop.XXXXXXXX")
. ./lib/core/children.sh
. ./test/transmission-profile.sh
. ./test/transmission-app.sh
app_pid=;app_client=;app_guard=;app_backed=no;seeder=;tracker=;tcp_stopped=
trap interop_close 0
trap 'exit 143' INT HUP TERM
printf '%s\n' "$$" > "$app_root/owner"
printf 'Interop work: %s\n' "$app_root"
tracker_port=$((42000+$$%10000));app_port=$((tracker_port+1));seed_port=$((tracker_port+2))
for port in "$tracker_port" "$app_port" "$seed_port";do
    if /usr/sbin/lsof -nP "-i:$port" >/dev/null 2>&1;then printf 'Test port is occupied: %s\n' "$port";exit 1;fi
done
. ./test/utp-interop-fixture.sh
interop_backup
interop_start seed-profile "$app_root/seed" 127.0.0.1 "$app_root/file.torrent"
for family in tcp ipv4 ipv6;do
    transport=utp;endpoint=127.0.0.1:$app_port
    case $family in tcp) transport=tcp ;; ipv6) endpoint=[::1]:$app_port ;; esac
    bin/webtorrent info "magnet:?xt=urn:btih:$hash&x.pe=$endpoint" --transport "$transport" --no-dht --state "$app_root/state" \
        > "$app_root/metadata-$family.json" 2> "$app_root/client.log" & app_client=$!
    interop_wait
    jq -e --arg hash "$hash" '.InfoHash==$hash and .Name=="bundle"' "$app_root/metadata-$family.json" >/dev/null
done
bin/webtorrent "magnet:?xt=urn:btih:$hash&x.pe=127.0.0.1:$app_port" --transport utp --no-dht --state "$app_root/state" --out "$app_root/output" \
    > "$app_root/download.out" 2> "$app_root/client.log" & app_client=$!
interop_wait
cat "$app_root/output/bundle/a" "$app_root/output/bundle/b" > "$app_root/result"
cmp "$app_root/payload" "$app_root/result"
stop_children "$app_pid";app_pid=
. ./test/utp-interop-reverse.sh
version=$(plutil -extract CFBundleGetInfoString raw -o - "$app/Contents/Info.plist")
[ "$version" = "$expected_version" ] || { printf 'App version changed during the test\n' >&2;exit 1; }
printf 'PASS: Transmission %s, IPv4/IPv6 metadata, binary cross-file uTP in both directions, TCP acceptors stopped\n' "$version"
