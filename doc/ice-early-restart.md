# Restart lease checks

The native [ICE](glossary.md#ice) restart fixture keeps a real [DTLS](glossary.md#dtls)/[SCTP](glossary.md#sctp) channel open while new candidates are exchanged.

Independent signed requests must receive replies before the new answer and during a held candidate lookup. At each wait, both prior [consent](glossary.md#consent) expiration values must strictly advance and their endpoint tuples stay fixed; marker counts alone do not prove renewal. Exact duplex bytes continue on the prior route.

After applying the answer, the fixture briefly holds new-generation successes with their original socket/base context. Old leases and bytes must keep advancing before selection; then held packets resume unchanged. No production timer changes. Normal restart, association identity, graceful close and owner retirement checks remain.

Initial cases capture process identities before stop and at first live observation. Retirement fails only while start identity and fixture ownership still match.
