function walk(node,depth,    i,key,value,size,hash,layer,n,j,remaining,take,height,blocks,path){
    for(i=1;i<=b_count[node];i++){
        key=b_key[node,i];value=b_item[node,i]
        if(b_length[key]){parts[depth]=key;walk(value,depth+1);continue}
        size=b_uint(b_field[value,"length"])
        hash=b_hex(b_field[value,"pieces root"])
        layer=b_hex(layers[hash]);remaining=size
        height=base
        if(size<=piece){
            blocks=int(size/16384)+(size%16384!=0);n=1;height=0
            while(n<blocks){n*=2;height++}
        }
        path=""
        for(j=1;j<depth;j++)path=path (j>1?"/":"") safe_part(parts[j])
        printf "%.0f\t%.0f\t%s\n",file++,size,path > (dir "/files")
        for(j=0;remaining;j++){
            take=(remaining>piece?piece:remaining)
            printf "%.0f %.0f %.0f %d %s\n",next_piece++,offset,take,height,(size>piece?substr(layer,j*64+1,64):hash) > (dir "/map")
            offset+=take;remaining-=take
        }
    }
}
END{
    root=b_parse(0);info=b_field[root,"info"]
    piece=b_uint(b_field[info,"piece length"]);n=piece;base=0
    while(n>16384){n/=2;base++}
    node=b_field[root,"piece layers"]
    for(i=1;i<=b_count[node];i++)layers[b_hex(b_key[node,i])]=b_item[node,i]
    walk(b_field[info,"file tree"],1)
}
