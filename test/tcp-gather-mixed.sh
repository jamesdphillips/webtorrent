root=$work/mixed;mkdir "$root";jobs=
# Production host gathering excludes loopback. Stub only the UDP worker;
# retain real TCP listeners and the production gather/restart functions.
actual_ice=$ICE_ROOT;ICE_ROOT=$work/mixed-runtime;mkdir "$ICE_ROOT"
for file in "$actual_ice"/*;do ln -s "$file" "$ICE_ROOT/${file##*/}";done
rm "$ICE_ROOT/base-worker.sh"
ln -s "$PWD/test/tcp-gather-udp.sh" "$ICE_ROOT/base-worker.sh"
export ICE_ROOT
. "$ICE_ROOT/browser-local.sh"
ice_gather_plan(){ printf 'loop 1 UDP 1 %s\n' "${TCP_OWNER_HOST-127.0.0.1}"; }
unset BROWSER_TURN_CONFIG BROWSER_STUN_ENDPOINTS
browser_local_open
check "$(wc -l <"$root/bases"|tr -d ' ')" 4 'mixed UDP and TCP gathering'
check "$(awk 'NR<=2{print NF}' "$root/bases"|tr '\n' ' ')" '4 4 ' 'legacy UDP base format'
check "$(awk 'NR>2{print $5}' "$root/bases"|tr '\n' ' ')" 'active passive ' 'TCP base roles'
for child in $jobs;do kill -0 "$child";done;checks=$((checks+1))
check "$(test -e "$root/base3/owner-pid"&&printf yes||printf no)" no 'virtual active candidate owns no socket'
cp "$root/bases" "$root/active-bases"
. "$ICE_ROOT/browser-restart-input.sh"
password=abcdefghijklmnopqrstuvwx
browser_restart_snapshot
set -- $old_jobs
check "$#" 3 'restart tracks UDP workers and passive listener'
for id in 1 2 4;do : >"$root/base$id/stop";done
stop_children $jobs;jobs=
ICE_ROOT=$actual_ice;export ICE_ROOT
host=${TCP_OWNER_HOST-127.0.0.1}
