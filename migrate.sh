#!/usr/bin/env bash
#
# migrate.sh — one-time migration of stowed dotfiles to the new repo layout.
#
# The repo was restructured: stow packages moved from the repo root
# (~/repos/dotfiles/<pkg>) into OS-specific layers:
#
#     common/   stow -d ~/repos/dotfiles/common -t ~ -R <pkg>
#     linux/    (future)  stow -d ~/repos/dotfiles/linux  -t ~ -R <pkg>
#     macos/    stow -d ~/repos/dotfiles/macos  -t ~ -R <pkg>
#
# Usage on each machine, AFTER updating the repo to the new structure:
#
#     cd ~/repos/dotfiles && git pull
#     ./migrate.sh
#
# What it does:
#   1. Finds every symlink in $HOME that points into ~/repos/dotfiles.
#   2. Removes those pointing at the OLD layout (repo root). Symlinks that
#      already point into common/, linux/ or macos/ are kept.
#   3. Re-stows exactly the packages that are stowed on this machine, each
#      from its new location (common/ if it exists, else linux/, else macos/).
#   4. Verifies that no dangling symlinks into the repo remain.
#
# Errors (e.g. a real file where stow wants to place a symlink) are collected
# and reported at the end, then the script exits non-zero. Safe to re-run.
#
# Requires bash, GNU coreutils (readlink -f) and GNU stow.

set -uo pipefail

REPO="$HOME/repos/dotfiles"
NEW_LAYERS="common linux macos"

errors=()

log() { printf '==> %s\n' "$*"; }
error() { errors+=("$*"); printf 'ERROR: %s\n' "$*" >&2; }

# GNU readlink -f canonicalizes even dangling symlinks; detect it explicitly
# (BSD readlink also accepts -f but mangles the last component).
HAVE_GNU_READLINK=0
readlink --version >/dev/null 2>&1 && HAVE_GNU_READLINK=1

# Resolve a symlink to a canonical absolute path, even if its target dangles.
# Stow creates relative symlinks, so plain readlink output is not enough.
resolve_link() {
  local link=$1 t dir comp out
  if [ "$HAVE_GNU_READLINK" = 1 ]; then
    if t=$(readlink -f -- "$link" 2>/dev/null); then printf '%s\n' "$t"; return 0; fi
  fi
  dir=$(CDPATH='' cd -P -- "$(dirname -- "$link")" 2>/dev/null && pwd) || return 1
  t=$(readlink -- "$link") || return 1
  case $t in
    /*) ;;
    *)  t="$dir/$t" ;;
  esac
  # Canonicalize textually (drop "." and resolve "..").
  out=''
  local IFS=/
  for comp in $t; do
    case $comp in
      ''|.) ;;
      ..) out=${out%/*} ;;
      *)  out="$out${out:+/}$comp" ;;
    esac
  done
  printf '/%s\n' "$out"
}

command -v stow >/dev/null 2>&1 || { echo 'ERROR: stow is not installed' >&2; exit 1; }
[ -d "$REPO" ] || { echo "ERROR: dotfiles repo not found at $REPO" >&2; exit 1; }
# Canonicalize (physical) so comparisons against resolved symlinks are stable
# even if $HOME or an ancestor of the repo is itself a symlink.
REPO=$(CDPATH='' cd -P -- "$REPO" && pwd) || exit 1
if [ ! -d "$REPO/common" ]; then
  echo "ERROR: $REPO/common does not exist." >&2
  echo "       Update the repo to the new structure first: cd $REPO && git pull" >&2
  exit 1
fi

cd "$REPO" || exit 1

# Symlinks in $HOME pointing into the repo. Depth 3 under $HOME covers
# dotfiles, ~/.config/*, folded links inside pre-existing dirs
# (~/.config/<app>/<file>) and ~/Library/Application Support/*. The repo
# subtree itself is pruned so symlinks inside the repo are never touched.
find_repo_links() {
  find "$HOME" -maxdepth 3 -type l \
    ! -path "$REPO/*" ! -path "$HOME/repos/dotfiles/*" \
    -print 2>/dev/null
}

# --- 1. collect symlinks pointing into the repo -------------------------------
old_links=()
pkgs=''
n_links=0
while IFS= read -r link; do
  [ -n "$link" ] || continue
  resolved=$(resolve_link "$link") || continue
  case $resolved in
    "$REPO"|"$REPO"/*) ;;
    *) continue ;;
  esac
  n_links=$((n_links + 1))
  rel=${resolved#"$REPO"/}
  top=${rel%%/*}
  if [ "$top" = "$rel" ]; then
    error "unexpected symlink $link -> $resolved (points at the repo root itself; left untouched)"
    continue
  fi
  case " $NEW_LAYERS " in
    *" $top "*)
      # Already points into a new-layout layer: keep the link.
      rest=${rel#*/}
      pkgs="$pkgs${rest%%/*}
"
      ;;
    *)
      # Old layout: link points at $REPO/<pkg>/... — remove it later.
      pkgs="$pkgs$top
"
      old_links+=("$link")
      ;;
  esac
done < <(find_repo_links)

pkgs=$(printf '%s' "$pkgs" | sort -u | sed '/^$/d')
n_pkgs=0
[ -n "$pkgs" ] && n_pkgs=$(printf '%s\n' "$pkgs" | wc -l | tr -d ' ')
log "found $n_links symlink(s) into $REPO, $n_pkgs stowed package(s): $(printf '%s ' $pkgs)"

# --- 2. remove symlinks pointing at the old layout ----------------------------
n_removed=0
for link in ${old_links[@]+"${old_links[@]}"}; do
  if rm -- "$link"; then
    n_removed=$((n_removed + 1))
    log "removed old-layout symlink: $link"
  else
    error "could not remove old-layout symlink: $link"
  fi
done
log "removed $n_removed old-layout symlink(s)"

# --- 3. re-stow each package from its new location ----------------------------
n_migrated=0
while IFS= read -r pkg; do
  [ -n "$pkg" ] || continue
  if [ -d "$REPO/common/$pkg" ]; then
    layer=common
  elif [ -d "$REPO/linux/$pkg" ]; then
    layer=linux
  elif [ -d "$REPO/macos/$pkg" ]; then
    layer=macos
  else
    error "package '$pkg' has no directory in common/, linux/ or macos/ — its old symlinks were removed but it was NOT re-stowed"
    continue
  fi
  log "stowing '$pkg' from $REPO/$layer"
  if stow --dir "$REPO/$layer" --target "$HOME" --restow "$pkg"; then
    n_migrated=$((n_migrated + 1))
  else
    error "stow failed for package '$pkg' — a real file/directory probably exists where stow wants a symlink; resolve it manually, then re-run this script"
  fi
done <<EOF
$pkgs
EOF

# --- 4. verify: no dangling symlinks into the repo remain ----------------------
while IFS= read -r link; do
  [ -n "$link" ] || continue
  resolved=$(resolve_link "$link") || continue
  case $resolved in
    "$REPO"|"$REPO"/*) ;;
    *) continue ;;
  esac
  if [ ! -e "$link" ]; then
    error "dangling symlink remains: $link -> $resolved"
  fi
done < <(find_repo_links)

# --- summary -------------------------------------------------------------------
log "migrated $n_migrated package(s) to the new layout"
if [ "${#errors[@]}" -gt 0 ]; then
  printf '\n%d error(s):\n' "${#errors[@]}" >&2
  for e in ${errors[@]+"${errors[@]}"}; do printf '  - %s\n' "$e" >&2; done
  exit 1
fi
log "no dangling symlinks into $REPO remain — migration complete"
