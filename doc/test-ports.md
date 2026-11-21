# Test listener ports

The pipeline fixture binds its peer and HTTP tracker to port zero, then publishes each actual port only after the owned listener appears in the OS socket table. Metadata is built from those reserved ports. This avoids collisions from PID-derived port guesses.

`test/listen-port.sh` checks only the caller's listener PID through `/usr/sbin/lsof`. Publication uses a rename; readers wait for the complete port file. Existing fixed-port HTTP fixtures keep their interface, with an optional fourth argument for port publication.

Run `dash test/pipeline.sh oversized`, `dash test/pipeline.sh good` and `dash test/pipeline.sh duplicate system`. The pipeline's binary payload, request-window checks, malformed-response rejection and watchdog remain in place.
