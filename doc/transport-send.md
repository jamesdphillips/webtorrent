# OS send processing

The [transport helper](transport-io.md) uses an explicit OS completion for each frame. It waits before reading the next frame. The first wait retains the 60-second connection limit; later waits follow OS write progress. They do not wait for a peer acknowledgment.

The prior [idempotent](glossary.md#idempotent) override allowed internal replay and suppressed send callbacks. The [SDK header hash](../ref/os-transport/sdk-header-hashes.txt) pins `connection.h`, whose send-completion and idempotent-content comments define that distinction. One completion block is kept for the process lifetime.

Send errors return status 3. Receive errors also wake a pending send wait. A blocked input read still needs parent supervision. [SCTP](glossary.md#sctp) keeps its separate in-flight window; the helper changes no protocol retry rules.

[Evidence](../ref/os-transport/send-completion-proof.json). This prepares record correlation for MTU probes; correlation and PMTU search are not yet implemented.
