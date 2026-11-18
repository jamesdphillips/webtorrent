# A cached bootstrap can restart on the same address with a fresh node ID.
mkdir "$work/a2" "$work/d"
: > "$work/a2/bootstrap"; : > "$work/d/bootstrap"
replacement=x$(openssl rand -hex 20)
start_worker "$work/a2" '' "$replacement" "$target" 0 "$server_port" & worker_a=$!
tries=0
until [ -s "$work/a2/port" ]; do tries=$((tries+1));[ "$tries" -lt 50 ];sleep .1;done
start_worker "$work/d" "$work/cache" "x$(openssl rand -hex 20)" "$target" 0 & worker_b=$!
tries=0
until grep "^$replacement " "$work/d/routes" > /dev/null 2>&1; do tries=$((tries+1));[ "$tries" -lt 100 ];sleep .1;done
stop_worker "$worker_b" "$work/d";worker_b=
stop_worker "$worker_a" "$work/a2";worker_a=
grep "^$replacement " "$work/cache" > /dev/null
