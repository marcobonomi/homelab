# Gitleaks scan modes

Lessons from [ADR 3](../adr/0003-secret-scanning.md), with Gitleaks v8.30.1.

- **A staged scan passes in CI without scanning anything.** With `--staged`, Gitleaks scans `git diff --staged`, which is empty in a CI checkout. Without it, Gitleaks scans `git log --all`. CI must not use `--staged` ([source](https://github.com/gitleaks/gitleaks/blob/v8.30.1/sources/git.go)).
- **`--redact` hides the secret only in the Gitleaks output.** The pull request diff still shows it.
- **A revert does not clear a CI finding**, because the earlier commit stays in the history. Rewrite the branch instead.
- **To test the checks**, use `echo "api_key = \"$(openssl rand -hex 20)\"" > fake-secret.txt`. The hook rejects it. Committed with `--no-verify`, GitHub push protection let it through and CI failed on `generic-api-key`.
