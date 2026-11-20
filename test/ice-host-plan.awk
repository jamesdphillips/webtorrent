{
	if(NF!=6||$2!=(NR%2?1:2))exit 1
	if(!($5 in foundation)){foundation[$5]=$1;order[++n]=$5}
	if(foundation[$5]!=$1)exit 1
	if($4!=65536-int((NR+1)/2)||$3!=126*16777216+$4*256+256-$2||seen[$3]++)exit 1
}
END{
	if(NR!=10||n!=5||order[1]!="2001:db8:1::30"||order[2]!="10.0.0.8"||order[3]!="fd00:1::20"||order[4]!="192.0.2.1"||order[5]!="2001:db8:9::1")exit 1
}
