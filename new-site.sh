#!/usr/bin/env bash
# Turns a fresh clone of the boilerplate into a new site with none of its history:
#   git clone --depth 1 https://github.com/cld-agency/craftwind-boilerplate.git my-site && my-site/new-site.sh
# Names the DDEV project and npm package after the folder, commits once to master,
# and leaves dev checked out. Deletes itself from the new site.
set -euo pipefail
cd "$(dirname "$0")"

name="${1:-$(basename "$PWD")}"

# DDEV uses the name as a hostname (my-site.ddev.site), so keep it hostname-safe.
if [[ ! "$name" =~ ^[a-z0-9]([a-z0-9-]*[a-z0-9])?$ ]]; then
	echo "\"$name\" won't work as a site name: use lowercase letters, numbers and hyphens, e.g. anatolia-tile." >&2
	exit 1
fi

# This wipes .git, so only run on a fresh `--depth 1` clone, never on a boilerplate checkout.
if [[ "$(git remote get-url origin 2>/dev/null)" != *craftwind-boilerplate* ]] \
	|| [ "$(git rev-parse --is-shallow-repository 2>/dev/null)" != true ]; then
	echo "Run this only in a fresh clone of the boilerplate:" >&2
	echo "  git clone --depth 1 https://github.com/cld-agency/craftwind-boilerplate.git my-site && my-site/new-site.sh" >&2
	exit 1
fi

from="$(git rev-parse --abbrev-ref HEAD)"
rm -rf .git new-site.sh

perl -pi -e "s/^name: .*/name: $name/" .ddev/config.yaml
perl -pi -e "s/^  \"name\": \".*\"/  \"name\": \"$name\"/" buildchain/package.json

git init --quiet -b master
git add -A
git commit --quiet -m "New site from craftwind-boilerplate ($from)"
git checkout --quiet -b dev

cat <<EOF

$name is ready on branch dev (master holds the same first commit), with none of the boilerplate's history.

Next:
  cd $PWD
  git remote add origin git@<droplet>:/gitserver/<alias>.git   # once the site is provisioned
  ddev start
  ddev craft install
EOF
