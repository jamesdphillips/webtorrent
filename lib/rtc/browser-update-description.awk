/^m=/{ $2=port;$3=proto "/DTLS/SCTP";print;next }
/^c=/{ print "c=IN " family " " host;next }
/^a=candidate:|^a=connection:|^a=remote-candidates:/{next}
/^a=end-of-candidates/{
 if(proto=="TCP")print "a=connection:existing"
 candidate_port=(tcp=="active"?9:port)
 related=(type=="host"?"":" raddr "(family=="IP4"?"0.0.0.0":"::")" rport 9")
 print "a=candidate:selected 1 " proto " " priority " " host " " candidate_port " typ " type related (tcp=="-"?"":" tcptype "tcp)
 if(kind=="offer"&&role=="controlling")print "a=remote-candidates:1 " remote_host " " remote_port
}
{print}
