BEGIN{if(!ws_init(s,m,0,65536))exit 1}
{for(i=1;i<=NF;i++)p[++n]=$i}
END{
    if(!(size=ws_send(s,1,p,n,mask,out)))exit 1
    for(i=1;i<=size;i++)printf "%c",out[i]
}
