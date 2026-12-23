#!/usr/bin/env bash
# batclaude - remove the menu entries, their icon, the Dolphin shortcut and
# the script.
#
#   ./uninstall.sh            leaves ~/.config/batclaude/config in place
#   ./uninstall.sh --purge    removes the settings too

# Ubuntu's sh is dash, and "sh uninstall.sh" would run this file with it.
if [ -z "${BASH_VERSION:-}" ]; then exec bash "$0" "$@"; fi

set -eu

SRC=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
BIN_DIR="$HOME/.local/bin"
DATA_DIR="${XDG_DATA_HOME:-$HOME/.local/share}"
MENU_DIR="$DATA_DIR/kio/servicemenus"
SCRIPT_DIR="$DATA_DIR/nautilus/scripts"
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/batclaude"
DOLPHIN_RC="$DATA_DIR/kxmlgui5/dolphin/dolphinui.rc"
PURGE=0

while [ $# -gt 0 ]; do
    case "$1" in
        --purge) PURGE=1 ;;
        -h|--help) sed -n '2,7p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *) printf 'error: unknown option: %s\n' "$1" >&2; exit 1 ;;
    esac
    shift
done

# As for install.sh: through sudo, with HOME kept, dolphinui.rc would be
# rewritten as a file root owns, which Dolphin can no longer write.
if [ -n "${SUDO_USER:-}" ] && [ "$(id -u)" -eq 0 ]; then
    printf 'error: %s\n' "run ./uninstall.sh as $SUDO_USER, without sudo: it removes what was installed in the home of whoever runs it." >&2
    exit 1
fi

removed=0

# A running Dolphin keeps showing the entry until it is restarted, and holds its
# own copy of dolphinui.rc in memory, which it may write back with the shortcut.
# Only this user's: another account's Dolphin reads its own file.
if pgrep -x -u "$(id -u)" dolphin >/dev/null 2>&1; then
    printf 'warning: %s\n' "Dolphin is running. Close every window, then open a new one;
         a Dolphin still running may write the shortcut back into dolphinui.rc." >&2
fi

# The shortcut goes first: the launcher is what knows how to edit dolphinui.rc,
# and it is deleted just below. The copy inside the project stands in when the
# installed one is already gone.
SHORTCUT_TOOL="$BIN_DIR/claude-here"
[ -r "$SHORTCUT_TOOL" ] || SHORTCUT_TOOL="$SRC/src/bin/claude-here"
if [ -r "$SHORTCUT_TOOL" ]; then
    said=$(bash "$SHORTCUT_TOOL" --shortcut none 2>/dev/null) || said=""
    if [ -n "$said" ]; then
        printf '  %s\n' "$said"
        removed=1
    fi
fi
# No python3, or a dolphinui.rc it cannot read: say so. Without the menu entry
# those keys do nothing.
if grep -qs 'servicemenu_batclaude-' "$DOLPHIN_RC"; then
    printf 'warning: %s\n' "the shortcut could not be removed from $DOLPHIN_RC." >&2
fi

for target in "$MENU_DIR/batclaude-open-here.desktop" \
              "$MENU_DIR/batclaude-open-parent.desktop" \
              "$DATA_DIR/icons/hicolor/scalable/apps/batclaude.svg" \
              "$SCRIPT_DIR/Open Claude Code here" \
              "$SCRIPT_DIR/Ouvrir Claude Code ici" \
              "$BIN_DIR/claude-here"; do
    [ -e "$target" ] || continue
    # A Nautilus script is named by its label: one the user wrote under the
    # same name is not ours to delete.
    case "$target" in
        "$SCRIPT_DIR"/*)
            if ! grep -qs '^# batclaude' "$target"; then
                printf '  kept %s (not installed by batclaude)\n' "$target"
                continue
            fi ;;
    esac
    rm -f "$target"
    printf '  removed %s\n' "$target"
    removed=1
done

# Never deleted here: it is the state of Dolphin from before this project, and
# the user may have changed their own shortcuts since.
if [ -e "$DOLPHIN_RC.before-batclaude" ]; then
    printf '  kept %s\n' "$DOLPHIN_RC.before-batclaude"
fi

if [ "$PURGE" -eq 1 ] && [ -d "$CONFIG_DIR" ]; then
    rm -rf "$CONFIG_DIR"
    printf '  removed %s\n' "$CONFIG_DIR"
    removed=1
elif [ -d "$CONFIG_DIR" ]; then
    printf '  kept %s (use --purge to remove it)\n' "$CONFIG_DIR"
fi

[ "$removed" -eq 1 ] || printf '  nothing was installed\n'

for sycoca in kbuildsycoca6 kbuildsycoca5; do
    if command -v "$sycoca" >/dev/null 2>&1; then
        "$sycoca" >/dev/null 2>&1 || true
        break
    fi
done
