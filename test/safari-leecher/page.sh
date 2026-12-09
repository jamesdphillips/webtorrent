cat <<'HTML'
<!doctype html><html lang="en"><meta charset="utf-8"><meta name="color-scheme" content="dark light" />
<title>Safari magnet download fixture</title><style>body{font:16px system-ui;max-width:65em;margin:2em auto;padding:1em}pre{white-space:pre-wrap}</style>
<h1>Independent Safari magnet downloader</h1><p>This page receives only a hash-only magnet. It requests two metadata blocks from the actual native CLI seed, checks the metadata and both piece hashes with WebCrypto, verifies 40000 deterministic bytes, sends HAVE and closes the real data channel.</p><p>Nothing starts until explicit local approval and WT.start(). Public ICE servers are empty; local Safari and possible LAN mDNS require operator approval. Signaling files contain private ICE credentials. Publish filtered WT.summary() only.</p><pre id="status">Prepared; no RTC started.</pre>
<script src="codec.js"></script><script src="client.js"></script><script src="stream.js"></script><script src="metadata.js"></script></html>
HTML
