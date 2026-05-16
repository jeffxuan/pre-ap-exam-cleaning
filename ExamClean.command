#!/usr/bin/env zsh
set -u

REPO_ROOT="${0:A:h}"
PYTHON_BIN="/usr/bin/python3"

if [[ ! -x "$PYTHON_BIN" ]]; then
  PYTHON_BIN="$(command -v python3)"
fi

if [[ -z "$PYTHON_BIN" ]]; then
  /usr/bin/osascript -e 'display dialog "ExamClean needs Python 3 to run the local UI." buttons {"OK"} default button "OK" with title "ExamClean"'
  exit 1
fi

"$PYTHON_BIN" "$REPO_ROOT/ui/server.py" "$REPO_ROOT"
