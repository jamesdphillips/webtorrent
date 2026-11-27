set -eu
cd "$(dirname "$0")/.."
. test/tcp-owner-setup.sh
. test/tcp-owner-transfer.sh
awk 'BEGIN{for(i=0;i<65535;i++)printf "%c",(i?i%256:23)}' >"$native/data"
awk 'BEGIN{for(i=0;i<20;i++)printf "%c",i}' >"$native/control"
printf '\027' >"$native/one"
for round in 1 2;do
 native_open "$round"
 for item in control data one;do
  lane=in;[ "$item" != control ]||lane=stun
  native_transfer "$native/a$round" "$native/b$round" "$native/$item" "$lane"
  native_transfer "$native/b$round" "$native/a$round" "$native/$item" "$lane"
 done
 native_close
 printf 'PASS: native TCP owner %s connection %s, endpoint identity, 65556 binary bytes each direction and EOF\n' "$host" "$round"
done
wait "$listener";listener=
"$udp_binary" listen bind /bin/sh -c : <"$native/server.address"
printf 'PASS: listener and owned connection processes retire and release the original port\n'
