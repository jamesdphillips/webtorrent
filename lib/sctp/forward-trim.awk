function pr_rx_same(s,a,b){
    return s["sid",a]==s["sid",b]&&int(s["flags",a]/4)==int(s["flags",b]/4)&&(s["flags",a]>=4||s["ssn",a]==s["ssn",b])
}
# Inspect whole contiguous runs before mutation. Missing edges at/below CUM expire.
function pr_rx_trim(s,cum,want,drop,    chunks,visited,key,t,left,right,prior,following,run,count,i,partial,expire,sid,seq){
    for(key in s)if(index(key,"len" SUBSEP)==1)chunks[substr(key,length("len" SUBSEP)+1)+0]=1
    for(t in chunks){
        if(t in visited)continue
        left=t
        while(int(s["flags",left]/2)%2==0){
            prior=(left+4294967295)%4294967296
            if(!(prior in chunks))break
            if(s["flags",prior]%2||!pr_rx_same(s,left,prior))return 0
            left=prior
        }
        partial=(int(s["flags",left]/2)%2==0)
        expire=partial&&pr_old((left+4294967295)%4294967296,cum)
        right=left;count=0
        while(1){
            run[++count]=right;visited[right]=1
            if(s["flags",right]%2)break
            following=(right+1)%4294967296
            if(!(following in chunks)){partial=1;if(pr_old(following,cum))expire=1;break}
            if(int(s["flags",following]/2)%2||!pr_rx_same(s,right,following))return 0
            right=following
        }
        sid=s["sid",left];seq=s["ssn",left]
        if(partial&&s["flags",left]<4&&(sid in want)&&(seq-s["next",sid]+65536)%65536<=(want[sid]-s["next",sid]+65536)%65536)expire=1
        if(partial&&expire)for(i=1;i<=count;i++)drop[run[i]]=1
        for(i=1;i<=count;i++)delete run[i]
    }
    return 1
}
