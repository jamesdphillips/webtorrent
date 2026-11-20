set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
. "$LIB_DIR/utp/listener.sh"
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-utp-controller.XXXXXXXX")
controller=;body=;actors=;reader=
cleanup() {
    stop_children "$body" "$controller" $actors "$reader"
    rm -rf "$work"
}
trap cleanup 0
trap 'exit 143' INT HUP TERM
utp_root=$work/session
mkdir "$utp_root"
utp_pool_application() { exec cat; }
utp_pool_actors > "$work/output" 2> "$work/error" & controller=$!
tries=0
until [ -f "$utp_root/actors-ready" ] && [ -s "$utp_root/input-pid" ];do
    tries=$((tries+1));[ "$tries" -lt 1000 ];kill -0 "$controller";sleep .01
done
actors=$(cat "$utp_root/actors")
reader=$(cat "$utp_root/input-pid")
set -- $actors
body=$(ps -o ppid= -p "$1" | tr -d ' ')
if [ "$body" != "$controller" ];then
    printf 'Controller PID %s owns wrapper; actor parent is %s\n' "$controller" "$body" >&2
    exit 1
fi
for actor in $actors;do
    [ "$(ps -o ppid= -p "$actor" | tr -d ' ')" = "$controller" ]
done
printf '%s\n' "$controller" > "$utp_root/controller"
utp_pool_remove
for actor in "$controller" $actors "$reader";do
    if kill -0 "$actor" 2>/dev/null;then printf 'Session process remains: %s\n' "$actor" >&2;exit 1;fi
done
controller=;body=;actors=;reader=
[ ! -d "$utp_root" ]
printf 'PASS: session removal stops the actual uTP controller and all blocked actors while its parent stays alive\n'
