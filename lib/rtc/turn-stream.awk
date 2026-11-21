function fail(){bad=1;exit 1}
function present(path,    line,result){result=(getline line <path)>0;close(path);return result}
function packet(    kind,slot,path,i){
	if(b[1]>=64||b[5]!=33||b[6]!=18||b[7]!=164||b[8]!=66)fail()
	kind=(b[1]==0&&b[2]==23?"data":"control");slot=out[kind]%32
	path=directory "/" kind slot
	if(present(path ".ready")){
		if(kind=="control")fail()
		print ++dropped >(directory "/dropped");close(directory "/dropped");return
	}
	for(i=1;i<=count;i++)printf "%c",b[i] >(path ".body")
	close(path ".body");print stamp >(path ".ready");close(path ".ready");out[kind]++
}
$1=="time"{
	if(NF!=2||$2!~/^[0-9]+$/||$2+0<stamp||$2+0>9007199254740991)fail()
	stamp=$2+0;next
}
$1=="end"{if(NF!=1||ended)fail();ended=1;next}
{
	if(ended||!stamp)fail()
	for(i=1;i<=NF;i++){
		if($i!~/^[0-9]+$/||$i>255)fail()
		b[++count]=$i+0
		if(count==4){length_field=b[3]*256+b[4];if(length_field%4)fail();size=20+length_field}
		if(count>=20&&count==size){packet();count=0}
	}
}
END{
	if(bad||!ended||count){print "stream framing" >(directory "/failed");exit 1}
	print "closed" >(directory "/ended")
}
