BEGIN{
	for(local=0;local<8;local++)for(peer=0;peer<16;peer++){
		lp=local%2;lr=int(local/2)%2;li=int(local/4)%2
		pp=peer%2;rr=int(peer/2)%2;ii=int(peer/4)%2;ff=int(peer/8)%2
		if(ff&&!ii)continue
		interleave=li&&ii
		want=(lp&&pp&&(!interleave||ff)?1:0)+2*(lr&&rr)+4*interleave
		check(assoc_start(active,h,5000,5001,101,10,64,64,0,lp,lr,li)>0,"active start")
		check(idata_extensions(h,active["size"],offered)&&!!offered[64]==li&&!!offered[130]==lr&&!!offered[194]==(li&&lp),"active advertised extensions")
		n=peer_ack(p,pp,rr,ii,ff)
		check(assoc_receive(active,h,p,n,1,r)==100&&flags_match(active,want),"active negotiated flags including PR downgrade")
		check(assoc_listen(listener,5000,5001,64,64,0,lp,lr,li),"passive listen")
		n=peer_init(p,pp,rr,ii,ff)
		check(assoc_offer(listener,p,n,101,10,1,body)==52&&be_get(body,13,2)==want&&listener["state"]=="LISTEN","passive flags sealed without state publication")
		n=echo(listener,body,p)
		check(assoc_cookie_commit(listener,body,p,n,2,r)==16&&flags_match(listener,want),"passive commit binds negotiated flags")
		check(assoc_cookie_commit(listener,body,p,n,3,r)==16&&flags_match(listener,want),"duplicate cookie retains flags")
		cases++
	}
	check(cases==96,"capability matrix size")
	check(assoc_start(active,h,5000,5001,101,10,64,64,0,1,1)>0&&!active["idata-offered"],"old active API defaults to DATA")
	check(assoc_listen(listener,5000,5001,64,64,0,1,1)&&!listener["idata-offered"],"old passive API defaults to DATA")
	check(!assoc_start(active,h,5000,5001,101,10,64,64,0,1,1,2)&&!assoc_listen(listener,5000,5001,64,64,0,1,1,0.5),"invalid interleaving configuration")
	print "PASS: 96 active/passive capability combinations, extension offers, PR downgrade, cookie commit and DATA defaults ("checks" checks)"
}
