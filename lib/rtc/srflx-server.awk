# Internal explicit endpoint list: validate all rows before choosing the first family match.
{
	if(NF!=1||NR>16||!ice_endpoint_valid($1)){bad=1;next}
	split($1,e,":");split(base_endpoint,h,":")
	if(!server&&e[1]==h[1]){
		server=$1;port=e[3]
		if(e[1]==4)for(i=1;i<=8;i+=2)ip=ip (i>1?".":"") ((index("0123456789abcdef",substr(e[2],i,1))-1)*16+index("0123456789abcdef",substr(e[2],i+1,1))-1)
		else {for(i=1;i<=32;i+=4)ip=ip (i>1?":":"") substr(e[2],i,4);if(e[4])ip=ip "%" e[4]}
	}
}
END{if(bad)exit 1;if(server)print server,ip,port}
