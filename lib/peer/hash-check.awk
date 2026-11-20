{for(i=1;i<=NF;i++)bytes[++n]=$i}
END{if(!hash_decode(bytes,n,h)||h["kind"]!=22)exit 1}
