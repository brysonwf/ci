# ci: shared lint for brysonwf's repos

One reusable workflow, [`.github/workflows/lint.yml`](.github/workflows/lint.yml), so every repo runs the same rules
from one place. A repo adds `.github/workflows/lint.yml`:

```yaml
name: lint
on: [push, pull_request]
jobs:
  lint:
    uses: brysonwf/ci/.github/workflows/lint.yml@main
    with: { python: true, shell: true }
    secrets: inherit
```

| Input | Default | Check |
|---|---|---|
| `filesize` | on | small-files rule on changed files: over 300 lines warns, over 400 fails (old files may not grow); more lines over 160 chars fails |
| `personal` | on | e-mails and phone numbers in added lines (no-reply, example.com, 555 allowed) + the `PERSONAL_PATTERNS` secret (one regex per line) |
| `js` | off | ESLint 9 with the repo's `eslint.config.mjs`, else [`config/eslint.config.mjs`](config/eslint.config.mjs) (size and shape rules only) |
| `python` | off | ruff, errors only (syntax, undefined names) |
| `shell` | off | shellcheck, errors only, on `*.sh` and shell-shebang files |
| `rust` | off | `cargo fmt --check` and `cargo clippy -D warnings`; `rust_apt` lists apt packages the build needs |
| `kernel_patches` | empty | `checkpatch.pl --strict` on the matching patch files, report only |

The rules come from altbryson.com's workspace rules ("SMALL FILES, HARD RULES"); change them here, once.

Tests for the scripts: `bash tests/run.sh`.
