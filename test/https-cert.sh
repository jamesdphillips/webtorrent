printf '[req]\ndistinguished_name=dn\nx509_extensions=ca\nprompt=no\n[dn]\nCN=webtorrent test CA\n[ca]\nbasicConstraints=critical,CA:true\nkeyUsage=critical,keyCertSign,cRLSign\n' >"$work/ca.cnf"
openssl req -new -x509 -newkey ec -pkeyopt ec_paramgen_curve:P-256 -nodes -days 1 -config "$work/ca.cnf" -keyout "$work/ca.key" -out "$work/ca.pem" >"$work/cert.log" 2>&1
openssl req -new -newkey ec -pkeyopt ec_paramgen_curve:P-256 -nodes -subj /CN=webtorrent-loopback -keyout "$work/server.key" -out "$work/server.csr" >>"$work/cert.log" 2>&1
printf 'basicConstraints=critical,CA:false\nkeyUsage=critical,digitalSignature\nextendedKeyUsage=serverAuth\nsubjectAltName=IP:127.0.0.1\n' >"$work/server.ext"
openssl x509 -req -in "$work/server.csr" -CA "$work/ca.pem" -CAkey "$work/ca.key" -CAcreateserial -days 1 -extfile "$work/server.ext" -out "$work/server.pem" >>"$work/cert.log" 2>&1
openssl req -new -x509 -newkey ec -pkeyopt ec_paramgen_curve:P-256 -nodes -days 1 -config "$work/ca.cnf" -subj /CN=webtorrent-unrelated-CA -keyout "$work/other.key" -out "$work/other.pem" >>"$work/cert.log" 2>&1
