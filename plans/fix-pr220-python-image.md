# PR 220 compatibility remediation

Acceptance: preserve the author's Python image update, synchronize with current main, retain all security gates, and verify the actual requested Python runtime before merge.

- [x] Read repository/worktree constraints, live PR inventory and Hadron repair ownership.
- [x] Merge main 37cb31b without rewriting history; retain the bot's Python 3.15 image update.
- [x] Carry the minimal Vite 7.3.8 security floor and synchronized npm/Bun metadata from the equivalent tested web graph.
- [x] Attempt locked all-extras installation on CPython 3.15.0b4.
- [?] Qualify Python 3.15 (blocked: watchfiles 1.1.1 builds with PyO3 0.26.0, whose maximum supported Python is 3.14; no ABI compatibility guard was bypassed).
- [?] Qualify amd64 and arm64 images against the unchanged Trivy release gate (blocked: actual-runtime installation fails before image qualification).
- [ ] Check the pushed head's hosted Python 3.12 baseline; it does not establish Python 3.15 compatibility.

Proposal for MC: defer this Python 3.15 runtime upgrade until the native dependency graph supports it; qualify the supported Python 3.12 digest refresh in draft PR 190 separately. No PR was closed or replaced.
