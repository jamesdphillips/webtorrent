{for(i=1;i<=NF;i++)a[++n]=$i}
END{
    for(i=29;i<=n;i++)b[i-28]=a[i]
    if(!utp_decode(b,n-28,h))exit
    id=h["id"];if(h["type"]==4)id=(id+1)%65536
    for(i=1;i<=28;i++)address=address sprintf("%02x",a[i])
    printf "%d %s-%d %s-%d\n",h["type"],address,id,address,(id+1)%65536
}
