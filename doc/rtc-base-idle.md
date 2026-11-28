# UDP base idle traffic

The [UDP](glossary.md#udp) writer does not rearm native polling while idle. Expiry records could queue ahead of real packets in the [framed pipe](transport-io.md), delaying [consent](glossary.md#consent) and [DTLS](glossary.md#dtls) startup.

The writer still checks outgoing queues and mapping keepalives. On stop, it sends one wakeup. The reader acknowledges it, then stops its writer, including a blocked send. A closed pipe ends an intentional stop; an unexpected closure still fails. Parent and consent guards remain active. The 30-second consent limit and transaction timeouts are unchanged. [RFC 7675](../ref/os-transport/rfc7675.txt).

[Real-socket checks](../test/base-idle.sh) idle for two seconds, require zero timeout records before an exact payload, then check stop and actor retirement in both shells. [Pressure checks](../test/base-pressure.sh) pause the reader with a blocked sender. [Full checks](checks.md).
