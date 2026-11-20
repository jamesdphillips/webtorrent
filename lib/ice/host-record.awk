{for(i=1;i<=NF;i++){if($i<0||$i>255||$i!=int($i))bad=1;b[++n]=$i}}
END{
	if(component<1||component>256||component!=int(component)||preference<0||preference>65535||preference!=int(preference)||length(foundation)<1||length(foundation)>32||foundation!~/^[A-Za-z0-9+\/]+$/)exit 1
	if(bad||n!=56||(b[2]!=2&&b[2]!=30)||b[1]!=(b[2]==2?16:28)||b[29]!=b[1]||b[30]!=b[2])exit 1
	family=(b[2]==2?4:6);start=(family==4?5:9);width=(family==4?4:16)
	for(i=start;i<start+width;i++){if(b[i]!=b[28+i])exit 1;hex=hex sprintf("%02x",b[i])}
	if(!host_unicast(family,hex))exit 1
	if(family==6)for(i=28;i>=25;i--){if(b[i]!=b[28+i])exit 1;scope=scope*256+b[i]}
	if(family==6&&substr(hex,1,3)~/^fe[89ab]$/&&!scope)exit 1
	port=b[31]*256+b[32];if(port<1)exit 1
	if(family==4)ip=b[33] "." b[34] "." b[35] "." b[36]
	else for(i=1;i<=32;i+=4)ip=ip (i>1?":":"") substr(hex,i,4)
	priority=126*16777216+preference*256+256-component
	print family ":" hex ":" port ":" scope+0 > endpoint;close(endpoint)
	printf "candidate:%s %d udp %.0f %s %d typ host\n",foundation,component,priority,ip,port
}
