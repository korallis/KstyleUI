#!/usr/bin/env bash
# run-all.sh: run every Tools/regression/test-*.lua from the repository root under Lua 5.1, with a time and memory budget per file.
# Machine-local gate counts (~/.config/kstyleui/gate.env, or the file KSTYLEUI_GATE_CONFIG names), read, never run.
# A variable already set and not empty in the environment wins; the file fills in the ones a shell started earlier
# does not carry. Only KEY=VALUE lines for KSTYLEUI_SLOTS, JOBS and KSTYLEUI_PY_JOBS count, with an optional export,
# matching quotes or a trailing # comment, the same lines runner_platform.gate_config reads in Python.
load_machine_gate_config() {
	local file="${KSTYLEUI_GATE_CONFIG:-${HOME:-}/.config/kstyleui/gate.env}" line key value
	local pattern='^(export[[:space:]]+)?(KSTYLEUI_SLOTS|JOBS|KSTYLEUI_PY_JOBS)=(["'"'"']?)([0-9]+)(["'"'"']?)$'
	[ -r "$file" ] && [ -f "$file" ] || return 0
	while IFS= read -r line || [ -n "$line" ]; do
		line="${line#"${line%%[! $'\t']*}"}"
		line="${line%"${line##*[! $'\t']}"}"
		case "$line" in
			\"*|\'*) ;;
			*) case "$line" in *[[:space:]]\#*) line="${line%%[[:space:]]\#*}" ;; esac ;;
		esac
		line="${line%"${line##*[! $'\t']}"}"
		[[ "$line" =~ $pattern ]] || continue
		[ "${BASH_REMATCH[3]}" = "${BASH_REMATCH[5]}" ] || continue
		key="${BASH_REMATCH[2]}"
		value="${BASH_REMATCH[4]}"
		if [ "$key" != KSTYLEUI_SLOTS ] && [ "$value" -lt 1 ]; then continue; fi
		if [ -z "${!key:-}" ]; then
			export "$key=$value"
		fi
	done < "$file"
}

pick_python() {
	local candidate
	for candidate in "${KSTYLEUI_PYTHON:-}" "$HOME/.local/share/wow-dev/venv/bin/python" \
		"$HOME/.local/share/wow-dev/venv/Scripts/python.exe" py python3 python; do
		[ -n "$candidate" ] || continue
		py=("$candidate")
		[ "$candidate" = py ] && py+=(-3)
		if "${py[@]}" -c 'import sys' >/dev/null 2>&1; then
			KSTYLEUI_PYTHON=$("${py[@]}" -c 'import sys; print(sys.executable)')
			export KSTYLEUI_PYTHON
			return 0
		fi
		if [ "$candidate" = "${KSTYLEUI_PYTHON:-}" ]; then
			echo "warning: KSTYLEUI_PYTHON=$KSTYLEUI_PYTHON failed the import check; falling back" >&2
		fi
	done
	echo "No Python found; install Python 3 or set KSTYLEUI_PYTHON." >&2
	return 2
}

load_machine_gate_config

if [ "${BASH_SOURCE[0]}" = "$0" ]; then
	cd "$(dirname "${BASH_SOURCE[0]}")/../.." || exit 2
	pick_python || exit 2
	exec "${py[@]}" Tools/regression/run_all.py "$@"
fi
