# TURN text boundaries

[TURN](glossary.md#turn) files hold already [OpaqueString](glossary.md#opaquestring)-prepared [UTF-8](glossary.md#utf-8), not arbitrary human text. No automatic normalization or full Unicode-class enforcement is implemented.

`turn_client_init` snapshots bounded username/password files, admits syntax/control bytes and retains exact values. `turn_fields` rejects malformed username/realm text before publishing fields; realms are limited to 127 scalar values. Username transmission stays 508 bytes; decoding keeps 763-byte compatibility. Hash and USERHASH input bytes are unchanged.

The scalar count follows validated leading bytes. Controls are rejected without mistaking continuation bytes for controls. These checks do not establish NFC or all profile/context rules. Prepared realms come from the server. [Nonce validation](turn-nonce.md) checks its separate grammar/count without normalization.

[Models](../test/turn-text.sh) · [Use](../man/turn-credentials.md).
