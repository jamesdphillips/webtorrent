{for(i=1;i<=NF;i++)bytes[++n]=$i}
END{
    if(n!=49||bytes[1]!=21)exit 1
    valid=hash_decode(bytes,n,h)
    printf "%d %s %.0f %.0f %.0f %.0f\n",valid,h["root"],h["base"],h["index"],h["length"],h["proof"]
}
