# dotfiles

## Stow

This repo is managed using GNU Stow.

### Structure

Most programs respect `$XDG_CONFIG_HOME` on both Linux and MacOS. Those can be
found in `/common`. OS-specific configurations are in `/macos` and `/linux`.

### Usage

I keep my dotfiles repo in ~/repos/dotfiles, so we need to adapt the paths when
running stow, which would by default softlink to the parent directory of the
current working directory.

So for regular home-folder usage, run the following commands from your home directory (`cd ~`):

```bash
 # for ~/.config packages
stow -d ~/repos/dotfiles/common -t ~ -R <package>

# for ~/Library/Application Support packages
stow -d ~/repos/dotfiles/macos -t ~ -R <package>
```

Alternatively I provided a `.stowrc` file for convenience, which allows me to
run `stow -d ./common -R <package>` and `stow -d ./macos -R <package>` inside
of the repository folder.

## Secret scanning

[TruffleHog](https://trufflesecurity.com/trufflehog) is used to catch accidentally
committed secrets:

- **CI**: `.github/workflows/secret-scan.yml` scans all files and the full git
  history on every push and pull request, and fails the build if anything is found.
- **Local**: the `pre-commit` hook in `.githooks/` runs the same file scan before
  every commit and blocks the commit when secrets are found.

### Setup

Install TruffleHog (see the
[official installation docs](https://github.com/trufflesecurity/trufflehog#installation)):

```bash
# macOS
brew install trufflehog

# Linux / manual
curl -sSfL https://raw.githubusercontent.com/trufflesecurity/trufflehog/main/scripts/install.sh | sudo sh -s -- -b /usr/local/bin
```

Then enable the bundled git hooks from the repository root:

```bash
git config core.hooksPath .githooks
```

Now every `git commit` runs `trufflehog --no-update filesystem . --fail` first and
aborts if it reports any findings (`--no-update` stops the binary from trying to
self-update, which fails on read-only installs). For a one-off false positive you
can bypass the hook with `git commit --no-verify`.
