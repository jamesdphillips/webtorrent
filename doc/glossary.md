# Terms

## aria2

The prior download tool, now used only as an independent test seeder. Its command is `aria2c`. See the [manual and source records](../ref/SOURCES).

## POSIX shell

The portable shell language defined by [POSIX Issue 8](../ref/posix-2024/shell.html). Dash is the shell used for tests.

## JavaScript runtime

A tool such as Node.js that runs JavaScript code. This project needs none.

## Prototype

A working first version whose contract may still change.

## Torrent

A file that names shared files and contains the data needed to fetch and check them. See [BEP 3](../ref/bittorrent/bep_0003.rst).

## Magnet

A link that names shared data by its info hash, without a local torrent file.

## Info hash

The SHA-1 digest of a torrent's encoded info section. It identifies the torrent.

## Streams

Standard input (`stdin`) reads data; standard output (`stdout`) emits results; standard error (`stderr`) carries logs and errors.

## Seeding

Sending checked torrent data to other peers.

## WebRTC

A peer connection protocol used by browser torrent clients. This OS transport has a limited binary channel proved with Safari; the full torrent protocol is pending. aria2 does not support these peers.

## Fixture

Small test data with known contents and expected results.

## Upstream

The original source project from which a saved reference is copied.

## SHA-256

A digest used here to check that saved source files have not changed.

## Anacrolix torrent

A prior Go engine, now an explicit legacy option only. See the [saved source](../ref/anacrolix/README.md).

## mmap

A file mapping that lets the OS load and store file data as memory is used. The prior Go engine used this to avoid a recovery race.

## DTLS

TLS encryption adapted to datagrams. WebRTC data channels carry SCTP packets inside it.

## PKCS#12

A file format for a private key and its certificate. The probe imports this identity into process memory only.

## ICE

Interactive Connectivity Establishment: testing and selecting a network path between peers, using STUN and sometimes relay servers.

## STUN

A protocol for checking reachability and finding a peer's public address. ICE uses it to check paths. See [RFC 8489](../ref/os-transport/rfc8489.txt).

## SCTP

Stream Control Transmission Protocol: the reliable message transport used inside a WebRTC data channel.

## DCEP

Data Channel Establishment Protocol: OPEN and ACK messages that set up a WebRTC channel on SCTP streams. See [RFC 8832](../ref/os-transport/rfc8832.txt) and [codec scope](dcep.md).
