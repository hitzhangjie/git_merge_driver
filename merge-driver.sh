#!/bin/bash
# Custom merge driver to force conflict on any parallel change.
#
# Git calls this script with three arguments:
#   %O - ancestor's version (common base)
#   %A - current branch's version
#   %B - other branch's version
#
# This driver always produces a conflict when BOTH branches have modified
# the file relative to the common ancestor, regardless of whether the
# changes overlap textually.

ancestor_file="$1"
current_file="$2"
other_file="$3"

# Check if there are changes from ancestor in both branches.
# cmp -s returns 0 if files are the same, 1 if different.
cmp -s "$ancestor_file" "$current_file"
current_has_changes=$?

cmp -s "$ancestor_file" "$other_file"
other_has_changes=$?

# If both branches have made changes, force a conflict for manual review.
if [ $current_has_changes -ne 0 ] && [ $other_has_changes -ne 0 ]; then
  # Use git merge-file to generate a merged file with conflict markers if any
  # (or a clean merge if no textual conflict)
  git merge-file --diff3 "$current_file" "$ancestor_file" "$other_file"
  # Always exit with 1 to signal a conflict, forcing manual review.
  exit 1
else
  # If only one branch has changes, or none, a standard merge is fine.
  git merge-file --diff3 "$current_file" "$ancestor_file" "$other_file"
  exit $?
fi
