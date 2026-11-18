dht_token() {
    dht_digest=$(openssl dgst -sha256 -mac HMAC -macopt "hexkey:$1" "$dht_dir/ip") || return 1
    dht_digest=${dht_digest##* }
    case $dht_digest in *[!0123456789abcdef]*) return 1 ;; esac
    [ "${#dht_digest}" -eq 64 ] || return 1
    printf 'x%.16s\n' "$dht_digest"
}
dht_tokens() {
    if [ -z "${dht_secret-}" ] || [ "$(($2-dht_issued))" -ge 300000 ]; then
        dht_previous=
        if [ -n "${dht_secret-}" ] && [ "$(($2-dht_issued))" -lt 600000 ]; then dht_previous=$dht_secret; fi
        dht_secret=$(openssl rand -hex 32) || return 1
        dht_issued=$2
    fi
    od -An -v -tu1 "$1" | awk '
        {for(i=1;i<=NF;i++)b[++n]=$i}
        END {
            if(n!=28 || (b[2]!=2 && b[2]!=30))exit 1
            s=b[2]==2?5:9;c=b[2]==2?4:16
            for(i=s;i<s+c;i++)printf "%c",b[i]
        }' > "$dht_dir/ip" || return 1
    dht_current_token=$(dht_token "$dht_secret") || return 1
    dht_previous_token=
    if [ -n "$dht_previous" ]; then dht_previous_token=$(dht_token "$dht_previous") || return 1; fi
}
