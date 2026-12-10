{for(i=1;i<=NF;i++)b[++n]=$i}
END{
 if(credential)exit turn_text(b,1,n)<1
	if(!turn_layout(b,n,a)||((32808 in a)&&!stun_fingerprint(b,n,a)))exit 1
	type=be_get(b,1,2);m=type%16;c=int(type/256)%2*2+int(type/16)%2
	if(m!~/^(1|3|4|6|7|8|9)$/||type!=m+(c%2)*16+int(c/2)*256)exit 1
	if(method!=""&&m!=method)exit 1
	tx=bytes_hex(b,9,12);if(transaction!=""&&"x"tx!="x"transaction)exit 1
	for(key in a)if(key<32768&&!index("|1|6|8|9|10|12|13|18|19|20|21|22|23|24|25|26|28|29|30|32|34|","|"key"|"))exit 1
	code=0
	if(c==3){
		at=a[9]
		if(!at||be_get(b,at+2,2)<4||b[at+4]||b[at+5]||b[at+6]<3||b[at+6]>6||b[at+7]>99)exit 1
		code=b[at+6]*100+b[at+7]
	}
	for(key in a){
		at=a[key];len=be_get(b,at+2,2)
		if((key==6||key==20||key==21)&&(len<1||len>763))exit 1
		if((key==6||key==20||key==21)&&(!(chars=turn_text(b,at+4,len,key==21))||key!=6&&chars>127))exit 1
		if(key==10){if(!len||len%2)exit 1;for(i=0;i<len;i+=2)if(be_get(b,at+4+i,2)==26)unknown_df=1}
		if(key==26&&len)exit 1
		if(key==13&&len!=4)exit 1
		if(key==32803){endpoint[key]=turn_plain_address(b,a,key);if(endpoint[key]=="")exit 1}
		if(key==32771){domain=turn_domain(b,at+4,len);if(domain=="")exit 1}
		if(key==18||key==22||key==32){
			endpoint[key]=turn_xor_decode(b,a,key);if(endpoint[key]=="")exit 1
		}
	}
	if(21 in a){
		features=turn_nonce_features(bytes_hex(b,a[21]+4,be_get(b,a[21]+2,2)))
		if(features==-2||(features>=32&&!(32770 in a)))exit 1
	}
	print "CLASS",c;print "METHOD",m;print "TRANSACTION",tx;print "STATUS",code
	print "UNKNOWNDF",unknown_df+0
	print "INTEGRITY",(28 in a?"sha256":8 in a?"sha1":"no")
	for(key in a){
		at=a[key];len=be_get(b,at+2,2);name=""
		if(key==6)name="USERNAME";if(key==20)name="REALM";if(key==21)name="NONCE"
		if(key==32770)name="ALGORITHMS";if(key==29)name="ALGORITHM";if(key==30)name="USERHASH"
		if(key==19)name="DATA"
		if(name!="")print name,bytes_hex(b,at+4,len)
		if(key==13)print "LIFETIME",be_get(b,at+4,4)
		if(key==18)print "PEER",endpoint[key]
		if(key==22)print "RELAY",endpoint[key]
		if(key==32)print "MAPPED",endpoint[key]
		if(key==32803)print "ALTERNATE",endpoint[key]
		if(key==32771)print "DOMAIN",domain
	}
}
