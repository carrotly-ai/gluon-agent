# PR 225 remediation

Acceptance: preserve the Bun maintenance update, synchronize npm, and pass the existing web and dependency gates without rewriting history.

- [x] Inventory live PRs, ownership, constraints and current main.
- [x] Refresh npm's matching lock and apply the four Biome 2.6.11 union-format changes.
- [x] Bun frozen install, Biome check, 34 tests, production build and npm clean install pass with Node 24.18.0 / Bun 1.3.14.
- [x] npm and Bun audits report zero vulnerabilities.
- [x] Review the complete diff and fast-forward the existing bot PR.
- [ ] Confirm hosted checks at the pushed head.
