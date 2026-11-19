dash test/webseed-server.sh "$tracker_port" "$app_root/tracker" > "$app_root/tracker.out" 2> "$app_root/tracker.error" & tracker=$!
sleep 1
TMPDIR=$app_root/temp bin/webtorrent seed "$app_root/reverse.torrent" --out "$app_root/seed" --port "$seed_port" --no-dht --state "$app_root/state-seed" \
    > "$app_root/seed.out" 2> "$app_root/seed.error" & seeder=$!
tries=0
until grep 'seeding TCP' "$app_root/seed.error" >/dev/null;do
    tries=$((tries+1));[ "$tries" -lt 100 ] && kill -0 "$seeder" 2>/dev/null || { cat "$app_root/seed.error";exit 1; };sleep .1
done
seed_root=$(find "$app_root/temp" -name tcp-ready -exec dirname {} \;)
[ -d "$seed_root" ]
tcp_stopped=$(cat "$seed_root/workers")
set -- $tcp_stopped
[ "$#" -eq 16 ]
kill -STOP $tcp_stopped
[ ! -e "$app_root/receive/bundle" ]
interop_start download-profile "$app_root/receive" "$interop_host" "$app_root/reverse.torrent"
tries=0
until cmp -s "$app_root/seed/bundle/a" "$app_root/receive/bundle/a" && cmp -s "$app_root/seed/bundle/b" "$app_root/receive/bundle/b";do
    tries=$((tries+1));[ "$tries" -lt 1200 ] && kill -0 "$app_pid" 2>/dev/null || { cat "$app_root/app.log" "$app_root/seed.error";exit 1; }
    sleep .1
done
for worker in $tcp_stopped;do
    worker_state=$(ps -o state= -p "$worker")
    case $worker_state in *T*) ;; *) printf 'TCP acceptor was not stopped\n';exit 1 ;; esac
done
cat "$app_root/receive/bundle/a" "$app_root/receive/bundle/b" > "$app_root/reverse-result"
cmp "$app_root/payload" "$app_root/reverse-result"
[ -f "$app_root/file.torrent" ] && [ -f "$app_root/reverse.torrent" ]
