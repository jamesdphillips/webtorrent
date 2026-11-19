# Launcher death must close the listener and every owned worker/tracker job.
cp "$work/payload" "$work/seed/tiny"
rm -f "$work/held.ready"
"$seed_shell" bin/webtorrent seed "$work/file.torrent" --out "$work/seed" --port "$port" > "$work/seed.out" 2> "$work/seed.error" & seeder=$!
tries=0
until grep 'seeding TCP' "$work/seed.error" >/dev/null;do tries=$((tries+1));[ "$tries" -lt 100 ];sleep .1;done
root=$(dirname "$(find "$work/temp" -name tcp-ready)")
controller=$(cat "$root/tcp-ready")
workers=$(cat "$root/workers")
ticker=$(cat "$root/ticker-pid")
dash test/seed-hold-client.sh "$port" "$work/info" "$work/held.ready" "$work/hello" > "$work/held.log" 2>&1 & held=$!
tries=0
until [ -f "$work/held.ready" ];do tries=$((tries+1));[ "$tries" -lt 100 ];sleep .1;done
kill -KILL "$seeder";wait "$seeder" 2>/dev/null || :;seeder=
tries=0
while kill -0 "$controller" 2>/dev/null;do tries=$((tries+1));[ "$tries" -lt 100 ];sleep .1;done
for pid in $workers "$ticker";do if kill -0 "$pid" 2>/dev/null;then exit 1;fi;done
for pid in $workers;do if kill -0 -- "-$pid" 2>/dev/null;then exit 1;fi;done
wait "$held" || :;held=
"$root/udp-pipe" listen "$port" /bin/sh -c :
