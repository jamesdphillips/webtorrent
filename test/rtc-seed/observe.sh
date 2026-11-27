set -eu
base=$1;owner=$2;nap=
. "$LIB_DIR/core/children.sh"
. "$PROJECT_TEST_ROOT/rtc-failure-snapshot.sh"
trap 'stop_children "$nap"' 0
trap 'exit 143' HUP INT TERM
while kill -0 "$owner" 2>/dev/null;do
 for log in "$base/seed-tmp/"*/rtc-seed.log;do
  [ ! -s "$log" ]||cp "$log" "$base/seed-manager.log" 2>/dev/null||:
 done
 for side in seed client;do
  for failed in "$base/$side-tmp/"*/rtc*/last-failed "$base/$side-tmp/"*/rtc*/*/last-failed;do
   [ -f "$failed/peer" ]||continue
   read -r token result <"$failed/peer"||continue
   case $token in ''|*[!0-9]*) continue;;esac
   target=$base/$side-failure/$token
   [ ! -f "$target/snapshot" ]||continue
   [ -f "$failed/owner.phase" ]||continue
   rtc_failure_snapshot "$failed" "$target"||continue
   : >"$target/snapshot"
  done
 done
 sleep .1 &nap=$!;wait "$nap"||exit;nap=
done
