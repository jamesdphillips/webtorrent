BEGIN{
	check(sctp_irx_init(s,0,65535,4194304,1024,256),"full reactor byte budget")
	for(fsn=0;fsn<64;fsn++)for(sid=0;sid<64;sid++){
		len=(fsn==63?1023:1024)
		check(admit(s,64*fsn+sid,sid,0,fsn,(fsn?0:2),len,1024*fsn)==1,"64 interleaved partial messages")
	}
	check(s["used"]==4194240&&s["i-count"]==64&&s["cum"]==4095,"every stream holds 65535 bytes with 64 bytes free")
	sack(s,4095,64,0,0)
	for(sid=63;sid>=0;sid--){
		check(admit(s,4159-sid,sid,0,64,1,1,65535)==1,"one-byte tail fits remaining credit")
		exact(s,sid,0)
	}
	check(!s["used"]&&!s["i-count"]&&s["cum"]==4159,"all payload and message storage drain")
	sack(s,4159,4194304,0,0)
	print "PASS: full 4 MiB budget, 64 nearly-complete messages, one-byte tails and exact binary delivery ("checks" checks)"
}
