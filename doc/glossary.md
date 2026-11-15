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

A peer connection protocol used by browser torrent clients. The selected native engine supports it; aria2 does not.

## Fixture

Small test data with known contents and expected results.

## Upstream

The original source project from which a saved reference is copied.

## SHA-256

A digest used here to check that saved source files have not changed.

## Anacrolix torrent

The Go library and native `torrent` command used as this project's engine. It supports both WebRTC and ordinary torrent peers. See the [saved source](../ref/anacrolix/README.md).

## mmap

A file mapping that lets the OS load and store file data as memory is used. This engine mode avoids its default part-file handling.
