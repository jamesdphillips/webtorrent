BEGIN{init(1);now=3600000;app_tick();check(emitted>0,"idle association must send a reachability probe")}
