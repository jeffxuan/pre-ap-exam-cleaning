#!/usr/bin/env zsh
set -u

REPO_ROOT="${0:A:h}"
INSTALL_DIR="$HOME/Applications/ExamClean"

/bin/mkdir -p "$INSTALL_DIR"
/bin/cp "$REPO_ROOT/ExamClean.command" "$INSTALL_DIR/ExamClean.command"
/bin/cp "$REPO_ROOT/README.md" "$INSTALL_DIR/README.md" 2>/dev/null || true
/bin/cp -R "$REPO_ROOT/assets" "$INSTALL_DIR/assets"
/bin/cp -R "$REPO_ROOT/bin" "$INSTALL_DIR/bin"
/bin/cp -R "$REPO_ROOT/lib" "$INSTALL_DIR/lib"
/bin/cp -R "$REPO_ROOT/ui" "$INSTALL_DIR/ui"
/bin/chmod +x "$INSTALL_DIR/ExamClean.command"
/bin/chmod +x "$INSTALL_DIR/bin/examclean"

/usr/bin/osascript -e "display dialog \"ExamClean was installed to ~/Applications/ExamClean. Double-click ExamClean.command there before opening Bluebook.\" buttons {\"OK\"} default button \"OK\" with title \"ExamClean\""
/usr/bin/open "$INSTALL_DIR"
