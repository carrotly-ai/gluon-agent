# Vercel CLI runtime installation

The Docker image installs this private wrapper at `/opt/gluon-vercel` with npm 11.21.3 and `npm ci --include=optional`. Both `vercel` and `vc` are on PATH. Vercel 68 uses the platform-native package on Linux amd64 and arm64. Other supported operating systems such as FreeBSD use `@vercel/cli-support`.

Vercel 68.0.0 is pinned to the stable release checked on 2026-12-01 SGT against the [official npm registry](https://registry.npmjs.org/vercel/latest). The private wrapper scopes overrides to descendants of `vercel`, so CLI version bumps keep them active. Each override still matches an exact upstream dependency version. In the `@vercel/cli-support` graph, the two Undici 5 pins resolve to 6.29.1, which uses its own form-data parser. The prebuilt native executables have their own embedded dependencies.

The npm lock audit on 2026-12-01 reported six moderate package nodes and zero high or critical nodes. The two underlying advisories are [glob GHSA-qxr8-q827-836c](https://github.com/advisories/GHSA-qxr8-q827-836c) and [minimatch GHSA-g3hv-75wg-m249](https://github.com/advisories/GHSA-g3hv-75wg-m249). Their fixes require major updates in the Vercel tracing graph. Qualify deployment file matching before adopting either update.

For an update, check upstream package metadata and retain the CLI aliases and optional platform packages. Verify the installed runtime with an empty-cache frozen install and audit the fallback npm graph separately. Run the offline CLI, static and Node build fixtures and the complete image scan. Authenticated deployments require separate qualification.

The [2026-11-30 hosted image scan](https://github.com/carrotly-ai/gluon-agent/actions/runs/46443720694) blocked publication with two critical and 157 high records. The Debian critical records affect libxml2 and openssh-client. The complete image gate also covers vendored dependencies, including npm's Undici and pip's setuptools, outside the application lockfiles.

See `tests/container/README.md` for reproducible offline runtime and tooling qualification, and `plans/fix-dependency-security-20261018.md` for release decisions and evidence. No advisory is suppressed or classified as fixed merely because a smoke check passes.
