BEGIN{
	check(sctp_irx_init(s,10,4,32,8),"validation init")
	save(s);check(forward(s,10,0,0,0)==-1&&same(s),"unnegotiated PR is rejected without state mutation")
	s["pr"]=1
	e[1,"sid"]=0;e[1,"unordered"]=0;e[1,"mid"]=0
	e[2,"sid"]=4;e[2,"unordered"]=1;e[2,"mid"]=2
	n=sctp_iforward(p,5000,5000,1,10,e,2);save(s)
	check(sctp_irx_forward(s,p,n,13)==-1&&same(s),"valid then invalid stream entry is atomic")
	e[2,"sid"]=1;e[2,"mid"]=2147483648
	n=sctp_iforward(p,5000,5000,1,10,e,2)
	check(sctp_irx_forward(s,p,n,13)==-1&&same(s),"half-space MID is ambiguous")
	check(forward(s,2147483657,0,0,0)==-1&&same(s),"half-space cumulative TSN is ambiguous")
	check(forward(s,9,0,0,100)==2&&same(s),"duplicate cumulative point ignores changed stream entries")
	check(forward(s,8,0,1,100)==2&&same(s),"older forward is ignored atomically")
	n=sctp_iforward(p,5000,5000,1,10,e,1);p[13]=192;sctp_checksum(p,n)
	check(sctp_irx_forward(s,p,n,13)==-1&&same(s),"DATA FORWARD type cannot enter I-DATA receiver")
	p[13]=194;be_put(p,15,9,2);sctp_checksum(p,n)
	check(sctp_irx_forward(s,p,n,13)==-1&&same(s),"malformed entry stride is atomic")
	check(sctp_rx_init(data_rx,10,4,32),"legacy DATA state");save(data_rx)
	check(sctp_irx_forward(data_rx,p,n,13)==-1&&same(data_rx),"non-I-DATA state is unchanged")
	check(sctp_irx_init(s,4294967295,4,32,8),"wrap init");s["pr"]=1;s["i-next",0,0]=4294967295
	check(receive(s,0,0,0,3,53,65,1)==1,"complete message after wrapped skipped MID")
	check(forward(s,4294967295,0,0,4294967295)==1&&s["cum"]==0&&sctp_irx_next(s,0,0)==0,"MID and cumulative TSN wrap")
	check(sctp_irx_forward_take(s,0,0,b)==1&&b[1]==65&&sctp_irx_next(s,0,0)==1,"wrapped stranded message delivered")
	check(sctp_irx_init(s,10,4,65536,8),"sparse FSN init");s["pr"]=1
	check(receive(s,11,0,0,1,65535,255,1)==1,"one sparse fragment")
	check(forward(s,10,0,0,0)==1&&!s["used"]&&!s["i-count"]&&s["cum"]==11,"drop tracks stored fragments instead of scanning the FSN range")
	check(sctp_irx_init(s,0,4,32,8),"large skip init");s["pr"]=1
	e[1,"sid"]=0;e[1,"unordered"]=1;e[1,"mid"]=2000000000
	e[2,"sid"]=0;e[2,"unordered"]=1;e[2,"mid"]=3
	n=sctp_iforward(p,5000,5000,1,2000000000,e,2)
	check(sctp_irx_forward(s,p,n,13)==1&&s["cum"]==2000000000&&sctp_irx_next(s,0,1)==2000000001,"duplicate entries choose furthest MID without enumerating skipped identities")
	keys=0;for(key in s)keys++
	check(keys<40&&!s["used"]&&!s["i-count"],"large skip has bounded metadata")
	print "I-FORWARD total receive assertions:",checks
}
