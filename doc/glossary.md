# Terms

## Byte order

Little endian puts the least significant byte first; big endian puts the most significant byte first.

## Generation

A counter that identifies a request or state version, so older results can be ignored.

## UDP

A transport that carries separate packets with no guarantee of delivery or order.

## Monotonic clock

A clock that measures elapsed time without following changes to calendar time.

## RTT

Round-trip time: the elapsed time between sending a packet and receiving its acknowledgment.

## uTP

A byte-stream transport over UDP that uses delay to control congestion. [Current prototype](utp.md).

## aria2

An earlier download tool, no longer used by this project. See the [saved manual and source records](../ref/SOURCES).

## POSIX shell

The portable shell language defined by [POSIX Issue 8](../ref/posix-2024/shell.html). Dash is the shell used for tests.

## JavaScript runtime

A tool such as Node.js that runs JavaScript code. This project needs none.

## Prototype

A working first version whose contract may still change.

## Pipelining

Sending more requests before earlier replies arrive, with a bound on pending work.

## Module

A group of code with one responsibility and declared dependencies.

## Subshell

A shell execution context whose variable, descriptor, option, and trap changes are isolated from its caller.

## Worktree

A separate Git checkout with its own working files and branch, sharing the repository history.

## Bencode

BitTorrent's byte encoding for strings, integers, lists, and dictionaries. Defined in saved [BEP 3](../ref/bittorrent/bep_0003.rst).

## PEX

Peer exchange: connected torrent peers report added and dropped contacts. Defined in saved [BEP 11](../ref/bittorrent/bep_0011.rst).

## Torrent

A file that names shared files and contains the data needed to fetch and check them. See [BEP 3](../ref/bittorrent/bep_0003.rst).

## Magnet

A link that names shared data by its info hash, without a local torrent file.

## DHT

A distributed hash table: peers find each other through UDP nodes that store peer addresses by info hash. See [BEP 5](../ref/bittorrent/bep_0005.rst).

## KRPC

The bencoded UDP request/reply protocol used by the DHT.

## HMAC

A keyed message digest. DHT tokens use it to bind a sender's IP address to a short-lived secret.

## Info hash

The digest of a torrent's encoded info section. V1 uses SHA-1; v2 uses SHA-256 and truncates it to 20 bytes for some peer-discovery uses. It identifies the torrent.

## Merkle tree

A binary tree of hashes. Each parent hashes its two children. A known root can authenticate lower layers or data blocks. [BEP 52](../ref/bittorrent/bep_0052.rst) uses SHA-256 and zero hashes for missing leaves.

## Streams

Standard input (`stdin`) reads data; standard output (`stdout`) emits results; standard error (`stderr`) carries logs and errors.

## Seeding

Sending checked torrent data to other peers.

## WebRTC

A peer connection protocol used by browser torrent clients. This CLI supports tracker discovery, metadata, downloads and seeding over data channels. Local Safari transfers pass in both directions. The full build profile includes this transport.

## Fixture

Small test data with known contents and expected results.

## Upstream

The original source project from which a saved reference is copied.

## SHA-256

A digest used here to check that saved source files have not changed.

## TCP

Transmission Control Protocol carries an ordered stream of bytes. Received chunks need not match the sender's writes.

## TLS

Transport Layer Security authenticates a server and encrypts a stream. The OS helper uses the system trust policy and the endpoint's server name.

## DTLS

TLS encryption adapted to datagrams. WebRTC data channels carry SCTP packets inside it.

## PKCS#12

A file format for a private key and its certificate. The probe imports this identity into process memory only.

## ICE

Interactive Connectivity Establishment: testing and selecting a network path between peers, using STUN and sometimes relay servers.

A candidate gives an address and port for one stream component. Its foundation groups candidates of the same type, base IP, transport protocol and discovery server. See [RFC 8445 §5.1](../ref/os-transport/rfc8445.txt).

A checklist holds candidate pairs in priority order for connectivity checks. A component is one independently transported part of a stream; WebRTC data channels use one component.

## STUN

A protocol for checking reachability and finding a peer's public address. ICE uses it to check paths. See [RFC 8489](../ref/os-transport/rfc8489.txt).

## SCTP

Stream Control Transmission Protocol: the reliable message transport used inside a WebRTC data channel.

## DCEP

Data Channel Establishment Protocol: OPEN and ACK messages that set up a WebRTC channel on SCTP streams. See [RFC 8832](../ref/os-transport/rfc8832.txt) and [codec scope](dcep.md).

## SHA-1

A 160-bit hash used by v1 BitTorrent and STUN message integrity. See [BEP 3](../ref/bittorrent/bep_0003.rst) and [RFC 8489](../ref/os-transport/rfc8489.txt).

## Web Crypto

Browser cryptographic API. The [browser seed fixture](browser-seed.md) calls `crypto.subtle.digest` to check SHA-1 piece hashes before sending HAVE.

## NAT

Network address translation: a network device rewrites packet addresses. Relayed paths can connect peers when direct paths fail. See [TURN](#turn).

## TURN

Traversal Using Relays around [NAT](#nat). A server relays traffic for peers that cannot use a direct path. [RFC 8656](../ref/os-transport/rfc8656.txt) defines the protocol.

## Message interleaving

SCTP I-DATA lets fragments from several messages share a connection. A transmission sequence number (TSN) identifies each chunk for acknowledgements. Independent ordered/unordered message identifiers (MIDs) group messages per stream; fragment sequence numbers (FSNs) order their parts. [RFC 8260](../ref/os-transport/rfc8260.txt) defines the format and its negotiation.

## Path MTU

The largest packet a network path can carry without splitting it. Probes discover this limit without relying on network error messages.

## SDP

Session Description Protocol: text describing a connection's media, transport choices and limits.

## RTO

Retransmission timeout: the wait before retrying a chunk or probe. SCTP adjusts it from measured round-trip times and backs it off after loss. [RFC 9260 §6.3](../ref/os-transport/rfc9260.txt).

## Consent

Permission from a peer to keep sending application data on a selected network path. ICE renews it with authenticated STUN checks. [RFC 7675](../ref/os-transport/rfc7675.txt).

## Cipher suite

The negotiated set of cryptographic algorithms for a TLS or DTLS connection.

## Idempotent

An operation whose effect stays the same when repeated. The OS send override permits replay, so its caller must ensure that repeating the content is safe.

## SACK

Selective acknowledgment: an [SCTP](#sctp) report of contiguous received data and later [TSN](#message-interleaving) ranges. Gap ranges run from lowest to highest and fit the current [path MTU](#path-mtu). See [RFC 9260 §6.7](../ref/os-transport/rfc9260.txt).

## Forward TSN

An [SCTP](#sctp) message telling a receiver to skip abandoned data. I-FORWARD-TSN adds [interleaved message identifiers](#message-interleaving). See [RFC 3758](../ref/os-transport/rfc3758.txt) and [RFC 8260](../ref/os-transport/rfc8260.txt).

## mDNS

Multicast DNS: local name lookup using queries on the local network. The saved [ICE candidate draft](../ref/os-transport/draft-ietf-mmusic-mdns-ice-candidates-03.txt) describes using temporary names to hide host addresses; it is expired work in progress, not an RFC.

## Peer-reflexive candidate

An [ICE](#ice) address learned from authenticated connectivity checks. A remote candidate can be learned from the source of a valid incoming request. See [RFC 8445 section 7.3.1.3](../ref/os-transport/rfc8445.txt).

## ALPN

Application-Layer Protocol Negotiation: a TLS or DTLS handshake identifies the application protocol that follows.

## UTF-8

A Unicode encoding using one to four bytes per scalar value. [RFC 3629](../ref/os-transport/rfc3629.txt).

## OpaqueString

The [RFC 8265](../ref/os-transport/rfc8265.txt) profile for prepared Unicode text: allowed characters, space mapping and NFC normalization, preserving case. The credential provisioner applies it before supplying TURN files; UTF-8 validity alone is insufficient.

## LWS

Linear whitespace: spaces/tabs, optionally with carriage-return/line-feed folding followed by a space or tab. [RFC 3261 §25.1](../ref/os-transport/rfc3261.txt).
