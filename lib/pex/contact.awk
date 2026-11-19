# A native 28-byte sockaddr, rendered by od, becomes compact endpoint hex.
{for(i=1;i<=NF;i++)a[++n]=$i}
END{
	if(port!=""){if(port<1 || port>65535 || port!=int(port))exit 1;a[3]=int(port/256);a[4]=port%256}
	if(n!=28 || a[3]*256+a[4]==0)exit 1
	if(a[2]==2){at=5;width=4;if(!a[5] || a[5]>=224)exit 1}
	else if(a[2]==30){
		at=9;width=16
		if(a[9]==255 || (a[9]==254 && a[10]>=128 && a[10]<192))exit 1
		for(i=25;i<=28;i++)if(a[i])exit 1
		for(i=9;i<=24;i++)nonzero+=a[i]
		if(!nonzero)exit 1
	}else exit 1
	if(format=="host"){
		if(width==16)printf "["
		for(i=at;i<at+width;i+=(width==4?1:2)){
			if(i>at)printf "%s",(width==4?".":":")
			if(width==4)printf "%d",a[i];else printf "%x",a[i]*256+a[i+1]
		}
		if(width==16)printf "]"
		print "";exit
	}
	for(i=at;i<at+width;i++)printf "%02x",a[i]
	printf "%02x%02x\n",a[3],a[4]
}
