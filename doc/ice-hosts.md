# Host addresses

The [ICE](glossary.md#ice) host library plans macOS interface addresses, then binds chosen addresses to real ports. The [current controller](rtc.md) uses these bound hosts.

`ice_host_plan COMPONENTS` reads `ifconfig -a` text on stdin. `ice_gather_plan COMPONENTS` takes a live snapshot. Both print [foundation](glossary.md#ice), component, priority, local preference, address and interface. Plans are bounded to 256 candidates and interleave IPv6/IPv4.

`ice_host_open DIR ADDRESS COMPONENT PREFERENCE FOUNDATION` reserves one socket and writes `candidate` and `endpoint` in a new directory. It retains the socket until `udp_close`; close it before opening another.

Address filters follow [RFC 8445 §5.1](../ref/os-transport/rfc8445.txt). Temporary addresses rank first. Treating Apple's `secured` flag ahead of unmarked addresses is conservative local policy, not proof of privacy. [Dual-stack guidance](../ref/os-transport/rfc8421.txt).
