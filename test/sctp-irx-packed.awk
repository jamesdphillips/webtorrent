BEGIN{
	# Large decoded chunks exercise string storage beyond the local send MTU.
	check(sctp_irx_init(s,0,2,65536,8),"large receive chunk init")
	check(admit(s,1,0,0,1,1,5536,60000)==1&&!sctp_irx_take(s,0,0,b),"large tail arrives before beginning")
	check(admit(s,0,0,0,0,2,60000,0)==1&&s["used"]==65536&&s["cum"]==1,"large beginning fills exact message limit")
	exact(s,0,0)
	check(!s["used"]&&!s["i-count"],"large decoded fragments retire completely")
	sack(s,1,65536,0,0)
	print "PASS: reordered 60000-byte decoded fragment, every binary value, 64 KiB message limit and restored credit ("checks" checks)"
}
