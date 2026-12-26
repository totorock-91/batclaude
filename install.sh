#!/usr/bin/env bash
# batclaude - install "Open Claude Code here" in the file manager's context menu.
#
#   ./install.sh                     the entry on folders, and Ctrl+Meta+C in Dolphin
#   ./install.sh --with-files        KDE: also add the entry on files (opens their folder)
#   ./install.sh --without-files     remove that one
#   ./install.sh --shortcut KEYS     another Dolphin shortcut for the entry
#   ./install.sh --shortcut none     remove it
#   ./install.sh --no-shortcut       leave Dolphin's shortcuts alone
#
# Run again, to update, it keeps the shortcut and the entry on files as they
# are, or as they are not, unless told otherwise.
#
# Dolphin (KDE) gets a service menu, Nautilus (GNOME) a script; each only when
# it is installed. Everything lands under $HOME; nothing is written
# system-wide, and nothing needs root.

# Ubuntu's sh is dash, and "sh install.sh" would run this file with it.
if [ -z "${BASH_VERSION:-}" ]; then exec bash "$0" "$@"; fi

set -eu

# With CDPATH exported, cd would also print the directory ("bash
# batclaude/install.sh" from the folder above) and SRC would hold it twice.
SRC=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
BIN_DIR="$HOME/.local/bin"
DATA_DIR="${XDG_DATA_HOME:-$HOME/.local/share}"
MENU_DIR="$DATA_DIR/kio/servicemenus"
ICON_DIR="$DATA_DIR/icons/hicolor/scalable/apps"
SCRIPT_DIR="$DATA_DIR/nautilus/scripts"
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/batclaude"
BIN="$BIN_DIR/claude-here"
UPDATE=0            # 1 when the KDE entry is there already
WITH_FILES=""       # empty: as it is, so none the first time
WITH_SHORTCUT=1
SHORTCUT=""         # empty: as it is, Ctrl+Meta+C the first time
SHORTCUT_NOW=""     # the keys Dolphin has once this is done, for the last lines
NAUTILUS_ENTRY=0    # 1 once the Nautilus script is in place, likewise

say()  { printf '  %s\n' "$*"; }
warn() { printf 'warning: %s\n' "$*" >&2; }
fail() { printf 'error: %s\n' "$*" >&2; exit 1; }
have() { command -v "$1" >/dev/null 2>&1; }

while [ $# -gt 0 ]; do
    case "$1" in
        --with-files) WITH_FILES=1 ;;
        --without-files) WITH_FILES=0 ;;
        --no-shortcut) WITH_SHORTCUT=0 ;;
        --shortcut)
            shift
            # "--shortcut --no-shortcut" would otherwise take the next option
            # for the keys; "-" alone is the Minus key.
            case "${1:-}" in
                "")  fail "--shortcut needs a key combination, e.g. 'Ctrl+Meta+C'" ;;
                -?*) fail "--shortcut needs a key combination, e.g. 'Ctrl+Meta+C', not '$1'" ;;
            esac
            SHORTCUT="$1"
            ;;
        -h|--help) sed -n '2,16p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *) fail "unknown option: $1" ;;
    esac
    shift
done

printf 'batclaude\n'

# Everything goes under the home of whoever runs this. Through sudo that is
# root's home, or, with HOME kept, the user's own home filled with files root
# owns - a dolphinui.rc that Dolphin can no longer write among them.
if [ -n "${SUDO_USER:-}" ] && [ "$(id -u)" -eq 0 ]; then
    fail "run ./install.sh as $SUDO_USER, without sudo: it installs into the home of whoever runs it."
fi

# The launcher's path is written into a .desktop Exec line, a sed replacement
# and a shell script; these characters would need a different escape in each.
case "$BIN" in
    *[\"\'\$\`\\\|\&%]*|*$'\n'*)
        fail "$BIN holds a character this installer does not escape (\" ' \$ \` \\ | & %)." ;;
esac

# --- checks -----------------------------------------------------------------
KDE=0; GNOME=0
if have dolphin || have plasmashell; then KDE=1; fi
if have nautilus; then GNOME=1; fi
if [ "$KDE" -eq 0 ] && [ "$GNOME" -eq 0 ]; then
    warn "neither Dolphin nor Nautilus was found, so no menu entry is installed.
         The 'claude-here' command is, and works from any terminal."
fi

have claude \
    || warn "claude is not in PATH. The launcher also looks in ~/.local/bin, nvm,
         ~/.npm-global, volta, bun and Homebrew - see the 'claude' line below."

case ":$PATH:" in
    *":$BIN_DIR:"*) ;;
    *) warn "$BIN_DIR is not in PATH. The menu entry calls the script by its
         absolute path, so the menu works; the 'claude-here' command will not
         until the next login (on Ubuntu, ~/.profile adds it once it exists)." ;;
esac

# A running Dolphin reads the service menus and its shortcuts once, at start,
# and holds its own copy of dolphinui.rc in memory until it quits. Only this
# user's: another account's Dolphin reads its own file.
if [ "$KDE" -eq 1 ] && pgrep -x -u "$(id -u)" dolphin >/dev/null 2>&1; then
    warn "Dolphin is running. Close every window and open a new one afterwards;
         a Dolphin still running may also write its own dolphinui.rc back over
         the shortcut set below."
fi

# Asked once. With no display to open (an SSH session, a TTY), Dolphin aborts
# on --version, core dump included, unless Qt is told to draw offscreen; in a
# graphical session it is asked the plain way, as it always was.
DOLPHIN_VERSION=""
if have dolphin; then
    if [ -n "${WAYLAND_DISPLAY:-}${DISPLAY:-}" ]; then
        DOLPHIN_VERSION=$(dolphin --version 2>/dev/null | awk 'NR==1{print $2}')
    else
        DOLPHIN_VERSION=$(QT_QPA_PLATFORM=offscreen dolphin --version 2>/dev/null | awk 'NR==1{print $2}')
    fi
fi

# 26.04 is the first version that registers service menu entries as real
# actions, which is what lets one carry a keyboard shortcut.
dolphin_has_shortcuts() {
    local v="$DOLPHIN_VERSION" major minor
    major=${v%%.*}; v=${v#*.}; minor=${v%%.*}
    case "$major$minor" in ''|*[!0-9]*) return 1 ;; esac
    [ $(( 10#$major * 100 + 10#$minor )) -ge 2604 ]
}

# --- install ----------------------------------------------------------------
mkdir -p "$BIN_DIR" "$CONFIG_DIR"

install -m 755 "$SRC/src/bin/claude-here" "$BIN"
say "installed $BIN"

# An Exec line splits on spaces, and the desktop entry spec reserves a few more
# characters outside quotes (( ) ; # ~ < > * ?); a quoted path is only
# written when needed, so the usual case stays the plain line KIO has always
# been given.
case "$BIN" in
    *[[:space:]\<\>~\;\*\?\#\(\)]*) BIN_EXEC="\"$BIN\"" ;;
    *)                               BIN_EXEC="$BIN" ;;
esac

install_menu() {
    local template="$1" name
    name=$(basename -- "$template" .in)
    sed -e "s|@BIN_EXEC@|$BIN_EXEC|g" -e "s|@BIN@|$BIN|g" "$template" > "$MENU_DIR/$name"
    # KIO ignores a service menu that is not executable.
    chmod 755 "$MENU_DIR/$name"
    say "installed $MENU_DIR/$name"
}

# Nautilus shows the file name as the label, in one language only.
case "${LC_ALL:-${LC_MESSAGES:-${LANG:-}}}" in
    fr*) SCRIPT_NAME="Ouvrir Claude Code ici" ;;
    *)   SCRIPT_NAME="Open Claude Code here" ;;
esac

if [ "$KDE" -eq 1 ]; then
    # Found by name in the hicolor theme, which every icon theme falls back to.
    # Nautilus scripts carry no icon, so only KDE gets it.
    install -D -m 644 "$SRC/src/icons/batclaude.svg" "$ICON_DIR/batclaude.svg"
    say "installed $ICON_DIR/batclaude.svg"
    mkdir -p "$MENU_DIR"
    [ ! -e "$MENU_DIR/batclaude-open-here.desktop" ] || UPDATE=1
    install_menu "$SRC/src/servicemenus/batclaude-open-here.desktop.in"
    if [ -z "$WITH_FILES" ] && [ -e "$MENU_DIR/batclaude-open-parent.desktop" ]; then
        WITH_FILES=1
    fi
    if [ "$WITH_FILES" = 1 ]; then
        install_menu "$SRC/src/servicemenus/batclaude-open-parent.desktop.in"
    else
        rm -f "$MENU_DIR/batclaude-open-parent.desktop"
    fi
fi

if [ "$GNOME" -eq 1 ]; then
    mkdir -p "$SCRIPT_DIR"
    # A Nautilus script is named by its label: one the user wrote under either
    # name has no "# batclaude" line, and is neither deleted nor replaced.
    # uninstall.sh goes by the same line.
    not_ours() { [ -e "$1" ] && ! grep -qs '^# batclaude' "$1"; }
    # One name at a time: a change of language must not leave the other behind.
    for old in "Open Claude Code here" "Ouvrir Claude Code ici"; do
        [ "$old" = "$SCRIPT_NAME" ] || not_ours "$SCRIPT_DIR/$old" || rm -f "$SCRIPT_DIR/$old"
    done
    if not_ours "$SCRIPT_DIR/$SCRIPT_NAME"; then
        warn "no Nautilus entry was installed: $SCRIPT_DIR/$SCRIPT_NAME
         is not from batclaude, and was kept. Rename it, then run this again."
    else
        sed "s|@BIN@|$BIN|g" "$SRC/src/nautilus/open-claude-here.in" > "$SCRIPT_DIR/$SCRIPT_NAME"
        # Nautilus only lists executable scripts.
        chmod 755 "$SCRIPT_DIR/$SCRIPT_NAME"
        say "installed $SCRIPT_DIR/$SCRIPT_NAME"
        NAUTILUS_ENTRY=1
    fi
fi

# Only the entry on directories gets the shortcut. Giving the same keys to the
# entry on files as well would make both actions ambiguous in the same window,
# and Qt then fires neither. The entry was just rewritten from its template,
# without keys in its label; setting the shortcut puts them back.
if [ "$KDE" -eq 0 ]; then
    :
elif [ "$WITH_SHORTCUT" -eq 1 ] && [ "$SHORTCUT" = none ]; then
    if "$BIN" --shortcut none >/dev/null; then
        say "shortcut removed from Dolphin"
    else
        warn "the shortcut could not be removed from Dolphin."
    fi
elif [ "$WITH_SHORTCUT" -eq 1 ] &&
     { [ -n "$SHORTCUT" ] || [ "$UPDATE" -eq 0 ] || ! dolphin_has_shortcuts; }; then
    if ! have dolphin; then
        warn "no shortcut was set: dolphin was not found."
    elif [ -z "$DOLPHIN_VERSION" ]; then
        warn "no shortcut was set: Dolphin's version could not be read.
         The context menu entry itself works."
    elif ! dolphin_has_shortcuts; then
        warn "no shortcut was set: Dolphin $DOLPHIN_VERSION is older than
         26.04, the first version that gives service menu entries a shortcut.
         The context menu entry itself works."
    elif set_to=$("$BIN" --shortcut "${SHORTCUT:-Ctrl+Meta+C}"); then
        SHORTCUT_NOW=$set_to
        say "shortcut $set_to in Dolphin"
    else
        warn "no shortcut was set; the menu entry itself is installed."
    fi
else
    # Setting the keys already there does not touch dolphinui.rc; it only
    # writes them back into the label.
    if ! kept=$("$BIN" --shortcut); then
        warn "the shortcut could not be read; the menu entry is installed."
    elif [ -z "$kept" ]; then
        say "no shortcut in Dolphin, as before"
    else
        if "$BIN" --shortcut "$kept" >/dev/null; then SHORTCUT_NOW=$kept; fi
        say "shortcut kept in Dolphin: $kept"
    fi
fi

if [ -e "$CONFIG_DIR/config" ]; then
    say "kept $CONFIG_DIR/config"
else
    install -m 644 "$SRC/src/config/config.example" "$CONFIG_DIR/config"
    say "created $CONFIG_DIR/config"
fi

# Harmless if the menus are read straight from disk, needed if they are cached.
# Plasma 6 ships kbuildsycoca6, Plasma 5 (Kubuntu 24.04) kbuildsycoca5.
if [ "$KDE" -eq 1 ]; then
    for sycoca in kbuildsycoca6 kbuildsycoca5; do
        if have "$sycoca"; then "$sycoca" >/dev/null 2>&1 || true; break; fi
    done
fi

# --- report -----------------------------------------------------------------
printf '\n'
"$BIN" --doctor
printf '\n'
if [ "$KDE" -eq 1 ]; then
    printf 'Dolphin: right-click a folder, "Open Claude Code here".\n'
    # Only keys that were really written: without python3, or on a Dolphin
    # too old, the warning above already said there is none.
    if [ -n "$SHORTCUT_NOW" ]; then
        printf 'Or select it, and press %s.\n' "$SHORTCUT_NOW"
    fi
    printf 'A Dolphin already running must be closed and reopened first.\n'
fi
if [ "$NAUTILUS_ENTRY" -eq 1 ]; then
    printf 'Nautilus: right-click a folder, Scripts, "%s".\n' "$SCRIPT_NAME"
    printf 'If it does not show, quit Nautilus with "nautilus -q" and open it again.\n'
fi
