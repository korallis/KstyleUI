#!/usr/bin/env bash
# gate.sh [fast|lint|lua|python|all|release] [run-all.sh options]: the checks before a push; the checks workflow on GitHub runs the tests on each pull request.
# fast (the default) is lint with the pre-commit hooks, luacheck included, on the files changed against the base only: about 15 seconds.
# lint checks every file; both check that luacheck is 1.2.0 and pre-commit is 4.7.0 (each --version must succeed and name that
# version on its first line) and, with PR_TITLE set, the pull request's wording
# (Tools/hooks/check-pr.sh reads PR_TITLE, PR_BODY or PR_BODY_FILE, and PR_LABELS).
# lua runs Tools/regression/run-all.sh; with no options that is --affected against the base.
# python runs the Python suite with the venv interpreter, one process per test file, half the CPUs at a time (every CPU on
# a GitHub-hosted runner; KSTYLEUI_PY_JOBS sets it), leaving out a tool's own tests when the tool is unchanged against
# the base (Tools/tests/run_suite.py). all runs lint, lua and python.
# release is all with every Lua and Python test file and LUA cleared, so run-all.sh picks its usual interpreter; the nightly workflow runs the same.
# A pass ends "gate passed (<group>) at <commit>" only when the working copy was clean and on that commit from start to end;
# the gate fails when git cannot read the working copy as it starts or ends.
# Environment: GATE_BASE is the base ref (default origin/staging); KSTYLEUI_PYTHON is the interpreter.
set -uo pipefail

here=$(dirname "${BASH_SOURCE[0]}") && cd "$here/.." || exit 2

group=${1:-fast}
label=$group
[ $# -gt 0 ] && shift
base=${GATE_BASE:-origin/staging}
source Tools/regression/run-all.sh
pick_python || exit 2

case "$group" in
fast | lint | lua | python | all) ;;
release)
	group=all
	set --
	export KSTYLEUI_FULL=1 KSTYLEUI_RELEASE=1
	unset LUA
	;;
*)
	echo "usage: scripts/gate.sh [fast|lint|lua|python|all|release] [run-all.sh options]" >&2
	exit 2
	;;
esac

failed=()

step() {
	local name=$1
	shift
	echo "== gate: $name"
	if "$@"; then
		return 0
	fi
	echo "== gate: $name FAILED" >&2
	failed+=("$name")
}

# A Lua startup script in LUA_INIT prints before a Lua tool's banner, so a version is asked without one.
tool_version() {
	local found status first
	found=$(env -u LUA_INIT -u LUA_INIT_5_2 -u LUA_INIT_5_3 -u LUA_INIT_5_4 "$1" --version 2>&1)
	status=$?
	first=${found%%$'\n'*}
	first=${first%$'\r'}
	if [ "$status" -ne 0 ]; then
		echo "'$1 --version' exited $status: $first" >&2
		return 1
	fi
	[ "$first" = "$2" ] && return 0
	echo "want '$2', found: $first" >&2
	return 1
}

git_failed() {
	echo "gate FAILED: git cannot read the working copy $1, so the gate cannot say what it checked" >&2
	exit 1
}

if ! start_commit=$(git rev-parse HEAD) || ! start_status=$(git status --porcelain --untracked-files=normal); then
	git_failed "before any test"
fi

if [ "$group" = fast ] || [ "$group" = lint ] || [ "$group" = all ]; then
	step "luacheck is 1.2.0" tool_version luacheck "Luacheck: 1.2.0"
	step "pre-commit is 4.7.0" tool_version pre-commit "pre-commit 4.7.0"
	[ -n "${PR_TITLE+set}" ] && step "check-pr against $base" bash Tools/hooks/check-pr.sh "$base"
	step "crlf --check" "${py[@]}" Tools/dev/crlf.py --check
	if [ "$group" = fast ]; then
		if since=$(git merge-base "$base" HEAD); then
			step "pre-commit on the files changed against $base" env -u SKIP pre-commit run --from-ref "$since" --to-ref HEAD --show-diff-on-failure
		else
			echo "== gate: cannot find the merge base with $base; checking every file" >&2
			step "pre-commit" env -u SKIP pre-commit run --all-files --show-diff-on-failure
		fi
	else
		step "pre-commit" env -u SKIP pre-commit run --all-files --show-diff-on-failure
	fi
	step "strings.py check" "${py[@]}" Tools/locale/strings.py check
	step "check-suppressions against $base" env SUPPRESSION_BASELINES=Tools/regression/pixel_allow.tsv bash scripts/check-suppressions.sh "$base"
fi

if [ "$group" = lua ] || [ "$group" = all ]; then
	[ $# -eq 0 ] && [ "$label" != release ] && set -- --affected "$base"
	step "run-all.sh $*" bash Tools/regression/run-all.sh "$@"
fi

if [ "$group" = python ] || [ "$group" = all ]; then
	step "python suite" env -u PR_TITLE -u PR_BODY -u PR_BODY_FILE -u PR_LABELS "${py[@]}" Tools/tests/run_suite.py "$base"
fi

if [ ${#failed[@]} -gt 0 ]; then
	echo "gate FAILED: ${failed[*]}" >&2
	exit 1
fi
if ! end_commit=$(git rev-parse HEAD) || ! end_status=$(git status --porcelain --untracked-files=normal); then
	git_failed "after the tests"
fi
if [ -n "$start_status" ] || [ -n "$end_status" ]; then
	echo "gate passed ($label) with uncommitted changes: commit them and run again before you push"
elif [ "$end_commit" != "$start_commit" ]; then
	echo "gate passed ($label) on a working copy that moved from $start_commit to $end_commit during the run: run again on the new commit"
else
	echo "gate passed ($label) at $start_commit"
fi
