BEGIN{need=-1}
function fail(){bad=1;exit 1}
function present(path,    line,result){result=(getline line <path)>0;close(path);return result}
function packet(    kind,slot,path,j){
	kind=(b[1]<2?"control":"data");slot=out[kind]%32;path=directory "/" kind slot
	if(present(path ".ready")){
		if(kind=="control")fail()
		print ++dropped >(directory "/dropped");close(directory "/dropped");return
	}
	for(j=1;j<=count;j++)printf "%c",b[j] >(path ".body")
	close(path ".body");print stamp >(path ".ready");close(path ".ready");out[kind]++
}
$1=="time"{
	if(ended||NF!=2||$2!~/^[0-9]+$/||$2+0<stamp||$2+0>9007199254740991)fail()
	stamp=$2+0;next
}
$1=="end"{if(NF!=1||ended)fail();ended=1;next}
{
	if(ended||!stamp)fail()
	for(i=1;i<=NF;i++){
		if($i!~/^[0-9]+$/||$i>255)fail()
		if(need<0){
			prefix=prefix*256+$i;header++
			if(header==2){need=prefix;prefix=header=0;if(!need)need=-1}
		}else{
			b[++count]=$i+0
			if(count==need){packet();count=0;need=-1}
		}
	}
}
END{
	if(bad||!ended||header||need>=0){print "TCP framing" >(directory "/failed");exit 1}
	print "closed" >(directory "/ended")
}
