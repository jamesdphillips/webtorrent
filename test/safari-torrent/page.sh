cat <<'HTML'
<!doctype html><html lang="en"><meta charset="utf-8"><meta name="color-scheme" content="dark light" />
<title>Safari BitTorrent seed fixture</title><style>body{font:16px system-ui;max-width:65em;margin:2em auto;padding:1em}pre{white-space:pre-wrap}</style>
<h1>Independent Safari BitTorrent seeder</h1><p>This page hashes a deterministic 40000-byte payload and a two-block metadata dictionary. It starts no peer connection until explicit local approval and WT.accept(). Public ICE servers are empty. Local Safari traffic and possible LAN mDNS require operator approval.</p>
<p>The native CLI discovers this seed through an owned local WebSocket tracker: metadata first, payload second. Save filtered WT.summary() as evidence; signaling answers contain private ICE credentials.</p><pre id="status">Prepared; no RTC started.</pre>
<script src="codec.js"></script><script src="client.js"></script><script src="seed.js"></script><script src="data.js"></script></html>
HTML
