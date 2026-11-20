set -eu
V2_PROJECT=${V2_PROJECT-$(cd "$(dirname "$0")/../.." && pwd)}
V2_TEST_DIR=$V2_PROJECT/test/v2;export V2_PROJECT V2_TEST_DIR
. "$V2_TEST_DIR/common.sh"
cd "$V2_PROJECT"
LIB_DIR=${MERKLE_TEST_LIB_DIR-$PWD/lib};export LIB_DIR
if [ "$#" -eq 0 ];then
    for signal in TERM KILL;do dash "$V2_TEST_DIR/proof-job-check.sh" "$signal";done
    exit 0
fi
. "$LIB_DIR/core/children.sh"
signal=$1
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-merkle-job.XXXXXXXX")
owner=;filter=;crypto=;actors=
cleanup(){
    [ -z "$crypto" ] || kill -KILL "$crypto" 2>/dev/null || :
    for actor in "$owner" "$filter" $actors;do
        [ "$actor" = "$crypto" ] || stop_children "$actor"
    done
    rm -rf "$work"
}
trap cleanup 0
trap 'exit 143' INT HUP TERM
mkdir "$work/bin" "$work/temp"
mkfifo "$work/hold"
TMPDIR=$work/temp;MERKLE_PROBE=$work;PATH=$work/bin:$PATH
export TMPDIR MERKLE_PROBE PATH
printf '#!/bin/sh\necho "$$" > "$MERKLE_PROBE/crypto"\nIFS= read -r hold <&8\n' > "$work/bin/openssl"
chmod +x "$work/bin/openssl"
awk 'BEGIN{for(i=0;i<64;i++)printf "%c",0}' > "$work/input"
/bin/sh -c '
    exec 8<>"$1/hold"
    /bin/sh -c '\''. "$LIB_DIR/merkle/root.sh";merkle_exec 0 1 proof 0 2 0 0000000000000000000000000000000000000000000000000000000000000000'\'' < "$1/input" > "$1/output" & child=$!
    echo "$child" > "$1/filter"
    wait "$child"
    IFS= read -r hold <&8
' owner "$work" & owner=$!
tries=0
until [ -s "$work/crypto" ];do
    tries=$((tries+1));[ "$tries" -lt 1000 ];kill -0 "$owner";sleep .01
done
filter=$(cat "$work/filter");crypto=$(cat "$work/crypto")
[ "$(ps -o ppid= -p "$crypto" | tr -d ' ')" = "$filter" ]
actors=$(ps -axo pid=,ppid= | awk -v root="$filter" '{parent[$1]=$2}END{for(pid in parent)if(parent[pid]==root||parent[parent[pid]]==root)print pid}')
kill -STOP "$crypto"
if :;then
    tries=0
    while :;do
        path=$(find "$TMPDIR" -name job -type f)
        if [ -n "$path" ] && [ -s "$path" ] && [ "$(cat "$path")" = "$crypto" ];then break;fi
        tries=$((tries+1));[ "$tries" -lt 100 ];sleep .01
    done
fi
kill -"$signal" "$filter"
tries=0
while :;do
    lingering=no
    for actor in "$filter" $actors;do if kill -0 "$actor" 2>/dev/null;then lingering=yes;fi;done
    [ "$(find "$TMPDIR" -type d | wc -l)" -eq 1 ] || lingering=yes
    [ "$lingering" = yes ] || break
    tries=$((tries+1))
    if [ "$tries" -ge 30 ];then printf 'FAIL: hashing job or state survived filter %s\n' "$signal" >&2;exit 1;fi
    sleep .1
done
filter=;crypto=;actors=
kill -0 "$owner"
[ ! -s "$work/output" ]
printf 'PASS: filter %s stops its paused hashing job and guards, clears state, and leaves its caller alive\n' "$signal"
