{for(i=1;i<=NF;i++)b[++n]=$i}
END{
	if(n!=28||(b[2]!=2&&b[2]!=30))exit 1
	at=(b[2]==2?5:9);len=(b[2]==2?4:16)
	printf "%d:",(b[2]==2?4:6)
	for(i=at;i<at+len;i++)printf "%02x",b[i]
	if(b[2]==30)for(i=28;i>=25;i--)scope=scope*256+b[i]
	print ":" b[3]*256+b[4] ":" scope+0
}
