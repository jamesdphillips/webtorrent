BEGIN{
    h["kind"]=21;h["root"]=root;h["base"]=base;h["index"]=start;h["length"]=count;h["proof"]=proof
    if(!hash_header(bytes,h))exit 1
    for(i=1;i<=49;i++)printf "%c",bytes[i]
}
