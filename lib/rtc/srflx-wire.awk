# Unauthenticated gathering only; never use these responses as ICE consent.
{for(i=1;i<=NF;i++)b[++n]=$i}
END{
	if(nonce!~/^[a-f0-9]+$/||length(nonce)!=24)exit 1
	if(mode=="request"||mode=="indication"){
		for(i=1;i<=28;i++)b[i]=0
		be_put(b,1,(mode=="request"?1:17),2);be_put(b,3,8,2);be_put(b,5,554869826,4)
		for(i=1;i<=12;i++)b[8+i]=(index("0123456789abcdef",substr(nonce,2*i-1,1))-1)*16+index("0123456789abcdef",substr(nonce,2*i,1))-1
		be_put(b,21,32808,2);be_put(b,23,4,2)
		be_put(b,25,xor32(crc32(b,20,3988292384,0),1398035790),4)
		for(i=1;i<=28;i++)printf "%c",b[i]
		exit
	}
	if(!stun_layout(b,n,a)||"x"bytes_hex(b,9,12)!="x"nonce||((32808 in a)&&!stun_fingerprint(b,n,a)))exit 1
	if(be_get(b,1,2)!=257&&be_get(b,1,2)!=273)exit 1
	if(ice_unknown(a,out))exit 1
	if(be_get(b,1,2)==273){
		at=a[9]
		if(!at||be_get(b,at+2,2)<4||b[at+4]||b[at+5]||b[at+6]<3||b[at+6]>6||b[at+7]>99)exit 1
		print "ERROR",b[at+6]*100+b[at+7];exit
	}
	port=stun_mapped(b,a,address)
	if(port<1)exit 1
	family=(address[0]==1?4:6)
	for(i=1;i<=(family==4?4:16);i++)hex=hex sprintf("%02x",address[i])
	endpoint=ice_endpoint(family,hex,port,0)
	if(endpoint=="")exit 1
	if(family==4)ip=address[1] "." address[2] "." address[3] "." address[4]
	else for(i=1;i<=32;i+=4)ip=ip (i>1?":":"") substr(hex,i,4)
	print "MAPPED",endpoint,ip,port
}
