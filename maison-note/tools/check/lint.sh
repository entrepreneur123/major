#!/usr/bin/env bash
# eslint over web/js. Needs tools/setup.sh lint. (eslint only looks below its own folder, so the files are copied there.)
R="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"; cd "$R/.work/lint" || { echo "run tools/setup.sh lint first"; exit 1; }
rm -rf js && cp -r "$R/web/js" js && cp "$R/tools/check/eslint.config.mjs" . && npx eslint -c eslint.config.mjs js && echo "eslint clean"
