mkdir "$work/temp"
TMPDIR=$work/temp;export TMPDIR
for signal in TERM KILL;do
    bin/webtorrent "$work/file.torrent" --out "$work/destination" > "$work/out" 2> "$work/error" & client=$!
    children="$children $client"
    tries=0
    while :;do
        set -- "$barrier"/*
        [ "$#" -lt 2 ] || break
        tries=$((tries+1));[ "$tries" -lt 100 ] || { cat "$work/error";exit 1; };sleep .1
    done
    root=$(find "$work/temp" -path '*/downloads/1/pid')
    root=${root%/downloads/1/pid}
    workers=$(cat "$root"/downloads/*/pid | tr '\n' ' ')
    ps -axo pid=,ppid= > "$work/processes"
    owned=$(awk -v roots="$workers" '
        BEGIN{n=split(roots,a," ");for(i=1;i<=n;i++)own[a[i]]=1}
        {parent[$1]=$2}
        END{
            do{added=0;for(pid in parent)if(!own[pid] && own[parent[pid]]){own[pid]=1;added=1}}while(added)
            for(pid in own)if(own[pid])print pid
        }' "$work/processes")
    [ "$(printf '%s\n' "$owned" | wc -l)" -ge 6 ]
    kill -"$signal" "$client";wait "$client" 2>/dev/null || :
    tries=0
    while :;do
        alive=no
        for pid in $owned;do if kill -0 "$pid" 2>/dev/null;then alive=yes;fi;done
        [ "$alive" = yes ] || break
        tries=$((tries+1));[ "$tries" -lt 100 ] || { cat "$work/error";exit 1; };sleep .1
    done
    [ ! -s "$work/out" ] && [ ! -e "$work/destination" ]
    if [ "$signal" = TERM ];then [ ! -d "$root" ];fi
    wait "$first_server" 2>/dev/null || :;wait "$last_server" 2>/dev/null || :
    children=$tracker_server
    rm -rf "$root";rm "$barrier"/*
    [ "$signal" = TERM ] || break
    dash test/peer-server.sh "$first" "$work/payload" 20000 first stall "$barrier" & first_server=$!;children="$children $first_server"
    dash test/peer-server.sh "$last" "$work/payload" 20000 last stall "$barrier" & last_server=$!;children="$children $last_server"
    sleep 1
done
printf 'PASS: outgoing TCP workers, readers, sockets, and watchers stop after TERM and launcher death\n'
