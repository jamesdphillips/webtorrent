cat <<'PAGE'
<!doctype html>
<html lang="en"><meta charset="utf-8"><meta name="color-scheme" content="dark light" />
<title>WebTorrent current Safari reset check</title>
<style>body{font:16px system-ui;max-width:60em;margin:3em auto;padding:1em}pre{white-space:pre-wrap}button{font:inherit;padding:.5em}</style>
<h1>Current Safari reset check</h1>
<p>This page is idle. No peer connection, socket, STUN or TURN server starts on load. Local WebRTC and possible LAN mDNS traffic require approval before launch.</p>
<p>Two separate runs: IPv4 with dash, then IPv6 with the system shell. Each uses one peer connection, stream 1 twice, ordered then unordered, 16 KiB checked each way per generation, close by both peers and graceful native SCTP shutdown.</p>
<label>Case <select id="case"><option value="v4-dash">IPv4 / dash</option><option value="v6-system">IPv6 / system shell</option></select></label> <button id="start" disabled>Start approved case</button><pre id="status">Prepared; network not started.</pre>
<script src="client.js"></script></html>
PAGE
