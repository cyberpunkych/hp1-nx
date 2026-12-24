#!/usr/bin/env bash
# Fail unless PATH_TO_ZIPDIR is a host-runnable Linux binary. Never execute it.
set -euo pipefail

zipdir="${1:-}"
if [ -z "$zipdir" ] || [ ! -e "$zipdir" ]; then
	echo "require-host-zipdir: missing file: ${zipdir:-<empty>}" >&2
	exit 1
fi
if [ ! -f "$zipdir" ] || [ ! -x "$zipdir" ]; then
	echo "require-host-zipdir: not an executable file: $zipdir" >&2
	exit 1
fi

desc="$(file -b "$zipdir")"
echo "require-host-zipdir: $zipdir"
echo "  $desc"

case "$desc" in
	*aarch64*|*AArch64*|*ARM\ aarch64*|*ARM64*)
		echo "require-host-zipdir: refusing ARM64 tool on the host: $zipdir" >&2
		exit 1
		;;
esac

host_machine="$(uname -m)"
case "$host_machine" in
	x86_64)
		case "$desc" in
			*x86-64*|*x86_64*) ;;
			*)
				echo "require-host-zipdir: expected an x86-64 host binary, got: $desc" >&2
				exit 1
				;;
		esac
		;;
	*)
		echo "require-host-zipdir: unsupported host machine $host_machine" >&2
		exit 1
		;;
esac
