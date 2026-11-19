# Current rows: connection owner, compact endpoint hex. State: sent endpoints.
function valid(ep){return ep~/^[0-9a-f]+$/ && (length(ep)==12 || length(ep)==36)}
function bytes(hex,    i,n,j){
	for(i=1;i<=length(hex);i+=2){n=0;for(j=i;j<i+2;j++)n=n*16+index("0123456789abcdef",substr(hex,j,1))-1;printf "%c",n}
}
function field(name,hex){if(hex!=""){printf "%d:%s%d:",length(name),name,length(hex)/2;bytes(hex)}}
BEGIN{
	while((getline ep < state)>0){if(!valid(ep)){bad=1;exit 1};old[ep]=1}
	close(state)
}
{
	if(NF!=2 || !valid($2)){bad=1;exit 1}
	if($1==owner)self[$2]=1;else current[$2]=1
}
END{
	if(bad)exit 1
	for(ep in self)delete current[ep]
	for(ep in old)if(!(ep in current) && drops++<50){
		if(length(ep)==12)drop4=drop4 ep;else drop6=drop6 ep
		delete old[ep];changed=1
	}
	for(ep in current)if(!(ep in old) && adds++<50){
		if(length(ep)==12)add4=add4 ep;else add6=add6 ep
		old[ep]=1;changed=1
	}
	if(changed){
		printf "d";field("added",add4);field("added6",add6)
		field("dropped",drop4);field("dropped6",drop6);printf "e"
	}
	printf "%s","" > next_state
	for(ep in old)print ep > next_state
	close(next_state)
}
