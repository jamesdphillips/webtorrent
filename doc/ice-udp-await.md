# Learning an initial UDP peer

Both [ICE](glossary.md#ice) roles can learn a [peer-reflexive candidate](glossary.md#peer-reflexive-candidate) from an authenticated incoming check. [RFC 8445 section 7.3](../ref/os-transport/rfc8445.txt) does not restrict this to controlled agents or passive TCP listeners.

A controlling [UDP](glossary.md#udp) agent previously needed a passive [TCP](glossary.md#tcp) listener to wait for an unknown peer. That guard is removed. Candidate limits, local ownership and transaction checks remain. Hostname resolution still precedes initial receipt.

`dash test/ice-await.sh` checks both shells, both IP families and both roles with absent or wrong-family candidates. Real sockets reject bad authentication and unowned local endpoints, then verify peer learning, validation and nomination. Authenticated responses from the wrong socket fail their check. [Actual Safari CLI metadata](../ref/os-transport/safari-cli-await-proof.json) verifies this path separately.
