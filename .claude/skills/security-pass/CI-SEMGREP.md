# Semgrep in CI

Pattern-based SAST that complements `/security-pass` (reasoning over the diff)
with deterministic rules on every PR. Copy during bootstrap to
`.github/workflows/semgrep.yml`.

Runs in **CI only, not in the Stop hook**: a full scan is too slow for every
turn and needs network to fetch rules.

## Workflow

```yaml
name: Semgrep

on:
  pull_request: {}
  push:
    branches: [main]
  workflow_dispatch: {}

permissions:
  contents: read

jobs:
  semgrep:
    name: semgrep/scan
    runs-on: ubuntu-latest
    container:
      image: semgrep/semgrep
    # Dependabot PRs have no access to secrets and only bump versions.
    if: github.actor != 'dependabot[bot]'
    steps:
      - uses: actions/checkout@v6
        with:
          persist-credentials: false
      - name: Scan
        run: semgrep scan --config p/default --error --metrics off
```

- `--error` fails the job on findings; without it `semgrep scan` exits 0.
- `p/default` is Semgrep's curated registry ruleset. `--config auto` picks
  rules per detected language but requires metrics enabled (drop
  `--metrics off`).
- Add stack rulesets with more `--config` flags (e.g. `p/typescript`,
  `p/python`, `p/secrets`, `p/github-actions`).
- Rename `main` to the project's main branch (for APT, `version-X.Y.Z`
  branches: use a pattern like `version-*`).
- Supply chain: pin `actions/checkout` and the image to a commit SHA / digest
  once the workflow is stable.

## Optional: SARIF to GitHub code scanning

Shows findings inline in the PR "Security" tab. Requires code scanning to be
available for the repository (public repos, or GitHub Advanced Security).
Add the permission:

```yaml
permissions:
  contents: read
  security-events: write
```

Replace the `Scan` step:

```yaml
      - name: Scan
        run: semgrep scan --config p/default --metrics off --sarif --output semgrep.sarif
      - name: Upload SARIF
        if: always()
        uses: github/codeql-action/upload-sarif@v4
        with:
          sarif_file: semgrep.sarif
```

With SARIF upload, gate merges with code-scanning branch protection instead
of `--error`.

## Notes

- Semgrep Community Edition: no account or token needed. `semgrep ci` with
  `SEMGREP_APP_TOKEN` is the AppSec Platform variant.
- Suppress a reviewed false positive inline with `# nosemgrep: <rule-id>`
  and a reason; keep repo-wide exclusions in `.semgrepignore`.
- Rule licenses: registry rules are under the Semgrep Rules License v1.0
  (internal use allowed; redistributing them or offering them as a service is
  not). This workflow only references them, it does not vendor them.

Source: Semgrep docs, [sample CI configs](https://docs.semgrep.dev/semgrep-ci/sample-ci-configs)
and [CE deployment](https://docs.semgrep.dev/deployment/oss-deployment).
