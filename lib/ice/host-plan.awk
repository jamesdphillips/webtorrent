function host_add(h,interface,family,text,hex,prefix,privacy,    i) {
	i=++h["n"];h[i,"interface"]=interface;h[i,"family"]=family
	h[i,"text"]=text;h[i,"hex"]=hex;h[i,"privacy"]=privacy
}
function host_finish(h,components,    i,j,n,key,foundation,serial,rank,pref,component,privacy,family,at,next_family) {
	n=h["n"]
	if(components<1||components>256||components!=int(components))exit 1
	if(n*components>256){print "Too many host candidates" > "/dev/stderr";exit 1}
	for(i=1;i<=n;i++){
		key=h[i,"family"] SUBSEP h[i,"hex"]
		if(substr(h[i,"hex"],1,3)~/^fe[89ab]$/&&h[i,"family"]==6)key=key SUBSEP h[i,"interface"]
		if(!(key in foundation))foundation[key]="h" ++serial
		h[i,"foundation"]=foundation[key]
	}
	for(privacy=2;privacy>=0;privacy--)for(i=1;i<=n;i++)if(h[i,"privacy"]==privacy)h[h[i,"family"],"order",++h[h[i,"family"],"count"]]=i
	next_family=6
	for(rank=1;rank<=n;rank++){
		family=next_family
		if(h[family,"at"]>=h[family,"count"])family=(family==6?4:6)
		i=h[family,"order",++h[family,"at"]];next_family=(family==6?4:6)
		pref=65536-rank
		for(component=1;component<=components;component++)printf "%s %d %.0f %d %s %s\n",h[i,"foundation"],component,126*16777216+pref*256+256-component,pref,h[i,"text"],h[i,"interface"]
	}
}
