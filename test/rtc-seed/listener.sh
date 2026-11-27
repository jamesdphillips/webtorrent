set -eu
hub=$1;jobs=
. "$LIB_DIR/core/children.sh"
. "$LIB_DIR/core/clock.sh"
. "$PROJECT_TEST_ROOT/listen-port.sh"
trap 'stop_children $jobs' 0
trap 'exit 143' HUP INT TERM
test_listen_port "$$" "$hub/port"
roles="seed download1";[ "$RTC_SEED_CLIENTS" != 2 ]||roles="$roles download2"
for role in $roles;do
 root=$hub/$role;mkdir "$root"
 "$hub/clock" accept "$peer_shell" "$RTC_SEED_TEST_DIR/handler.sh" "$root" &child=$!
 jobs="$jobs $child"
 limit=$(($(transport_now "$hub/clock")+180000))
 until [ -f "$root/started.json" ];do
  kill -0 "$child";[ "$(transport_now "$hub/clock")" -lt "$limit" ];sleep .02
 done
done
for child in $jobs;do wait "$child";done
jobs=
: >"$hub/complete"
