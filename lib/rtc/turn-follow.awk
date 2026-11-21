BEGIN{
	if(!ice_endpoint_valid(source)||!ice_endpoint_valid(target)||hops!~/^[0-9]+$/||hops>=8||now!~/^[0-9]+$/||now>9007199254740991){bad=1;exit 1}
	split(source,s,":");split(target,t,":")
	if(source==target||s[1]!=t[1]||t[4]!=0){bad=1;exit 1}
	if(t[1]==4){first=ice_hex_byte(t[2],1);if(first==0||first>=224){bad=1;exit 1}}
	else if(t[2]=="00000000000000000000000000000000"||substr(t[2],1,2)=="ff"){bad=1;exit 1}
}
{
	if(NF!=2||++records>32||$1!~/^[0-9]+$/||$1>now||!ice_endpoint_valid($2)){bad=1;next}
	if(now-$1<300000)seen[$2]=$1
}
END{
	if(bad||(target in seen))exit 1
	seen[source]=now;seen[target]=now
	for(endpoint in seen)printf "%.0f %s\n",seen[endpoint],endpoint
}
