$1=="REALM"{realm=$2}
$1=="NONCE"{nonce=$2}
$1=="ALGORITHMS"{algorithms=$2;present=1}
END{
	if(realm==""||nonce=="")exit 1
	features=turn_nonce_features(nonce)
	if(features== -2)exit 1
	if(features>=0){
		if(features>=32&&!present)exit 1
		anonymous=int(features/16)%2
	}
	selected="legacy"
	if(present){
		selected=""
		for(at=1;at<=length(algorithms);){
			if(at+7>length(algorithms))exit 1
			id=ice_hex_byte(algorithms,at)*256+ice_hex_byte(algorithms,at+2)
			size=ice_hex_byte(algorithms,at+4)*256+ice_hex_byte(algorithms,at+6)
			if(at+8+int((size+3)/4)*8>length(algorithms)+1)exit 1
			if(!size&&id==2)selected=2
			else if(!size&&id==1&&selected=="")selected=1
			at+=8+int((size+3)/4)*8
		}
		if(selected=="")exit 1
	}
	print "REALM",realm;print "NONCE",nonce
	print "SELECTION",selected;print "ANONYMOUS",anonymous+0
	if(present)print "ALGORITHMS",algorithms
}
