# Restore Gluon dependency checks for PR 221

- [x] Trace both failing checks to the web dependency audit.
- [x] Patch Vite and semver in both lockfiles without changing dependency ranges.
- [x] Verify frozen installs, audits, web tests, build and the updated Vercel CLI.
- [x] Patch the optional Vercel CLI dependency graph with scoped overrides and audit its full lockfile.

Both web audits passed, as did all 34 web tests and the production build. The locked Vercel tooling audit passed, and the vercel and vc entry points worked on Linux with Node 24.
