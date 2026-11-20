set -eu
V2_PROJECT=${V2_PROJECT-$(cd "$(dirname "$0")/../.." && pwd)}
V2_TEST_DIR=$V2_PROJECT/test/v2;export V2_PROJECT V2_TEST_DIR
. "$V2_TEST_DIR/common.sh"
LIB_DIR="$V2_PROJECT/lib";export LIB_DIR
. "$LIB_DIR/core/children.sh"
work=$(mktemp -d /tmp/webtorrent-proof-cancel.XXXXXXXX)
mkdir "$work/temp"
TMPDIR=$work/temp;export TMPDIR
owner=;wrapper=;filter=;reader=;actors=;stage=
cleanup(){
    [ -z "$reader" ] || kill -KILL "$reader" 2>/dev/null || :
    stop_children "$owner" "$wrapper" "$filter" $actors
    [ -z "$stage" ] || rm -rf "$stage"
    rm -rf "$work"
}
trap cleanup 0
trap 'exit 143' INT HUP TERM
mkfifo "$work/input" "$work/hold"
exec 9<>"$work/input"
/bin/sh -c '
    exec 8<>"$1/hold"
    . "$LIB_DIR/merkle/root.sh";. "$LIB_DIR/merkle/proof.sh"
    v2_proof 0 0 2 0 1 0000000000000000000000000000000000000000000000000000000000000000 < "$1/input" > "$1/output" & child=$!
    echo "$child" > "$1/filter"
    wait "$child"
    IFS= read -r hold <&8
' owner "$work" & owner=$!
tries=0
until [ -s "$work/filter" ];do tries=$((tries+1));[ "$tries" -lt 100 ];sleep .01;done
wrapper=$(cat "$work/filter")
tries=0
while :;do
    pair=$(ps -axo pid=,ppid=,comm= | awk -v root="$wrapper" '
        {parent[$1]=$2;name[$1]=$3}
        END{for(pid in parent)if((parent[pid]==root||parent[parent[pid]]==root)&&(name[pid]=="cat"||name[pid]=="dd"||name[pid]~/\/(cat|dd)$/)){print pid,parent[pid];exit}}')
    if [ -n "$pair" ];then read -r reader filter <<EOF
$pair
EOF
        break
    fi
    tries=$((tries+1));[ "$tries" -lt 100 ];sleep .01
done
path=$(lsof -a -p "$reader" -d 1 -Fn | awk 'substr($0,1,1)=="n"{print substr($0,2)}')
case $path in
    /private/tmp/webtorrent-v2-proof.*/input|/tmp/webtorrent-v2-proof.*/input|"$TMPDIR"/webtorrent-merkle.*/input|/private"$TMPDIR"/webtorrent-merkle.*/input) stage=${path%/*} ;;
    *) printf 'FAIL: unexpected proof input stage: %s\n' "$path" >&2;exit 1 ;;
esac
actors=$(ps -axo pid=,ppid= | awk -v root="$filter" '{parent[$1]=$2}END{for(pid in parent)if(parent[pid]==root||parent[parent[pid]]==root)print pid}')
kill -KILL "$filter"
tries=0
while :;do
    lingering=no
    for actor in "$wrapper" "$filter" "$reader" $actors;do if kill -0 "$actor" 2>/dev/null;then lingering=yes;fi;done
    [ ! -d "$stage" ] || lingering=yes
    [ "$lingering" = yes ] || break
    tries=$((tries+1))
    if [ "$tries" -ge 30 ];then printf 'FAIL: proof input reader or state survived filter SIGKILL\n' >&2;exit 1;fi
    sleep .1
done
kill -0 "$owner"
[ ! -s "$work/output" ]
wrapper=;filter=;reader=;actors=;stage=
printf 'PASS: proof filter SIGKILL retires its blocked input, guards and private state while its caller stays alive\n'
