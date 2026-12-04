# Contributing

Thanks for your interest in contributing to this dotfiles repository.

## Repository layout

Each top-level directory is a [GNU Stow](https://www.gnu.org/software/stow/)
package. Files inside a package mirror the path they should have in your home
directory (e.g. `zsh/.zshrc` is stowed as `~/.zshrc`).

To install a package locally:

```bash
stow -R <package>
```

## Making changes

1. Fork the repository and create a feature branch from `main`.
2. Make your changes in the relevant package directory.
3. Commit with a short, descriptive message (conventional-commit style is
   appreciated, e.g. `feat(zsh): ...`, `fix(nvim): ...`).
4. Open a pull request against `main` and fill in the PR template.

## Checks

- **Secret scanning**: a TruffleHog pre-commit hook is bundled in
  `.githooks/`. Enable it with `git config core.hooksPath .githooks` so
  secrets are scanned before every commit. CI runs the same scan on every
  push and PR.
- **Smoke tests**: CI runs rudimentary smoke tests (YAML/JSON validity, shell
  syntax, stow dry-run) on a self-hosted runner for every push and PR.

Please make sure your changes pass these checks before requesting a review.
