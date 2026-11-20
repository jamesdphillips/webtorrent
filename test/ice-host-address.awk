function check(ok,message){if(!ok){print "FAIL: " message > "/dev/stderr";exit 1}checks++}
BEGIN{
	check(host_v4("192.0.2.1")=="c0000201","IPv4 octets")
	check(host_v4("01.2.3.4")==""&&host_v4("256.0.0.1")=="","ambiguous/oversized IPv4")
	check(host_v6("::1")=="00000000000000000000000000000001","compressed IPv6")
	check(host_v6("2001:db8:0:0:0:0:0:1")=="20010db8000000000000000000000001","expanded IPv6")
	check(host_v6("::ffff:192.0.2.1")=="00000000000000000000ffffc0000201","mapped literal")
	check(host_v6("fe80::1%en0")=="fe800000000000000000000000000001","zone separation")
	check(host_v6("fe80::1%")=="","empty zone")
	check(host_v6("1::2::3")==""&&host_v6("1:::2")==""&&host_v6(":1:2:3:4:5:6:7")=="","malformed compression")
	check(host_same_prefix("20010db8000000000000000000000001","20010db800000000ffffffffffffffff",64),"matching prefix")
	check(!host_same_prefix("20010db8000000000000000000000001","20010db8000000010000000000000001",64),"different prefix")
	check(host_same_prefix("2","3",3)&&!host_same_prefix("2","4",3),"partial nibble")
	check(!host_unicast(4,"7f000001")&&!host_unicast(4,"e0000001")&&!host_unicast(6,host_v6("fec0::1")),"forbidden hosts")
	print "PASS: host address parsing, forbidden hosts, zones and prefix boundaries (" checks " checks)"
}
