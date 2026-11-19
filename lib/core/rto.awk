# Smoothed RTT and variance; callers exclude retransmitted packet samples.
function rto_sample(s,rtt,low,high,granularity,    error){
	if(rtt<0 || low<=0 || high<low || granularity<0)return 0
	if(!("srtt" in s)){s["srtt"]=rtt;s["var"]=rtt/2}
	else{
		error=s["srtt"]-rtt;if(error<0)error=-error
		s["var"]=0.75*s["var"]+0.25*error
		s["srtt"]=0.875*s["srtt"]+0.125*rtt
	}
	if(!s["var"])s["var"]=granularity
	s["rto"]=rto_value(s,low,high)
	return 1
}
function rto_value(s,low,high,    value){
	value=s["srtt"]+4*s["var"]
	return value<low?low:(value>high?high:value)
}
