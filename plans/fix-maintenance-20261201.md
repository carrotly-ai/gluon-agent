# Dependency maintenance sweep · 2026-12-01

## Acceptance criteria

- [x] Verify the origin and effective GitHub account. Isolate work at the fetched default tip.
- [x] Triage all open PRs, GitHub security endpoints, the container security issue, and current CI failures.
- [x] Compare locked and installed versions against upstream advisory fixes.
- [x] Verify the Python and web application checks and the Vercel fallback graph.
- [x] Verify the candidate image with the complete publication scan and record residual findings.
- [x] Review one maintenance diff against the fetched default.

## Baseline

- Fetched `origin/main` at `c8b2e564ca3f9c5d7ac0b36a03e4b25de4094698`.
- GitHub returned 42 open Dependabot alerts for the Vercel wrapper lockfile. Severity totals were 1 critical, 18 high, 19 medium, and 4 low. Code scanning and secret scanning each returned zero open alerts. CodeQL ran on this commit for Actions, Python, and JavaScript/TypeScript.
- The [latest hosted image scan](https://github.com/carrotly-ai/gluon-agent/actions/runs/46443720694) recorded 2 critical, 157 high, 684 medium, 1,065 low, and 59 unknown findings. Debian's fixed candidate for libzstd1 was the only listed OS fix among the high and critical records.
- The [Vercel Dependabot job](https://github.com/carrotly-ai/gluon-agent/actions/runs/46443764859) could not replace several exact upstream pins. [PR #201](https://github.com/carrotly-ai/gluon-agent/pull/201) had updated the direct pin from 64.7.0 to 68.0.0, leaving the override ancestor scoped to the former version.
- The web Bun and npm audits reproduced [GHSA-qxr8-q827-836c](https://github.com/advisories/GHSA-qxr8-q827-836c) in the locked glob 14.0.3.

## Verification

- Python 3.12 locked all-extras install, 568 required backend tests, Ruff, mypy, wheel and sdist builds, and pip-audit passed. The test subset retained its six warnings. Ruff retained two invalid `noqa` warnings.
- npm and Bun frozen installs, 34 Vitest tests, Biome, the TypeScript and Vite production build, and both web audits passed. Biome retained one hook warning. The PWA build emitted 30 precache entries.
- The Vercel npm lock audit moved from 37 affected package nodes (1 critical and 21 high) to 6 moderate nodes across [glob](https://github.com/advisories/GHSA-qxr8-q827-836c) and [minimatch](https://github.com/advisories/GHSA-g3hv-75wg-m249). Patched releases for those remaining packages require major upgrades in the fallback graph. A FreeBSD-targeted frozen install resolved Undici 6.29.1 from both affected Vercel consumers and path-to-regexp 6.3.0 from the Node builder. Linux used the exact same upstream native v68 executable in both lockfiles.
- The isolated amd64 image built and loaded both Vercel aliases and their help commands. The installed versions were libzstd1 `1.5.7+dfsg-1+deb13u1`, npm `11.21.3`, and npm's bundled Undici `6.29.1`. Both the baseline and candidate native CLI returned `BUILD_FAILED: Request failed` in the network-isolated static fixture. The candidate Node fixture reproduced the same failure.
- Trivy 0.76.0 with the December 1 vulnerability database reported 2 critical, 156 high, 717 medium, 1,077 low, and 574 unknown records in the candidate. The targeted libzstd1 and npm Undici CVEs were absent. The Debian critical findings and pip 26.3's vendored setuptools 70.3.0 finding remain. The image still fails the publication threshold. ARM64 and authenticated deploys remain unqualified.

## Open work at the sweep

| PR | Finding |
| --- | --- |
| [#204](https://github.com/carrotly-ai/gluon-agent/pull/204) | Python maintenance checks passed. |
| [#203](https://github.com/carrotly-ai/gluon-agent/pull/203) | npm graph passed its audit. The Bun frozen install failed because its lock was stale. |
| [#202](https://github.com/carrotly-ai/gluon-agent/pull/202) | npm rejected its stale lock. Biome 2.6 lint and format errors blocked the Web job. |
| [#191](https://github.com/carrotly-ai/gluon-agent/pull/191) | Conflicting virtualenv update would replace main's newer 21.15.6 with 21.14.13. |
| [#190](https://github.com/carrotly-ai/gluon-agent/pull/190) | Conflicting draft carries an earlier container refresh. The latest hosted scan shows no GitHub CLI high or critical results. [Issue #189](https://github.com/carrotly-ai/gluon-agent/issues/189) remains open for full image qualification. |
| [#188](https://github.com/carrotly-ai/gluon-agent/pull/188) | Multidict 7 changes the supported major and had historical audit failures. The current 6.9.1 graph audited clean. |

## Follow-up · 2026-12-04

- After merging `main` at `12735b6`, the web npm audit failed on [GHSA-6jpm-p5cq-9q44](https://github.com/advisories/GHSA-6jpm-p5cq-9q44), which affects the transitive Terser 5.0.0 through 5.51.2 used by the PWA build. A `terser` override at `^5.51.4` resolves both lockfiles to 5.51.4. The npm and Bun audits, Biome, 34 Vitest tests, and the production build passed.
