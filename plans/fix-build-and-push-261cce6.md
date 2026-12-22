# Qualify the release image

- [x] Replay the main gate at 261cce6. The archived report contains 203 HIGH and three CRITICAL records.
- [x] Build the Alpine runtime for both platforms and verify the locked app, npm and Claude CLI.
- [x] Verify startup, readiness, dashboard, Redis, npm archive handling, Chromium and both offline Vercel builds on amd64.
- [x] Scan the amd64 image with Trivy 0.76.0. The report contains six LOW and eight MEDIUM findings.
- [x] Verify arm64 with locked JavaScript builders. The CLI and Python checks pass. Trivy reports six LOW and eight MEDIUM findings.
- [?] Verify native arm64 startup in PR CI (blocked: Redis rejects the local QEMU kernel's copy-on-write behavior).
- [x] Resolve GHSA-wp8c-jm64-5g84 in both web locks. npm and Bun audits passed alongside the frozen install, Biome, 34 tests and the production build.
