set -eu
root=$1;id=$2;mode=$3;gate=$4
work=$root/downloads/$id
trap 'exit 143' INT HUP TERM
printf 'all\n' > "$work/offers"
while :;do
    : > "$work/ready"
    while [ ! -f "$work/task" ];do sleep .01;done
    read -r index expected size < "$work/task"
    printf '%s\n' "$index" >> "$root/reports/$id"
    tries=0
    while :;do
        set -- "$root"/reports/*
        [ "$#" -lt "$gate" ] || break
        tries=$((tries+1));[ "$tries" -lt 500 ];sleep .01
    done
    [ "$mode:$id" != fail:1 ] || exit 1
    cp "$root/data/$index" "$work/piece"
    mv "$work/piece" "$root/pieces/$index"
    rm "$work/task"
done
