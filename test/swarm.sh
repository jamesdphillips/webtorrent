. "$(dirname "$0")/common.sh"
peer_port=$((40000 + $$ % 10000))
tracker_port=$((peer_port + 1))
http_port=$((peer_port + 2))
announce=http://127.0.0.1:$tracker_port/announce
mkdir "$work/seed"
printf hi >"$work/seed/tiny"
{ printf 'd6:lengthi2e4:name4:tiny12:piece lengthi65536e6:pieces20:'
  openssl dgst -sha1 -binary "$work/seed/tiny"
  printf e
} >"$work/info"
torrent
{ printf 'd8:intervali1e5:peers6:\177\000\000\001'
  octets=$(printf '\\%03o\\%03o' "$((peer_port / 256))" "$((peer_port % 256))")
  printf '%be' "$octets"
} >"$work/peers"
dash "$ROOT/test/http.sh" "$tracker_port" "$work/peers" >"$work/tracker.log" 2>&1 & tracker=$!
dash "$ROOT/test/http.sh" "$http_port" "$work/file.torrent" >"$work/http.log" 2>&1 & server=$!
ready "$tracker_port"
ready "$http_port"
seed
run 0 info "$work/file.torrent"
grep tiny "$work/actual" >/dev/null
run 0 download "$work/file.torrent" --out "$work/out with spaces"
[ ! -s "$work/actual" ]
cmp "$work/seed/tiny" "$work/out with spaces/tiny"
chmod u+w "$work/out with spaces/tiny"
printf xx >"$work/out with spaces/tiny"
run 0 "$work/file.torrent" --out "$work/out with spaces"
cmp "$work/seed/tiny" "$work/out with spaces/tiny"
run 0 "$work/file.torrent" --stdout
cmp "$work/seed/tiny" "$work/actual"
run 0 "http://127.0.0.1:$http_port/file.torrent" --stdout
cmp "$work/seed/tiny" "$work/actual"
hash=$(openssl dgst -sha1 "$work/info" | sed 's/.*= //')
run 0 "magnet:?xt=urn:btih:$hash&tr=http%3A%2F%2F127.0.0.1%3A$tracker_port%2Fannounce" --stdout
cmp "$work/seed/tiny" "$work/actual"
stop "$seeder"; seeder=
mkdir "$work/seed/bundle"
printf hi >"$work/seed/bundle/small"
awk 'BEGIN { for (i=0; i<40960; i++) printf "%c", i%256 }' >"$work/seed/bundle/large"
cat "$work/seed/bundle/small" "$work/seed/bundle/large" >"$work/payload"
{ printf 'd5:filesld6:lengthi2e4:pathl5:smalleed6:lengthi40960e4:pathl5:largeeee4:name6:bundle12:piece lengthi65536e6:pieces20:'
  openssl dgst -sha1 -binary "$work/payload"
  printf e
} >"$work/info"
torrent
seed
run 0 "$work/file.torrent" --stdout
cmp "$work/seed/bundle/large" "$work/actual"
run 0 "$work/file.torrent" --out "$work/multi"
cmp "$work/seed/bundle/small" "$work/multi/bundle/small"
cmp "$work/seed/bundle/large" "$work/multi/bundle/large"
run 1
run 1 --bogus
run 1 "$work/file.torrent" --out
run 1 "$work/file.torrent" --out . --stdout
run 1 info "$work/file.torrent" --stdout
run 1 "$work/file.torrent" "$work/file.torrent"
run 1 "$work/file.torrent" -- "$work/file.torrent"
run 1 "$work/missing.torrent" --stdout
[ ! -s "$work/actual" ]
printf 'PASS: local torrent, URL, magnet, files, bytes, and errors\n'
