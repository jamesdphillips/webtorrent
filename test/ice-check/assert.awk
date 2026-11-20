function check(value,label) {
	if(!value){failed=1;print "FAIL: " label > "/dev/stderr";exit 1}
	checks++
}
END{if(!failed)print "PASS: " scenario " (" checks " checks)"}
