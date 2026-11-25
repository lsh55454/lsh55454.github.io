#!/usr/bin/env bash
# Publish the current Cloudflare quick-tunnel URL to GitHub Pages.
#
#   scripts/publish_relay.sh <tunnel_url> [<page_source_html>]
#
# Writes activity/relay.json, optionally refreshes activity/index.html, commits ONLY activity/,
# and pushes to origin main. Never force-pushes, pulls or rebases. Spec: docs/github-pages.md.
set -euo pipefail

if [[ $# -lt 1 || $# -gt 2 ]]; then
  echo "usage: $0 <tunnel_url> [<page_source_html>]" >&2
  exit 2
fi
url=$1
src=${2:-}

# 1. Accept only https://<name>.trycloudflare.com (no trailing slash, no path).
if [[ ! $url =~ ^https://[a-z0-9-]+\.trycloudflare\.com$ ]]; then
  echo "rejected: '$url' is not of the form https://<name>.trycloudflare.com (https only, no trailing slash, no path)" >&2
  exit 2
fi
host=${url#https://}

# 2. Repo root, derived from this script's location.
cd "$(dirname "$0")/.."

branch=$(git rev-parse --abbrev-ref HEAD)
if [[ $branch != main ]]; then
  echo "current branch is '$branch', not 'main'; not publishing" >&2
  exit 1
fi

# 3. relay.json
mkdir -p activity
printf '{"relay": "%s"}\n' "$url" > activity/relay.json

# 4. Page copy
if [[ -n $src ]]; then
  if [[ -f $src ]]; then
    cp "$src" activity/index.html
    chmod 644 activity/index.html
  else
    echo "warning: '$src' not found; activity/index.html not updated" >&2
  fi
fi

# 5. Nothing to do?
if [[ -z $(git status --porcelain -- activity) ]]; then
  echo "unchanged"
  exit 0
fi

# 6. Commit only activity/ (the pathspec keeps other staged/unstaged work out).
git add activity/
git commit -m "activity: relay $host" -- activity/

# 7. Push. No force, no pull, no rebase.
if ! git push origin main; then
  echo "push failed (see the error above); the commit is kept locally" >&2
  exit 1
fi

# 8.
echo "Page:       https://lsh55454.github.io/activity/"
echo "relay.json: https://lsh55454.github.io/activity/relay.json"
