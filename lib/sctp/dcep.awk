# RFC 8832 OPEN decoding; optional all_modes enables unordered and partial modes.
function dcep_open(b,n,stream,peer_client,fields,all_modes,    i,label,protocol,kind) {
	for (i in fields) delete fields[i]
	if (stream<0 || stream>65534 || stream!=int(stream) || stream%2!=(peer_client ? 0 : 1)) return 0
	if (n<12 || n!=int(n)) return 0
	for (i=1; i<=n; i++)
		if (!(i in b) || b[i]<0 || b[i]>255 || b[i]!=int(b[i])) return 0
	kind=b[2]%128; if (b[1]!=3 || (all_modes?kind>2:b[2]!=0)) return 0
	label=be_get(b,9,2); protocol=be_get(b,11,2)
	if (n!=12+label+protocol || !utf8_valid(b,13,label) || !utf8_valid(b,13+label,protocol)) return 0
	fields["priority"]=be_get(b,3,2)
	if(all_modes){fields["unordered"]=(b[2]>=128);fields["policy"]=kind;fields["reliability"]=(kind?be_get(b,5,4):0)}
	fields["label"]=""; fields["protocol"]=""
	for (i=13; i<13+label; i++) fields["label"]=fields["label"] sprintf("%c",b[i])
	for (; i<=n; i++) fields["protocol"]=fields["protocol"] sprintf("%c",b[i])
	return 1
}
