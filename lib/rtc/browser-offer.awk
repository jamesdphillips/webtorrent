BEGIN{media=0}
{sub(/\r$/,"")}
/^m=/ {if($1!="m=application"||++media>1)bad=1}
/^a=ice-ufrag:/ {u[media]=substr($0,13)}
/^a=ice-pwd:/ {p[media]=substr($0,11)}
/^a=mid:/ {mid=substr($0,7)}
/^a=(sctp-port|max-message-size):/ {
	if(split($0,a,":")!=2||media!=1||seen[a[1]]++||a[2]!~/^(0|[1-9][0-9]*)$/)bad=1
	if(a[1]=="a=sctp-port"){
		if(length(a[2])>5||a[2]+0>65535)bad=1
		port=a[2]+0
	}else maximum=(a[2]=="0"||length(a[2])>5||a[2]+0>65536?65536:a[2]+0)
}
/^a=candidate:/&&tolower($3)=="udp"&&$2==1 {
	f=substr($1,13)
	if(f!~/^[A-Za-z0-9+\/]+$/||length(f)>32||$4<1||$4>2147483647||$4!=int($4)||$6<1||$6>65535||$6!=int($6)||$5!~/^[A-Za-z0-9_.:%-]+$/||$8!~/^(host|srflx|prflx|relay)$/||++n>256){bad=1;next}
	rows[n]=f " " $4 " " $5 " " $6 " " $8
}
END{
	ufrag=(1 in u?u[1]:u[0]);password=(1 in p?p[1]:p[0])
	if(bad||!port||media!=1||!n||ufrag!~/^[A-Za-z0-9+\/]+$/||length(ufrag)<4||length(ufrag)>256||password!~/^[A-Za-z0-9+\/]+$/||length(password)<22||length(password)>256||mid!~/^[A-Za-z0-9_.-]+$/)exit 1
	print port,(maximum?maximum:65536)>(dir "/sctp");print ufrag>(dir "/ufrag");print password>(dir "/password");print mid>(dir "/mid")
	for(i=1;i<=n;i++)print rows[i]
}
