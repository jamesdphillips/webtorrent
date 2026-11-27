# Remote channel close

The byte-stream adapter owns one data channel. It consumes CLOSE after earlier binary output is delivered, stops blocked input and requests [SCTP](glossary.md#sctp) association shutdown. Pending unsent input keeps its failure marker. Output reaches EOF after shutdown and writer retirement.

`dash test/rtc-stream-reset.sh` drives production workers, real cookie jobs and the stream adapter through regular files and pipes. It pauses only its owned output writer and holds input open. CLOSE must wait for output delivery. The test then checks all binary bytes, stopped input, EOF and graceful shutdown.

Arguments select `yes`/`no` interleaving and `reset`/`association` closure. The default suite covers all eight packet-mode/closure/shell cases. The old reset path exits with `1 delivery`.

No [DTLS](glossary.md#dtls), [ICE](glossary.md#ice) or browser interoperability is claimed. [Reset](sctp-reset.md) · [Profile gaps](sctp-work.md).
