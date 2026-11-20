{for(i=1;i<=NF;i++)b[++n]=$i}
END{
	if(!stun_layout(b,n,a))exit 1
	count=ice_stun_response(r,b,n,code,address,port,unknown)
	if(!count)exit 1
	for(i=1;i<=count;i++)printf "%c",r[i]
}
