# Optional µTP module

Without [µTP](glossary.md#utp), automatic peer connections use TCP alone. Explicit `--transport utp` requests fail with a module-missing error. Seed status lists only TCP.

The seed controller keeps its UDP socket when the [DHT](glossary.md#dht) module exists, routing packets through shared DHT hooks. Without both modules it opens no seed UDP socket; a short sleep keeps TCP supervision from spinning. Socket and clock imports are explicit.

[Checks](../test/optional-utp.sh) physically remove WebRTC and µTP, first without DHT and then with it. Both copies pass library/resume checks and concurrent magnet/TCP transfers in dash and the system shell. They check upload totals, launcher-death cleanup, rejection of forced µTP and absence of a bare seed UDP socket. The DHT copy also passes local IPv4/IPv6 discovery and PORT probes.

[Profiles](profiles.md) select the installed module set. [Budgets](modules.md).
