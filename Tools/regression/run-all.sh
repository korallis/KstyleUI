#!/usr/bin/env bash
# run-all.sh: run every Tools/regression/test-*.lua from the repository root under Lua 5.1, with a time and memory budget per file.
# pick_python: set py to the first Python that runs and names its own path, and export that path as KSTYLEUI_PYTHON.
pick_python() {
	local candidate path
	for candidate in "${KSTYLEUI_PYTHON:-}" "$HOME/.local/share/wow-dev/venv/bin/python" \
		"$HOME/.local/share/wow-dev/venv/Scripts/python.exe" py python3 python; do
		[ -n "$candidate" ] || continue
		py=("$candidate")
		[ "$candidate" = py ] && py+=(-3)
		if path=$("${py[@]}" -c 'import sys; print(sys.executable)' 2>/dev/null) && [ -n "$path" ]; then
			KSTYLEUI_PYTHON=$path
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

if [ "${BASH_SOURCE[0]}" = "$0" ]; then
	here=$(dirname "${BASH_SOURCE[0]}") && cd "$here/../.." || exit 2
	pick_python || exit 2
	exec "${py[@]}" Tools/regression/run_all.py "$@"
fi
