#!/usr/bin/env bash
# Install Ubuntu packages on a CI runner, their archives kept in ~/apt-archives for a cache between runs.
# Usage: scripts/apt_install.sh PACKAGE...
# Without `apt-get update` first: a mirror can stall for minutes, and the runner image's lists are recent enough. Updated only
# where the install fails.
set -euo pipefail
mkdir -p ~/apt-archives/partial
apt_get() {
	sudo apt-get -q -o Dir::Cache::Archives="$HOME/apt-archives" -o APT::Keep-Downloaded-Packages=true \
		-o APT::Sandbox::User=root -o Acquire::Retries=2 -o Acquire::http::Timeout=20 "$@"
}
apt_get install -y --no-install-recommends "$@" \
	|| { apt_get update -q && apt_get install -y --no-install-recommends "$@"; }
apt_get autoclean -y
sudo chown -R "$(id -u):$(id -g)" ~/apt-archives
