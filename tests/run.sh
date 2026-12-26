#!/usr/bin/env bash
# batclaude - the tests.
#
#   ./tests/run.sh              all of them
#   ./tests/run.sh shortcut     one group: a t_ function below, without its t_
#
# install.sh, uninstall.sh and claude-here run in throwaway homes, with a PATH
# that holds only common tools and fakes: dolphin, the terminals, kdialog,
# busctl and claude write down what they are given. The real home, the desktop
# and the real Dolphin are never touched. The groups run all at once.
#
# What the fakes cannot tell: what a real Dolphin, Nautilus or terminal does.

# Folder names and arguments that hold a $ are the point.
# shellcheck disable=SC2016

set -u
ROOT=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
TOOLS="awk basename bash cat chmod cmp cp cut dirname env find grep head id
       install ln ls mkdir mktemp mv python3 readlink rm sed setsid sh sleep
       sort tail touch tr"

# --- one group: its home, its fakes ------------------------------------------

fake() { cat > "$FAKE/$1"; chmod +x "$FAKE/$1"; }

# new_home [NAME]: an empty home, on KDE with Dolphin and Konsole.
new_home() {
    local tool name
    T=$(mktemp -d "$WORK/home.XXXXXX")
    H="$T/${1:-user}" FAKE="$T/fake" LOG="$T/log"
    mkdir -p "$H" "$FAKE" "$LOG" "$T/tools"
    for tool in $TOOLS; do ln -s "$(type -P "$tool")" "$T/tools/$tool"; done
    BIN="$H/.local/bin/claude-here"
    MENU="$H/.local/share/kio/servicemenus/batclaude-open-here.desktop"
    PARENT="$H/.local/share/kio/servicemenus/batclaude-open-parent.desktop"
    RC="$H/.local/share/kxmlgui5/dolphin/dolphinui.rc"
    CONFIG="$H/.config/batclaude/config"
    SCRIPTS="$H/.local/share/nautilus/scripts"

    fake dolphin <<'X'
#!/bin/sh
echo "dolphin ${FAKE_DOLPHIN-26.12.0}"
X
    fake claude <<'X'
#!/usr/bin/env bash
if [ "${1:-}" = --version ]; then echo '9.9.9 (fake)'; exit; fi
env > "$LOG/env"
printf '%s' "$PWD" > "$LOG/cwd"
: > "$LOG/args"
for arg; do printf '[%s]' "$arg" >> "$LOG/args"; done
touch "$LOG/claude"
exit "${FAKE_STATUS:-0}"
X
    # Runs what follows its options, as a terminal would; no window.
    fake konsole <<'X'
#!/usr/bin/env bash
printf '%s\n' "${0##*/}" "$@" > "$LOG/terminal"
while [ $# -gt 0 ]; do
    case "$1" in */claude-here) "$@" </dev/null > "$LOG/window" 2>&1; touch "$LOG/closed"; exit ;; esac
    shift
done
X
    fake kdialog <<'X'
#!/usr/bin/env bash
printf '%s\n' "$@" > "$LOG/dialog"
exit "${FAKE_ANSWER:-0}"
X
    # Dolphin on D-Bus: one window, titled FAKE_TITLE, that shows FAKE_SHOWN.
    fake busctl <<'X'
#!/usr/bin/env bash
[ -n "${FAKE_SHOWN:-}" ] || exit 1
case "$*" in
    *ListNames)                       echo 'as 2 "org.kde.dolphin-42" "org.kde.KWin"' ;;
    *Introspect)                      echo 's "<node name=\"Dolphin_1\"/>"' ;;
    *isActiveWindow)                  echo 'b true' ;;
    *"actionIsEnabled s invert_selection") echo "b ${FAKE_SELECTED:-false}" ;;
    *actionIsEnabled*)                echo "b ${FAKE_TABS:-false}" ;;
    *windowTitle)                     echo "v s \"$FAKE_TITLE\"" ;;
    *"isUrlOpen s $FAKE_SHOWN")       echo 'b true' ;;
    *isUrlOpen*)                      echo "b ${FAKE_TABS:-false}" ;;
    *) exit 1 ;;
esac
X
    for name in pgrep kbuildsycoca6 kreadconfig6; do printf '#!/bin/sh\nexit 1\n' | fake "$name"; done
}

# run [NAME=VALUE...] COMMAND: what the desktop would run, with its environment.
run() {
    env -i HOME="$H" PATH="$FAKE:$T/tools" LANG=C.UTF-8 LOG="$LOG" \
        XDG_CURRENT_DESKTOP=KDE WAYLAND_DISPLAY=fake "$@"
}

install_it()   { OUT=$(run "$ROOT/install.sh" "$@" 2>&1); }
uninstall_it() { OUT=$(run "$ROOT/uninstall.sh" "$@" 2>&1); }

# here [NAME=VALUE...] -- ARGS: claude-here ARGS, with what it says in OUT.
here() {
    local -a vars=()
    while [ "$1" != -- ]; do vars+=("$1"); shift; done
    shift
    rm -f "${LOG:?}"/*
    OUT=$(run "${vars[@]}" "$BIN" "$@" 2>&1)
}

# claude-here lets go of the terminal at once: wait for a trace of it.
appears() {
    local i
    for ((i = 0; i < 100; i++)); do [ -e "$LOG/$1" ] && return; sleep 0.05; done
    return 1
}
stays_away() { sleep 0.3; [ ! -e "$LOG/$1" ]; }

# --- checks -------------------------------------------------------------------

pass() { echo ok >> "$RESULT"; }
flunk() { printf 'FAIL %s: %s\n' "$GROUP" "$*"; echo no >> "$RESULT"; }
check() { local what="$1"; shift; if "$@"; then pass; else flunk "$what"; fi; }
is() { if [ "$2" = "$3" ]; then pass; else flunk "$1"$'\n'"       got:  $2"$'\n'"       want: $3"; fi; }
says() { case "$2" in *"$3"*) pass ;; *) flunk "$1"$'\n'"       want: ...$3..."$'\n'"       got, at the end:"$'\n'"$(tail -n 6 <<<"$2")" ;; esac; }
says_not() { case "$2" in *"$3"*) flunk "$1"$'\n'"       has:  $3" ;; *) pass ;; esac; }

# opens WHAT DIR [NAME=VALUE...] -- ARGS: claude-here ARGS starts claude in DIR.
opens() {
    local what="$1" dir="$2"; shift 2
    here "$@"
    if appears claude; then is "$what" "$(cat "$LOG/cwd")" "$dir"; else flunk "$what: claude not started. $OUT"; fi
}

# --- the groups ---------------------------------------------------------------

t_install() {
    new_home
    install_it; is "exit status" $? 0
    check "launcher"       cmp -s "$BIN" "$ROOT/src/bin/claude-here"
    check "launcher runs"  test -x "$BIN"
    check "menu runs"      test -x "$MENU"
    check "icon"           test -r "$H/.local/share/icons/hicolor/scalable/apps/batclaude.svg"
    check "config"         cmp -s "$CONFIG" "$ROOT/src/config/config.example"
    check "no entry on files" test ! -e "$PARENT"
    check "no Nautilus entry" test ! -e "$SCRIPTS"
    says "keys in the label" "$(cat "$MENU")" 'Name[fr]=Ouvrir Claude Code ici\tCtrl+Meta+C'
    says "keys in Dolphin"   "$(cat "$RC")" 'openClaudeHere" shortcut="Ctrl+Meta+C"'
    says "Exec"              "$(cat "$MENU")" "Exec=$BIN --menu %f"
    says_not "no placeholder left" "$(cat "$MENU")" '@BIN'
    if type -P desktop-file-validate >/dev/null; then
        check "valid entry" desktop-file-validate "$MENU"
    fi
    cp "$RC" "$T/rc"; echo 'HOLD=never' > "$CONFIG"
    install_it; is "again: exit status" $? 0
    check "again: dolphinui.rc as it was" cmp -s "$RC" "$T/rc"
    is    "again: config kept" "$(cat "$CONFIG")" 'HOLD=never'
    is "sudo refused" "$(run SUDO_USER=x "$ROOT/install.sh" >/dev/null 2>&1; echo $?)" "$([ "$(id -u)" -eq 0 ] && echo 1 || echo 0)"
}

# Installing again is how batclaude is updated: what was chosen stays.
t_update() {
    new_home; install_it --with-files --shortcut 'Ctrl+Alt+Y'
    cp "$RC" "$T/rc"; echo old > "$PARENT"
    install_it; is "exit status" $? 0
    here -- --shortcut; is "keys kept" "$OUT" "Ctrl+Alt+Y"
    check "dolphinui.rc as it was" cmp -s "$RC" "$T/rc"
    says "label kept" "$(cat "$MENU")" 'here\tCtrl+Alt+Y'
    says "entry on files kept, and updated" "$(cat "$PARENT" 2>&1)" "Exec=$BIN %f"
    install_it; says "says which keys" "$OUT" "press Ctrl+Alt+Y"
    install_it --without-files; check "--without-files" test ! -e "$PARENT"
    install_it; check "entry on files stays away" test ! -e "$PARENT"
    install_it --shortcut 'Meta+F5'; here -- --shortcut; is "other keys" "$OUT" "Meta+F5"
    install_it --shortcut none; install_it; is "no keys: exit status" $? 0
    says_not "no keys: none announced" "$OUT" "Or select it"
    here -- --shortcut; is "no keys: kept so" "$OUT" ""
    install_it --no-shortcut; here -- --shortcut; is "--no-shortcut" "$OUT" ""
    # The keys of Dolphin's own dialog are not in the label yet.
    install_it --shortcut 'Ctrl+Alt+Y'; sed -i 's/"Ctrl+Alt+Y"/"Meta+F6"/' "$RC"
    install_it; says "keys set in Dolphin" "$(cat "$MENU")" 'here\tMeta+F6'
    echo '<gui' > "$RC"; install_it; is "damaged file: exit status" $? 0
    says "damaged file: said" "$OUT" "could not be read"
    is "damaged file: left alone" "$(cat "$RC")" '<gui'
}

t_homes() {
    local name
    for name in 'with space' '(x)' 'a#b' 'é'; do
        new_home "$name"
        install_it; is "home '$name'" $? 0
        opens "opens under '$name'" "$H" -- "$H"
    done
    new_home 'a$b'
    install_it; is "home 'a\$b' refused" $? 1
    says "and says why" "$OUT" "does not escape"
}

t_folders() {
    local name
    new_home; install_it
    for name in plain 'with space' 'é à' 'R&D <x>' "a'b\"c" 'back\slash' '%41pct' '100%' \
                'a$HOME' 'x$(id)`id`' '-dash' ' lead' 'trail ' 'semi;colon' '*glob?' $'two\nlines'; do
        mkdir -p "$H/d/$name"
        opens "folder '$name'" "$H/d/$name" -- "$H/d/$name"
        opens "menu '$name'"   "$H/d/$name" -- --menu "$H/d/$name"
    done
}

t_targets() {
    local url
    new_home; install_it; mkdir -p "$H/d/a b" "$H/d/locked"; touch "$H/d/a b/file"
    opens "file"          "$H/d/a b" -- "$H/d/a b/file"
    opens "file URL"      "$H/d/a b" -- "file://$H/d/a%20b"
    opens "localhost URL" "$H/d/a b" -- "file://localhost$H/d/a%20b"
    opens "root"          / -- /
    cd "$H/d" || return
    opens "current folder" "$H/d" --
    opens "CDPATH" "$H/d/a b" CDPATH="$H/d" -- 'a b'
    opens "arguments" "$H/d" -- . --continue 'a b' '$HOME' '50%' ''
    is "arguments reach claude" "$(cat "$LOG/args")" '[--continue][a b][$HOME][50%][]'
    for url in sftp://host/x file://server/share mtp:/x /nope; do
        here -- "$url"; is "$url refused" $? 1
        check "$url: a dialog" appears dialog
    done
    if [ "$(id -u)" -ne 0 ]; then
        chmod 000 "$H/d/locked"; here -- "$H/d/locked"; is "locked folder refused" $? 1
        says "locked folder" "$OUT" "permission denied"; chmod 755 "$H/d/locked"
    fi
    here WAYLAND_DISPLAY= -- "$H/d"; is "no display: refused" $? 1
    says "no display: what to type" "$OUT" "cd $H/d && claude"
    check "no display: no terminal" stays_away terminal
    here -- --nope; is "unknown option" $? 2
}

t_environment() {
    local pair
    local -a vars=(TERMINAL=kitty HOLD=x VERSION=v SELF=s CONFIG=c dir=1 term=2 cmd=3 title=4 rc=5 bin=6 \
                   status=7 args=8 arg=9 target=t shown=u candidate=w order=o pair=p KEPT=k)
    new_home; install_it
    opens "with the session's variables" "$H" "${vars[@]}" -- "$H"
    for pair in "${vars[@]}"; do check "$pair unchanged in claude" grep -qxF "$pair" "$LOG/env"; done
}

t_config() {
    new_home; install_it
    printf 'CLAUDE_ARGS=(--model opus)\nTERMINAL_ARGS=(--profile "C D")\n' > "$CONFIG"
    opens "arguments set" "$H" -- "$H" --continue
    is   "CLAUDE_ARGS first" "$(cat "$LOG/args")" '[--model][opus][--continue]'
    says "TERMINAL_ARGS" "$(cat "$LOG/terminal")" $'--profile\nC D\n'
    printf 'CLAUDE_ARGS=\nTERMINAL_ARGS=\nHOLD=\nX=$NOT_SET\n' > "$CONFIG"
    opens "empty settings" "$H" -- "$H"
    is "no empty argument" "$(cat "$LOG/args")" ''
    echo 'CLAUDE_ARGS=(' > "$CONFIG"
    opens "syntax error: defaults" "$H" -- "$H"
    here -- --doctor; says "syntax error: --doctor" "$OUT" "SYNTAX ERROR"
    echo 'TERMINAL=nope' > "$CONFIG"
    here -- "$H"; is "unknown terminal refused" $? 1
    says "unknown terminal" "$OUT" "'nope' not found"
    echo "CLAUDE_BIN=$H/nope" > "$CONFIG"
    here -- "$H"; check "wrong CLAUDE_BIN: window" appears closed
    says "wrong CLAUDE_BIN" "$(cat "$LOG/window")" "CLAUDE_BIN is set to $H/nope"
    echo "CLAUDE_BIN=$H" > "$CONFIG"
    here -- "$H"; check "CLAUDE_BIN is a folder: window" appears closed
    says "CLAUDE_BIN is a folder" "$(cat "$LOG/window")" "is not an executable file"
    here -- --doctor; says "CLAUDE_BIN is a folder: --doctor" "$OUT" "is not an executable file"
    : > "$CONFIG"
    here FAKE_STATUS=3 -- "$H"; check "claude fails: window" appears closed
    says "claude fails: window kept" "$(cat "$LOG/window")" "status 3. Press Enter"
    here -- "$H"; check "claude ends: window" appears closed
    says_not "claude ends: window closed" "$(cat "$LOG/window")" "Press Enter"
}

t_terminals() {
    local name
    new_home; install_it; mkdir "$H/a b"
    while read -r name want; do
        [ "$name" = konsole ] || ln "$FAKE/konsole" "$FAKE/$name"
        echo "TERMINAL=$name" > "$CONFIG"
        opens "$name" "$H/a b" -- "$H/a b" --continue
        is "$name: options" "$(sed -n '2,/claude-here$/p' "$LOG/terminal" | sed '$d' | tr '\n' ' ')" "${want//DIR/$H/a b}${want:+ }"
    done <<'X'
konsole --workdir DIR -e
ptyxis --new-window --working-directory=DIR --
gnome-terminal --working-directory=DIR --
kgx --working-directory=DIR --
xfce4-terminal --working-directory=DIR -x
alacritty --working-directory DIR -e
kitty --directory DIR
foot --working-directory=DIR
xterm -e
ghostty -e
other -e
X
}

# Dolphin gives the folder from before: claude-here asks (see left_behind).
t_left_behind() {
    new_home; install_it; mkdir -p "$H/old" "$H/new"
    local -a window=(FAKE_SHOWN="$H/new" FAKE_TITLE=new)
    here "${window[@]}" FAKE_ANSWER=2 -- --menu "$H/old"
    says  "asks" "$(cat "$LOG/dialog" 2>&1)" "its window shows 'new'"
    check "Cancel: nothing" stays_away claude
    opens "Continue" "$H/old" "${window[@]}" -- --menu "$H/old"
    opens "folder on screen" "$H/new" "${window[@]}" -- --menu "$H/new"
    check "no question" test ! -e "$LOG/dialog"
    opens "folder selected" "$H/old" "${window[@]}" FAKE_SELECTED=true -- --menu "$H/old"
    check "selected: no question" test ! -e "$LOG/dialog"
    here "${window[@]}" FAKE_TABS=true FAKE_ANSWER=2 -- --menu "$H/old"
    check "open in another tab: asks" test -e "$LOG/dialog"
    opens "no answer from Dolphin" "$H/old" -- --menu "$H/old"
}

# As Dolphin writes it, header included.
dolphin_rc() {
    mkdir -p "${RC%/*}"
    cat > "$RC" <<'X'
<?xml version='1.0'?>
<!DOCTYPE gui SYSTEM 'kpartgui.dtd'>
<gui version="47" name="dolphin" translationDomain="dolphin">
 <MenuBar>
  <Menu name="file"><Action name="new_menu"/></Menu>
 </MenuBar>
 <ActionProperties scheme="Default">
  <Action name="edit_undo" priority="0"/>
  <Action name="go_home" shortcut="Alt+Home; Ctrl+Alt+H"/>
 </ActionProperties>
</gui>
X
    cp "$RC" "$T/rc"
}

t_shortcut() {
    local keys
    new_home; dolphin_rc; install_it
    check "copy of Dolphin's file" cmp -s "$RC.before-batclaude" "$T/rc"
    here -- --shortcut; is "read" "$OUT" "Ctrl+Meta+C"
    here -- --shortcut 'Ctrl+Alt+Y'; is "set" $? 0
    here -- --shortcut; is "set, read back" "$OUT" "Ctrl+Alt+Y"
    says "label" "$(cat "$MENU")" 'Name=Open Claude Code here\tCtrl+Alt+Y'
    here -- --shortcut none; is "none" $? 0
    check "none: Dolphin's file back, byte for byte" cmp -s "$RC" "$T/rc"
    says_not "none: label" "$(cat "$MENU")" '\t'"Ctrl"
    for keys in Maj+C off Ctrl Ctrl+ Ctrl+Suppr CtrlMetaC Ctrl+Meta+Foo C+Ctrl 'Ctrl+K, Suppr' 'Ctrl+K; Suppr' ' ' F36; do
        here -- --shortcut "$keys"; is "'$keys' refused" $? 1
    done
    says "refused: says why" "$OUT" "'F36' is not a key Dolphin knows"
    here -- --shortcut -h; is "-h refused" $? 2
    check "refused: nothing written" cmp -s "$RC" "$T/rc"
    echo '<gui' > "$RC"
    here -- --shortcut 'Ctrl+Alt+Y'; is "damaged file: refused" $? 1
    is "damaged file: said in one line" "$(printf '%s\n' "$OUT" | grep -c .)" 1
    says "damaged file" "$OUT" "$RC could not be read"
    is "damaged file: left alone" "$(cat "$RC")" '<gui'
    cp "$T/rc" "$RC"
    for keys in 'ctrl+meta+c' 'Ctrl + Meta + C' Meta+F5 Ctrl+Meta+Del 'Meta+Page Up' Ctrl+Meta++ 'Ctrl+Meta+,' \
                'Ctrl+Meta+,, Ctrl+Meta+C' 'Ctrl+K, Ctrl+Meta+C' 'Ctrl+Meta++, Ctrl+K' 'Ctrl+Meta+C; Meta+F5' - Num+5; do
        here -- --shortcut "$keys"; is "'$keys' set" "$OUT" "$keys"
    done
    # Two actions on the same keys: Dolphin runs neither.
    cp "$T/rc" "$RC"
    for keys in Ctrl+Alt+C 'alt + ctrl + c' Ctrl+C Ctrl+Insert F5 'Meta+F5; Ctrl+T' Ctrl+Alt+H; do
        here -- --shortcut "$keys"; is "'$keys' refused: taken" $? 1
    done
    says "taken: by what" "$OUT" "Ctrl+Alt+H is already taken in Dolphin (go_home)"
    check "taken: nothing written" cmp -s "$RC" "$T/rc"
    sed -i 's/<Action name="go_home".*/<Action name="copy_location" shortcut=""\/>/' "$RC"
    here -- --shortcut Ctrl+Alt+C; is "freed in Dolphin: set" "$OUT" Ctrl+Alt+C
    here -- --doctor; says_not "freed in Dolphin: --doctor" "$OUT" DEAD
    # Keys kept from an older version, that never worked.
    cp "$T/rc" "$RC"; here -- --shortcut Meta+F5; sed -i 's/"Meta+F5"/"off"/' "$RC"
    here -- --shortcut off; is "already there: kept" $? 0
    says "already there: warned" "$OUT" "does not work: 'off' is not a key"
    here -- --doctor; says "already there: --doctor" "$OUT" "DEAD: 'off' is not a key"
    cp "$T/rc" "$RC"
    mv "$RC" "$T/elsewhere"; ln -s "$T/elsewhere" "$RC"
    here -- --shortcut 'Ctrl+Alt+Y'; check "a link stays one" test -L "$RC"
}

t_old_dolphin() {
    new_home
    OUT=$(run FAKE_DOLPHIN=25.12.3 "$ROOT/install.sh" 2>&1); is "exit status" $? 0
    says "says why" "$OUT" "older than"
    says_not "announces no keys" "$OUT" "press Ctrl"
    check "no dolphinui.rc" test ! -e "$RC"
    here FAKE_DOLPHIN=25.12.3 -- --shortcut 'Ctrl+Alt+Y'; is "--shortcut refused" $? 1
}

t_no_python() {
    new_home; rm "$T/tools/python3"
    install_it; is "exit status" $? 0
    says "says why" "$OUT" "python3 is needed"
    opens "the entry works" "$H" -- --menu "$H"
}

t_uninstall() {
    new_home; dolphin_rc; install_it --with-files
    check "entry on files" test -x "$PARENT"
    uninstall_it; is "exit status" $? 0
    check "Dolphin's file back, byte for byte" cmp -s "$RC" "$T/rc"
    is "what is left" "$(cd "$H" && find . -type f | sort | tr '\n' ' ')" \
       "./.config/batclaude/config ./.local/share/kxmlgui5/dolphin/dolphinui.rc ./.local/share/kxmlgui5/dolphin/dolphinui.rc.before-batclaude "
    new_home; install_it; uninstall_it --purge
    is "--purge: nothing left" "$(find "$H" -type f)" ""
    uninstall_it; says "nothing to remove" "$OUT" "nothing was installed"
}

t_nautilus() {
    local fr='Ouvrir Claude Code ici' en='Open Claude Code here'
    new_home; rm "$FAKE/dolphin"; mv "$FAKE/konsole" "$FAKE/ptyxis"
    printf '#!/bin/sh\necho "GNOME nautilus 51.0"\n' | fake nautilus
    run LANG=fr_FR.UTF-8 "$ROOT/install.sh" >/dev/null 2>&1; is "exit status" $? 0
    is "French name" "$(ls "$SCRIPTS")" "$fr"
    check "no KDE entry" test ! -e "$MENU"
    mkdir -p "$H/a b"; touch "$H/a b/file"
    picked() { rm -f "${LOG:?}"/*; run XDG_CURRENT_DESKTOP=GNOME "$@" "$SCRIPTS/$fr"; appears claude; cat "$LOG/cwd"; }
    is "folder"         "$(picked NAUTILUS_SCRIPT_SELECTED_FILE_PATHS="$H/a b"$'\n'"$H"$'\n')" "$H/a b"
    is "file"           "$(picked NAUTILUS_SCRIPT_SELECTED_FILE_PATHS="$H/a b/file"$'\n')" "$H/a b"
    is "folder on screen" "$(picked NAUTILUS_SCRIPT_CURRENT_URI="file://$H/a%20b")" "$H/a b"
    install_it; is "another language" "$(ls "$SCRIPTS")" "$en"
    echo mine > "$SCRIPTS/$fr"
    uninstall_it; is "the user's own script is kept" "$(ls "$SCRIPTS")" "$fr"
    run LANG=fr_FR.UTF-8 "$ROOT/install.sh" >/dev/null 2>&1; is "and not replaced" "$(cat "$SCRIPTS/$fr")" mine
}

# --- all at once --------------------------------------------------------------

WORK=$(mktemp -d)
trap 'chmod -R u+rwX "$WORK"; rm -rf "$WORK"' EXIT
if [ $# -eq 0 ]; then
    mapfile -t GROUPS_RUN < <(declare -F | sed -n 's/^declare -f t_//p')
else
    GROUPS_RUN=("$@")
fi
for GROUP in "${GROUPS_RUN[@]}"; do
    declare -F "t_$GROUP" >/dev/null || { printf 'no such group: %s\n' "$GROUP" >&2; exit 2; }
done
for GROUP in "${GROUPS_RUN[@]}"; do
    RESULT="$WORK/$GROUP.result"; : > "$RESULT"
    # A group that stops half way must not count as passed.
    ( "t_$GROUP"; echo end >> "$RESULT" ) > "$WORK/$GROUP.out" 2>&1 &
done
wait
passed=0 failed=0
for GROUP in "${GROUPS_RUN[@]}"; do
    RESULT="$WORK/$GROUP.result"
    cat "$WORK/$GROUP.out"
    ok=$(grep -c '^ok$' "$RESULT"); no=$(grep -c '^no$' "$RESULT")
    grep -q '^end$' "$RESULT" || { printf 'FAIL %s: stopped before its end\n' "$GROUP"; no=$((no + 1)); }
    printf '%-14s %3d ok%s\n' "$GROUP" "$ok" "$([ "$no" -eq 0 ] || printf ', %d FAILED' "$no")"
    passed=$((passed + ok)) failed=$((failed + no))
done
printf '%d ok, %d failed\n' "$passed" "$failed"
[ "$failed" -eq 0 ]
