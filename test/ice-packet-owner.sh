set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib;ICE_KEY=VOkJxbRl1RmTxUk/WvJxBt;export LIB_DIR ICE_KEY
if [ "$#" -eq 0 ];then
    for shell in dash /bin/sh;do for mode in exec public cancel filter;do
        ICE_OWNER_SHELL=$shell dash test/ice-packet-owner.sh "$mode"
    done;done
    exit 0
fi
. "$LIB_DIR/core/children.sh"
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-ice-owner.XXXXXXXX")
mkdir "$work/temp";TMPDIR=$work/temp;export TMPDIR
owner= wrapper= filter= reader= actors=
trap 'stop_children "$owner" "$wrapper" "$filter" "$reader";exec 9>&-;rm -rf "$work"' 0
trap 'exit 143' INT HUP TERM
mkfifo "$work/input";exec 9<>"$work/input"
"${ICE_OWNER_SHELL-dash}" -c '
    if [ "$2" = exec ] || [ "$2" = filter ];then
        /bin/sh -c '\''. "$LIB_DIR/ice/packet.sh";ice_crypto_exec auth "$ICE_KEY"'\'' < "$1/input" > "$1/output" & child=$!
    else
        . "$LIB_DIR/ice/packet.sh"
        ice_auth "$ICE_KEY" < "$1/input" > "$1/output" & child=$!
    fi
    printf "%s\n" "$child" > "$1/filter"
    wait "$child";result=$?
    if [ "$2" = cancel ] || [ "$2" = filter ];then IFS= read -r hold <&9;else exit "$result";fi
' owner "$work" "$1" & owner=$!
tries=0
until [ -s "$work/filter" ];do tries=$((tries+1));[ "$tries" -lt 100 ];sleep .01;done
wrapper=$(cat "$work/filter")
tries=0
while :;do
    path=$(find "$TMPDIR" -name job -type f)
    if [ -n "$path" ] && [ -s "$path" ];then
        candidate_reader=$(cat "$path")
        case $candidate_reader in ''|*[!0-9]*) ;; *)
            candidate_pid=$(ps -o ppid= -p "$candidate_reader" | tr -d ' ')
            case $candidate_pid in ''|*[!0-9]*) ;; *)
                if [ "$candidate_pid" -gt 1 ] && { [ "$candidate_pid" = "$wrapper" ] || [ "$(ps -o ppid= -p "$candidate_pid" | tr -d ' ')" = "$wrapper" ]; };then
                    filter=$candidate_pid;reader=$candidate_reader;break
                fi ;;
            esac ;;
        esac
    fi
    tries=$((tries+1));[ "$tries" -lt 100 ];sleep .01
done
kill -0 "$filter";kill -0 "$reader"
# Observe only immediate children of our live filter. This list is never killed.
actors=$(ps -axo pid=,ppid= | awk -v root="$filter" '$2==root{print $1}')
if [ "$1" = cancel ] || [ "$1" = filter ];then kill -KILL "$wrapper"
else kill -KILL "$owner";wait "$owner" 2>/dev/null || :;owner=;fi
tries=0
while :;do
    lingering=no
    for actor in "$filter" "$wrapper" "$reader" $actors;do if kill -0 "$actor" 2>/dev/null;then lingering=yes;fi;done
    [ "$(find "$TMPDIR" -type d | wc -l)" -eq 1 ] || lingering=yes
    [ "$lingering" = yes ] || break
    tries=$((tries+1));[ "$tries" -lt 40 ] || { printf 'FAIL: ICE packet actors survived cancellation\n' >&2;exit 1; }
    sleep .1
done
filter=;wrapper=;reader=
if [ "$1" = cancel ] || [ "$1" = filter ];then kill -0 "$owner";fi
[ ! -s "$work/output" ]
printf 'PASS: %s %s packet cancellation retires filter, input and observed guards\n' "$ICE_OWNER_SHELL" "$1"
