set -eu
contact=$1;output=$2;sleeper=
. "$LIB_DIR/core/children.sh"
trap 'stop_children "$sleeper"' 0
trap 'exit 143' INT HUP TERM
for index in 0 1 2 3 4 5 6 7 8 9;do
    [ -d "$contact" ] || break
    /usr/sbin/lsof -nP "$contact/send" >"$output/send-$index.lsof" 2>&1 || :
    for item in owner.status owner.phase stream.status component.status channel.stats app.metrics;do
        [ ! -f "$contact/$item" ] || cp "$contact/$item" "$output/trace-$index-${item##*/}"
    done
    sleep .25 &sleeper=$!;wait "$sleeper";sleeper=
done
