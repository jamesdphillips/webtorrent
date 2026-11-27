set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
. "$LIB_DIR/core/children.sh"
. ./test/listen-port.sh
work=$(mktemp -d /private/tmp/webtorrent-tls-url.XXXXXXXX)
tls= http=
clean(){
 result=$?;trap '' HUP INT TERM
 stop_children "$http" "$tls"
 if [ "$result" = 0 ]&&[ "${KEEP_WORK-no}" != yes ];then rm -rf "$work"
 else printf 'TLS URL work: %s (exit %s)\n' "$work" "$result" >&2;fi
}
trap clean 0
trap 'exit 143' HUP INT TERM
mkdir "$work/www" "$work/temp"
. ./test/https-cert.sh
(cd "$work/www";exec openssl s_server -accept 127.0.0.1:0 -cert "$work/server.pem" -key "$work/server.key" -HTTP -quiet -ign_eof </dev/null >"$work/tls.out" 2>"$work/tls.error") &tls=$!
test_listen_port "$tls" "$work/tls.port";read -r tls_port <"$work/tls.port"
secure=https://127.0.0.1:$tls_port;payload_url=$secure/tiny
printf hi >"$work/payload"
{ printf 'd4:infod6:lengthi2e4:name4:tiny12:piece lengthi16e6:pieces20:';openssl dgst -sha1 -binary "$work/payload";printf 'e8:url-list%s:%se' "${#payload_url}" "$payload_url"; } >"$work/file.torrent"
response(){ printf 'HTTP/1.1 200 OK\r\nContent-Length: %s\r\nConnection: close\r\n\r\n' "$(wc -c <"$1")";cat "$1"; }
response "$work/file.torrent" >"$work/www/metadata"
response "$work/payload" >"$work/www/tiny"
printf 'HTTP/1.1 302 Found\r\nLocation: %s/metadata\r\nContent-Length: 0\r\nConnection: close\r\n\r\n' "$secure" >"$work/www/redirect"
: >"$work/redirect"
status=$(printf '302 Found\r\nLocation: %s/redirect' "$secure")
http_port=$((42000+$$%10000))
dash test/webseed-server.sh "$http_port" "$work/redirect" "$status" "$work/http.port" >"$work/http.out" 2>"$work/http.error" &http=$!
tries=0;until [ -s "$work/http.port" ];do kill -0 "$http";tries=$((tries+1));[ "$tries" -lt 100 ];sleep .05;done
read -r http_port <"$work/http.port"
source=http://127.0.0.1:$http_port/source
https_run(){
 https_ca=$1;shift
 WEBTORRENT_DHT=no TMPDIR=$work/temp CURL_CA_BUNDLE=$https_ca no_proxy=127.0.0.1,localhost \
  "$https_shell" bin/webtorrent "$@" >"$work/out" 2>"$work/error"
}
for https_shell in dash /bin/sh;do
 if https_run "$work/other.pem" info "$source";then exit 1;fi
 [ ! -s "$work/out" ]&&grep -F 'curl: (60)' "$work/error" >/dev/null
 if https_run "$work/ca.pem" info "https://localhost:$tls_port/metadata";then exit 1;fi
 [ ! -s "$work/out" ]&&grep -F 'curl: (60)' "$work/error" >/dev/null
 https_run "$work/ca.pem" info "$source"
 jq -e '.Name=="tiny" and .TotalLength==2' "$work/out" >/dev/null
 https_run "$work/ca.pem" "$source" --stdout
 cmp "$work/payload" "$work/out"
 [ "$(find "$work/temp" -type d|wc -l)" -eq 1 ]
 printf 'PASS: %s trusted HTTP/HTTPS torrent redirects and HTTPS payload; untrusted CA and hostname reject; temporary files retire\n' "$https_shell"
done
