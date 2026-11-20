. "$(dirname "$0")/stun-fixture.sh"
ICE_KEY=VOkJxbRl1RmTxUk/WvJxBt;export ICE_KEY LIB_DIR
if [ "$#" -eq 0 ];then
    for shell in dash /bin/sh;do for signal in TERM KILL;do
        ICE_OWNER_SHELL=$shell dash test/ice-packet-job.sh "$signal"
    done;done
    exit 0
fi
. "$LIB_DIR/core/children.sh"
signal=$1;owner= filter= crypto= actors=
cleanup(){
    [ -z "$crypto" ] || kill -KILL "$crypto" 2>/dev/null || :
    stop_children "$owner" "$filter"
    rm -rf "$work"
}
trap cleanup 0
trap 'exit 143' INT HUP TERM
mkdir "$work/bin" "$work/temp";mkfifo "$work/hold"
TMPDIR=$work/temp;ICE_PROBE=$work;PATH=$work/bin:$PATH;export TMPDIR ICE_PROBE PATH
printf '#!/bin/sh\necho "$$" > "$ICE_PROBE/crypto"\nIFS= read -r hold <&8\n' > "$work/bin/openssl"
chmod +x "$work/bin/openssl"
sed -n '1p' "$work/vectors" | awk '{for(i=2;i<=NF;i++)printf "%c",$i}' > "$work/input"
"${ICE_OWNER_SHELL-dash}" -c '
    exec 8<>"$1/hold"
    /bin/sh -c '\''. "$LIB_DIR/ice/packet.sh";ice_crypto_exec auth "$ICE_KEY"'\'' < "$1/input" > "$1/output" & child=$!
    echo "$child" > "$1/filter"
    wait "$child"
    IFS= read -r hold <&8
' owner "$work" & owner=$!
tries=0
until [ -s "$work/crypto" ];do tries=$((tries+1));[ "$tries" -lt 1000 ];kill -0 "$owner";sleep .01;done
filter=$(cat "$work/filter");crypto=$(cat "$work/crypto")
[ "$(ps -o ppid= -p "$crypto" | tr -d ' ')" = "$filter" ]
# Immediate owned-filter children are observed for disappearance, never tree-killed.
actors=$(ps -axo pid=,ppid= | awk -v root="$filter" '$2==root{print $1}')
kill -STOP "$crypto"
tries=0
while :;do
    path=$(find "$TMPDIR" -name job -type f)
    if [ -n "$path" ] && [ -s "$path" ] && [ "$(cat "$path")" = "$crypto" ];then break;fi
    tries=$((tries+1));[ "$tries" -lt 100 ];sleep .01
done
kill -"$signal" "$filter"
tries=0
while :;do
    lingering=no
    for actor in "$filter" $actors;do if kill -0 "$actor" 2>/dev/null;then lingering=yes;fi;done
    [ "$(find "$TMPDIR" -type d | wc -l)" -eq 1 ] || lingering=yes
    [ "$lingering" = yes ] || break
    tries=$((tries+1));[ "$tries" -lt 40 ] || { printf 'FAIL: packet job survived filter %s\n' "$signal" >&2;exit 1; }
    sleep .1
done
filter=;crypto=
kill -0 "$owner";[ ! -s "$work/output" ]
printf 'PASS: %s packet filter %s retires paused native job and leaves caller alive\n' "$ICE_OWNER_SHELL" "$signal"
