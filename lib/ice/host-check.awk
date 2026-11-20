{
	if(NR!=1||NF!=1)exit 1
	family=(index($0,":")?6:4);hex=(family==6?host_v6($0):host_v4($0))
	if(!host_unicast(family,hex))exit 1
	if(family==6&&((substr(hex,1,3)~/^fe[89ab]$/)!=!!index($0,"%")))exit 1
}
END{if(NR!=1)exit 1}
