#!/usr/bin/env bash
# apt-install.sh: apt-get install on a GitHub-hosted Ubuntu runner, after writing back an Ubuntu apt source the runner left empty.
# Usage: bash Tools/hooks/apt-install.sh [apt-get option]... <package>...
# Some AWS runners on Ubuntu 26.04 image 20261207.23.1 boot with /etc/apt/sources.list.d/ubuntu.sources empty, although
# cloud-init logged writing it from its template (https://github.com/actions/runner-images/issues/15501). apt-get update then
# reads no Ubuntu archive and still exits 0, and the install fails with "Unable to locate package". The image keeps the
# finished source as that template, so on such a runner this copies it back over the empty file before the update.
set -euo pipefail

sources=${KSTYLEUI_APT_SOURCES:-/etc/apt/sources.list.d/ubuntu.sources}
template=${KSTYLEUI_APT_TEMPLATE:-/etc/cloud/templates/sources.list.ubuntu.deb822.tmpl}

if [ ! -s "$sources" ] && [ -s "$template" ]; then
	echo "::warning::$sources was empty on this runner (actions/runner-images#15501), so apt-install.sh wrote $template back over it"
	sudo install -m 644 "$template" "$sources"
fi
sudo apt-get update -qq
code=0
sudo apt-get install -y "$@" || code=$?
if [ "$code" -ne 0 ]; then
	echo "::error::apt-get install $* failed with exit code $code. The runner's apt sources:"
	ls -l "$(dirname "$sources")"
	exit "$code"
fi
