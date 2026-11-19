# Shared TCP listener

The native socket helper has two OS-only modes:

```sh
PIPE listen PORT /bin/sh CONTROLLER ROOT
PIPE accept /bin/sh WORKER ROOT
```

`listen` exposes a dual-stack TCP listener as fd 3, then executes the controller. Child acceptors share that socket. `accept` creates its own process group, accepts from fd 3, closes that listener copy, maps the connection to stdin/stdout, and executes the worker. Shell code owns concurrency, deadlines, protocol, and lifecycle. C adds no fork or protocol parser.

Run `dash test/tcp-accept.sh`. Four IPv4/IPv6 peers stay connected together before a release gate; each exchanges all byte values. Busy ports and missing listener descriptors fail; the port can be rebound after shutdown. UDP, DNS, and mutual DTLS checks also pass.

All C remains below 8 KiB. [SDK records](../ref/SOURCES) · [Cost](dependencies.md) · [Seed integration](concurrency.md).
