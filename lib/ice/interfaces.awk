# Darwin ifconfig snapshot to eligible address records, before socket binding.
/^[^ \t]+: flags=/ {
	interface=$1;sub(/:$/,"",interface)
	if(interface!~/^[A-Za-z0-9_.-]+$/)interface=""
	enabled[interface]=($0~/<([^>]*,)?UP(,|>)/&&$0!~/(<|,)LOOPBACK(,|>)/)
	next
}
$1=="status:"&&$2=="inactive" {enabled[interface]=0;next}
$1=="inet"||$1=="inet6" {
	if(interface==""||!enabled[interface]||$0~/(^|[ \t])(deprecated|tentative|duplicated|detached|anycast|optimistic)([ \t]|$)/)next
	family=($1=="inet"?4:6);text=$2;hex=(family==4?host_v4(text):host_v6(text))
	if(hex=="")next
	if(!host_unicast(family,hex))next
	if(family==6){
		split(text,zone,"%");linklocal=(substr(hex,1,3)~/^fe[89ab]$/)
		if(!linklocal&&zone[2]!="")next
		if(linklocal){if(zone[2]!=""&&zone[2]!=interface&&zone[2]!~/^[0-9]+$/)next;text=zone[1] "%" interface}
	}
	prefix=(family==6?-1:0);privacy=0
	for(i=3;i<=NF;i++){
		if($i=="prefixlen")prefix=$(i+1)
		if($i=="temporary")privacy=2
		if($i=="secured"&&!privacy)privacy=1
	}
	if(family==6&&(prefix!~/^[0-9]+$/||prefix>128))next
	if(++n>256){fatal=1;print "Too many interface addresses" > "/dev/stderr";exit 1}
	row[n,"interface"]=interface;row[n,"family"]=family;row[n,"text"]=text
	row[n,"hex"]=hex;row[n,"prefix"]=prefix;row[n,"privacy"]=privacy
}
END{
	if(fatal)exit 1
	for(j=1;j<=n;j++)if(enabled[row[j,"interface"]]&&row[j,"family"]==6&&row[j,"privacy"])private_address=1
	for(i=1;i<=n;i++){
		interface=row[i,"interface"];hex=row[i,"hex"];family=row[i,"family"]
		if(!enabled[interface])continue
		if(family==6&&private_address&&substr(hex,1,3)~/^fe[89ab]$/)continue
		keep=1
		for(j=1;j<=n;j++)if(row[j,"interface"]==interface&&family==6&&row[j,"family"]==6&&row[j,"privacy"]>row[i,"privacy"]&&host_same_prefix(row[j,"hex"],hex,(row[j,"prefix"]<row[i,"prefix"]?row[j,"prefix"]:row[i,"prefix"])))keep=0
		key=interface SUBSEP family SUBSEP hex
		if(keep&&!seen[key]++){
			if(components)host_add(hosts,interface,family,row[i,"text"],hex,row[i,"prefix"],row[i,"privacy"])
			else print interface,family,row[i,"text"],hex,row[i,"prefix"],row[i,"privacy"]
		}
	}
	if(components)host_finish(hosts,components)
}
