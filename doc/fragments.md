# Fragment test

For the [Safari check](browser-check.md), set `BROWSER_REPLY_BYTES=16384` both when emitting the client code and when running `test/browser-transport.sh`. Safari sends a 16 KiB pattern after receiving the native four-byte message. `DIR/verified` contains `16384` only after every byte passes reassembly checks and a final ACK is sent.

The probe advertises a 64 KiB message limit, binds UDP to the advertised local address, and watches relay exits. It acknowledges partial receipt so the sender can keep sending. Its polling ACK timing is still a test limitation.

`dash test/browser-receive.sh` replays the saved [Safari trace](../ref/os-transport/safari-fragment-trace.hex). It checks all payload bytes, duplicate suppression, incremental ACK output, and rejection of a wrong expected size. The live run also kept one ICE path and drained the browser's send buffer. [Source records](../ref/UPSTREAM).
