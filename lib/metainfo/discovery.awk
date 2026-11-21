function tracker_url(node,    url,at) {
	b_quote(node); url=b_text(node)
	at=index(url,":"); url=tolower(substr(url,1,at)) substr(url,at+1)
	if (url~/^(https?|udp|wss?):\/\// && url!~/[[:cntrl:][:space:]]/ && !tracker_seen[url]++)
		print url > (plan_dir "/trackers")
}
function tracker_plan(    node,tier,i,j,url) {
	printf "%.0f\n",total > (plan_dir "/total")
	printf "%s","" > (plan_dir "/trackers")
	printf "%s","" > (plan_dir "/nodes")
	node=b_field[root,"nodes"]
	for(i=1;b_type[node]=="l" && i<=b_count[node] && i<=32;i++) {
		tier=b_item[node,i];j=b_item[tier,2]
		if(b_type[tier]!="l" || b_count[tier]!=2 || b_type[j]!="i" || b_value[j]<1 || b_value[j]>65535)continue
		j=b_item[tier,1];if(b_type[j]!="s")continue
		url=b_text(j);if(url!~/^[A-Za-z0-9_.:%-]+$/)continue
		gsub(/%/,"%25",url)
		print "udp://" (index(url,":")?"[" url "]":url) ":" b_value[b_item[tier,2]] > (plan_dir "/nodes")
	}
	node=b_field[root,"announce"]
	if (node) tracker_url(node)
	node=b_field[root,"announce-list"]
	if (node) {
		if (b_type[node]!="l") b_fail("invalid tracker tiers")
		for (i=1;i<=b_count[node];i++) {
			tier=b_item[node,i]
			if (b_type[tier]!="l") b_fail("invalid tracker tier")
			for (j=1;j<=b_count[tier];j++) tracker_url(b_item[tier,j])
		}
	}
}
