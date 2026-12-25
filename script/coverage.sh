#!/bin/sh
#/ script/coverage.sh prints the test coverage of each module as a Markdown table, and
#/ fails if the coverage of the `github` package is below the minimum.
#/ It reads the coverage.txt files that this command writes:
#/   script/test.sh -covermode atomic -coverprofile coverage.txt ./...
#/
#/ COVERAGE_MIN can be set to override the minimum percentage.

set -e

CDPATH="" cd -- "$(dirname -- "$0")/.."

: "${COVERAGE_MIN:=98}"

# coverage prints the percentage of covered statements in the profile $1. It ignores
# the generated accessors, which would hide untested lines in the rest of the package.
coverage() {
  awk '
    /^mode:/ || /\/github-accessors\.go:/ { next }
    { total += $2; if ($3 > 0) covered += $2 }
    END { if (total == 0) exit 1; printf "%.2f", 100 * covered / total }
  ' "$1"
}

echo "| Module | Coverage |"
echo "| --- | ---: |"

GITHUB_COVERAGE="$(coverage coverage.txt)"
echo "| github | $GITHUB_COVERAGE% |"

for dir in otel scrape tools; do
  COVERAGE="$(coverage "$dir/coverage.txt")"
  echo "| $dir | $COVERAGE% |"
done

if ! awk -v got="$GITHUB_COVERAGE" -v min="$COVERAGE_MIN" 'BEGIN { exit !(got + 0 >= min + 0) }'; then
  echo "The coverage of the github package is $GITHUB_COVERAGE%, below the minimum of $COVERAGE_MIN%." >&2
  exit 1
fi
