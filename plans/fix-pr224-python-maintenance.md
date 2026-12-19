# PR 224 remediation

Acceptance: retain all six Python maintenance updates, merge current main without rewriting history, resolve dependency audit failures, and pass the unchanged PR gates.

- [x] Read project/worktree constraints, inventory live GitHub and Hadron overlap.
- [x] Merge main 37cb31b, retaining its patched Vite and semver graphs.
- [x] Raise the Vite dev dependency floor to 7.3.8 and synchronize both lockfile roots; no extra production dependency added.
- [x] Locked all-extras sync and Ruff pass. Full local baseline: 567 pass, one readiness worker-start timing assertion fails. Isolated readiness-file rerun with CI=true and pinned uv 0.13.3: all 16 pass, without source or threshold changes.
- [x] Web frozen install, Biome, 34 tests, production build, npm clean install, npm audit and Bun audit pass; all-extras Python audit reports no known vulnerabilities.
- [x] Review the full dependency diff, commit and fast-forward push the existing PR.
- [ ] Verify the pushed head's complete hosted baseline before claiming merge readiness.
