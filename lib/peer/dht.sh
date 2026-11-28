if [ -r "$LIB_DIR/dht/client.sh" ];then . "$LIB_DIR/dht/client.sh"
else
 . "$LIB_DIR/native/datagram.sh"
 . "$LIB_DIR/core/clock.sh"
 dht_stop(){ dht_pid=; }
 dht_start(){ return 1; }
 dht_peers(){ return 1; }
 dht_port(){ return 1; }
 dht_hint(){ :; }
fi
