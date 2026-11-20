set -eu
V2_PROJECT=${V2_PROJECT-$(cd "$(dirname "$0")/../.." && pwd)}
V2_TEST_DIR=$V2_PROJECT/test/v2;export V2_PROJECT V2_TEST_DIR
. "$V2_TEST_DIR/common.sh"
cd "$V2_PROJECT"
LIB_DIR="$V2_PROJECT/lib";export LIB_DIR
if [ "$#" -eq 0 ];then
    for mode in exec public cancel filter;do dash "$V2_TEST_DIR/proof-owner-check.sh" "$mode";done
    exit 0
fi
. "$LIB_DIR/core/children.sh"
work=$(mktemp -d /tmp/webtorrent-merkle-owner.XXXXXXXX)
mkdir "$work/temp"
TMPDIR=$work/temp;export TMPDIR
owner=;wrapper=;filter=;reader=;actors=
cleanup(){
    stop_children "$owner" "$wrapper" "$filter" "$reader" $actors
    exec 9>&-
    rm -rf "$work"
}
trap cleanup 0
trap 'exit 143' INT HUP TERM
mkfifo "$work/input"
exec 9<>"$work/input"
"${MERKLE_OWNER_SHELL-dash}" -c '
    if [ "$2" = exec ] || [ "$2" = filter ];then
        /bin/sh -c '\''. "$LIB_DIR/merkle/root.sh";merkle_exec 0 1 proof 0 2 0 0000000000000000000000000000000000000000000000000000000000000000'\'' < "$1/input" > "$1/output" & child=$!
    else
        . "$LIB_DIR/merkle/root.sh";. "$LIB_DIR/merkle/proof.sh"
        v2_proof 0 0 2 0 1 0000000000000000000000000000000000000000000000000000000000000000 < "$1/input" > "$1/output" & child=$!
    fi
    printf "%s\n" "$child" > "$1/filter"
    wait "$child"
    result=$?
    printf "%s\n" "$result" > "$1/job-status"
    if [ "$2" = cancel ] || [ "$2" = filter ];then IFS= read -r hold <&9;else exit "$result";fi
' owner "$work" "${1-exec}" & owner=$!
tries=0
until [ -s "$work/filter" ];do tries=$((tries+1));[ "$tries" -lt 100 ];sleep .01;done
wrapper=$(cat "$work/filter")
tries=0
while :;do
    pair=$(ps -axo pid=,ppid=,comm= | awk -v wrapper="$wrapper" '
        {parent[$1]=$2;name[$1]=$3}
        END{for(pid in parent)if((name[pid]=="dd"||name[pid]~/\/dd$/) && (parent[pid]==wrapper||parent[parent[pid]]==wrapper)){print pid,parent[pid];exit}}')
    if [ -n "$pair" ];then read -r reader filter <<EOF
$pair
EOF
        break
    fi
    tries=$((tries+1));[ "$tries" -lt 100 ];sleep .01
done
expected=3;[ "$filter" = "$wrapper" ] || expected=4
tries=0
while :;do
    graph=$(ps -axo pid=,ppid= | awk -v root="$filter" '
        {parent[$1]=$2}
        END{n=0;for(pid in parent)if(parent[pid]==root)n++;printf "%d",n
        for(pid in parent)if(parent[pid]==root||parent[parent[pid]]==root)printf " %s",pid;print ""}')
    if [ "${graph%% *}" -ge "$expected" ];then actors=${graph#* };break;fi
    tries=$((tries+1));[ "$tries" -lt 100 ];sleep .01
done
if [ "${1-exec}" = cancel ] || [ "${1-exec}" = filter ];then kill -KILL "$wrapper"
else
    kill -KILL "$owner"
    result=0;wait "$owner" || result=$?;owner=
    [ "$result" -gt 128 ]
fi
tries=0
while :;do
    lingering=no
    for actor in "$filter" "$wrapper" "$reader" $actors;do
        if kill -0 "$actor" 2>/dev/null;then lingering=yes;fi
    done
    [ "$(find "$TMPDIR" -type d | wc -l)" -eq 1 ] || lingering=yes
    [ "$lingering" = yes ] || break
    tries=$((tries+1))
    if [ "$tries" -ge 30 ];then printf 'FAIL: Merkle actors or state survived cancellation\n' >&2;exit 1;fi
    sleep .1
done
filter=
if [ "${1-exec}" = cancel ] || [ "${1-exec}" = filter ];then kill -0 "$owner";fi
if kill -0 "$wrapper" 2>/dev/null;then exit 1;fi
wrapper=
if kill -0 "$reader" 2>/dev/null;then exit 1;fi
reader=
actors=
[ ! -s "$work/output" ]
[ "$(find "$TMPDIR" -type d | wc -l)" -eq 1 ]
printf 'PASS: %s cancellation stops the blocked Merkle filter, wrapper and input reader\n' "${1-exec}"
