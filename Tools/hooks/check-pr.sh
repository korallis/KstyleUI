#!/usr/bin/env bash
# check-pr.sh: check a pull request's title, changelog line and version changes against <base-ref>.
# Usage: PR_TITLE=<title> PR_BODY=<body> PR_LABELS=<labels> bash Tools/hooks/check-pr.sh <base-ref>
# PR_BODY_FILE names a file holding the body, read when PR_BODY is unset. The title is checked when PR_TITLE is set.
# PR_LABELS holds label names separated by commas or newlines. Exit 0 passes, 1 fails, 2 is a usage error or an input,
# label or file it cannot read.
set -uo pipefail

base=${1:-}
if [ -z "$base" ] || ! git rev-parse --verify --quiet "$base^{commit}" >/dev/null; then
	echo "check-pr: unknown base ref '${base}'. Usage: bash Tools/hooks/check-pr.sh <base-ref>" >&2
	exit 2
fi
if ! merge_base=$(git merge-base "$base" HEAD); then
	echo "check-pr: '$base' and HEAD share no history" >&2
	exit 2
fi
if [ -z "${PR_BODY+set}" ] && [ -n "${PR_BODY_FILE:-}" ]; then
	if ! PR_BODY=$(cat -- "$PR_BODY_FILE"); then
		echo "check-pr: cannot read PR_BODY_FILE '$PR_BODY_FILE'" >&2
		exit 2
	fi
fi

# Folders that never ship. Every other path is part of the addon.
dev_dirs=(Tools docs research_notes reports .github)
excludes=()
for dir in "${dev_dirs[@]}"; do
	excludes+=(":!$dir/")
done

is_shipped() {
	local dir
	for dir in "${dev_dirs[@]}"; do
		[[ $1 == "$dir"/* ]] && return 1
	done
	return 0
}

# The label names in PR_LABELS, lowercased and trimmed. Labels that cannot be read grant no exemption: the check stops.
labels=()
if [ -n "${PR_LABELS:-}" ]; then
	if ! names=$(printf '%s\n' "$PR_LABELS" | tr ',' '\n' | tr '[:upper:]' '[:lower:]' | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//'); then
		echo "check-pr: cannot read the labels in PR_LABELS" >&2
		exit 2
	fi
	while IFS= read -r name; do
		labels+=("$name")
	done <<<"$names"
fi

# has_label <lowercase name>
has_label() {
	local name
	for name in ${labels[@]+"${labels[@]}"}; do
		[ "$name" = "$1" ] && return 0
	done
	return 1
}

# Print found when PR_BODY has a line under "## Changelog" that starts Added:, Changed: or Fixed: and says something,
# and missing when it has none. A level 1 or 2 heading ends the section. Text inside HTML comments does not count.
has_changelog() {
	printf '%s\n' "${PR_BODY:-}" | awk '
		{
			sub(/\r$/, "")
			line = $0
			out = ""
			while (1) {
				if (incomment) {
					i = index(line, "-->")
					if (!i) { line = ""; break }
					line = substr(line, i + 3)
					incomment = 0
				}
				i = index(line, "<!--")
				if (!i) { out = out line; break }
				out = out substr(line, 1, i - 1)
				line = substr(line, i + 4)
				incomment = 1
			}
		}
		out ~ /^##?[ \t]/ {
			section = (out ~ /^##[ \t]+[Cc]hangelog[ \t]*$/)
			next
		}
		section && out ~ /^[ \t]*([-*+][ \t]+)?(Added|Changed|Fixed):[ \t]*[^ \t]/ { found = 1 }
		END { print found ? "found" : "missing" }
	'
}

# Read file text on stdin and print the release markers it sets: "## Version:" lines when $1 is toc,
# CODE_BUILD assignments when $1 is lua. Line endings, spacing and Lua comments do not count.
marker_values() {
	awk -v toc="$([ "$1" = toc ] && echo 1)" '
		{ sub(/\r$/, "") }
		toc && /^##[ \t]*Version[ \t]*:/ {
			sub(/^##[ \t]*Version[ \t]*:[ \t]*/, "")
			sub(/[ \t]+$/, "")
			print $0
		}
		!toc && /CODE_BUILD[ \t]*=([^=]|$)/ {
			sub(/^.*CODE_BUILD[ \t]*=[ \t]*/, "")
			sub(/[ \t]*--.*$/, "")
			sub(/[ \t;]+$/, "")
			print $0
		}
	'
}

# The markers one file sets at a revision. A file that cannot be read stops the check: it must not read as one without markers.
file_markers() {
	if ! git show "$1:$2" | marker_values "${2##*.}"; then
		echo "check-pr: cannot read $2 at $1" >&2
		exit 2
	fi
}

# Every distinct marker value that the shipped files of one kind (toc or lua) set at a revision.
# This catches a marker that moves to another file, which a per-file comparison misses.
tree_markers() {
	local rev=$1 kind=$2 needle out status
	needle=$([ "$kind" = toc ] && echo Version || echo CODE_BUILD)
	out=$(git grep -h -I -F -e "$needle" "$rev" -- "*.$kind" "${excludes[@]}")
	status=$?
	if [ "$status" -gt 1 ]; then
		echo "check-pr: git grep failed at $rev" >&2
		return 2
	fi
	printf '%s\n' "$out" | marker_values "$kind" | sort -u
}

joined() {
	if [ -z "$1" ]; then
		echo "none"
	else
		printf '%s' "${1//$'\n'/, }"
	fi
}

# The changed paths end with a marker that only a successful git diff writes. A read fails the same way at the end of the
# list and on an error, so the list counts as read only when the loop reaches the marker.
shipped=()
marker_changes=()
complete=
while IFS= read -r -d '' status; do
	if [ "$status" = END ]; then
		complete=1
		break
	fi
	IFS= read -r -d '' old || break
	path=$old
	case $status in
		R* | C*) IFS= read -r -d '' path || break ;;
	esac
	is_shipped "$old" && shipped+=("$old")
	[ "$path" != "$old" ] && is_shipped "$path" && shipped+=("$path")
	case $status in
		M | R*) ;;
		*) continue ;;
	esac
	is_shipped "$old" && is_shipped "$path" || continue
	[[ $path == *.toc || $path == *.lua ]] || continue
	old_markers=$(file_markers "$merge_base" "$old") || exit 2
	new_markers=$(file_markers HEAD "$path") || exit 2
	if [ "$old_markers" != "$new_markers" ]; then
		marker_changes+=("$path")
	fi
done < <(git diff -z --name-status -M "$merge_base" HEAD && printf 'END\0')
if [ -z "$complete" ]; then
	echo "check-pr: cannot read the list of files changed against '$base'" >&2
	exit 2
fi

marker_moves=()
for kind in toc lua; do
	before=$(tree_markers "$merge_base" "$kind") || exit 2
	after=$(tree_markers HEAD "$kind") || exit 2
	if [ "$before" != "$after" ]; then
		name=$([ "$kind" = toc ] && echo "the TOC '## Version' values" || echo "CODE_BUILD")
		marker_moves+=("$name change from $(joined "$before") to $(joined "$after")")
	fi
done

failed=0
if [ -n "${PR_TITLE+set}" ]; then
	pattern='^(feat|fix|perf|refactor|docs|test|ci|build|chore|revert)(\([a-z0-9-]+\))?: [^[:space:]]'
	if ! [[ $PR_TITLE =~ $pattern ]]; then
		printf 'check-pr: title: %s\n' "$PR_TITLE"
		echo "  The title must read 'type(scope): summary'. Types: feat fix perf refactor docs test ci build chore revert."
		echo "  The scope is optional and uses lowercase letters, digits and hyphens."
		failed=1
	fi
fi
if [ "${#shipped[@]}" -gt 0 ] && ! has_label "no changelog"; then
	changelog=$(has_changelog) || changelog=
	case $changelog in
		found) ;;
		missing)
			echo "check-pr: this PR changes shipped files (${shipped[0]}$([ "${#shipped[@]}" -gt 1 ] && echo " and $((${#shipped[@]} - 1)) more"))."
			echo "  Add a line under '## Changelog' in the PR body that starts 'Added:', 'Changed:' or 'Fixed:'."
			echo "  A PR that changes only tooling or docs takes the label 'no changelog' instead."
			failed=1
			;;
		*)
			echo "check-pr: cannot read the changelog in the PR body" >&2
			exit 2
			;;
	esac
fi
if [ $((${#marker_changes[@]} + ${#marker_moves[@]})) -gt 0 ] && ! has_label "release"; then
	for path in ${marker_changes[@]+"${marker_changes[@]}"}; do
		echo "check-pr: $path changes its '## Version' line or CODE_BUILD."
	done
	for move in ${marker_moves[@]+"${marker_moves[@]}"}; do
		echo "check-pr: $move."
	done
	echo "  Only a PR labelled 'release' may change a version or CODE_BUILD."
	failed=1
fi

if [ "$failed" -eq 0 ]; then
	echo "check-pr: ok (${#shipped[@]} shipped files changed)"
fi
exit "$failed"
