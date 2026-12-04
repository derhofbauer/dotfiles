# Security Policy

## Supported Versions

This is a personal dotfiles repository. Only the latest commit on the `main`
branch is supported.

| Version | Supported          |
| ------- | ------------------ |
| main    | :white_check_mark: |
| older   | :x:                |

## Reporting a Vulnerability

If you discover a security issue (for example, an accidentally committed
secret or credential), please **do not** open a public issue.

Instead, use
[GitHub's private vulnerability reporting](https://github.com/derhofbauer/dotfiles/security/advisories/new)
or contact the repository owner directly.

You can expect an initial response within a few days. If the issue is
confirmed, a fix will be pushed to `main` as soon as possible and the reporter
will be credited unless they prefer to remain anonymous.

Note: this repository also runs automated secret scanning (TruffleHog) in CI
and via a pre-commit hook, so committed secrets are caught early.
