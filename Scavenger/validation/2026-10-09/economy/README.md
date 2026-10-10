# Independent Scavenger economy validation

See `Scavenger/ECONOMY.md` for repository findings, all prices, migration,
progression calculations and deployment requirements.

`automated-results.json` is the deterministic final regression report, including
source hashes. `place-preservation.json` compares the saved place immediately
before this economy source sync against the final file. It verifies mapped source
agreement, unchanged instance paths/header, and byte-identical non-Source chunks.
Earlier preexisting backpack and timer edits were retained.

Only read-only weapon-template inspection was performed in the existing Studio
Edit instance. No source edits, Play session, publication or live DataStore access
occurred there during this task. The root saved place contains the economy update;
reopen it for testing. Mocked tests do not establish real persistence availability,
rendered layout, gameplay pacing or network behavior.
