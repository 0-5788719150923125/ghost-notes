#!/bin/bash
# The app handing its place to a fresh one, in a KWin of its own with no screen (kwin_wayland --virtual): where each window is and
# whether it is on the taskbar, asked of KWin as it goes. Nothing is on the author's desktop, and the author's data is under a
# layer thrown away.
#
#   tests/app/out_of_sight_probe.sh OUT_DIR [NOTE.md] [SECONDS]      (a note whose path has no spaces)
#
# The fresh one is asked for once the first has had time to open its show, from this checkout (GHOST_FRESH_STEADY=1: from the newest
# copy scripts/steady.sh made). OUT_DIR gets app.txt (the app's log), kwin.txt and windows.txt. Good: one window on the taskbar at every asking, and the
# fresh one BORN clear (opacity 0). stages.txt: how many stage processes
# there were, and who started them (the show's own process: [StageFront]).
set -u
cd "$(dirname "$0")/../.."
if [ "${1:-}" != "--inside" ]; then
  mkdir -p "$1/config"; OUT=$(realpath "$1"); U=$HOME/.local/share/godot/app_userdata/ghost
  : > "$OUT/fresh"; : > "$OUT/stages.txt"; [ -e dist/fresh ] || touch dist/fresh
  QT_LOGGING_RULES="kwin_scripting.debug=true;js.debug=true;qml.debug=true" QT_FORCE_STDERR_LOGGING=1 \
    XDG_CONFIG_HOME=$OUT/config XDG_CURRENT_DESKTOP=KDE timeout $(( ${3:-100} + 15 )) \
    bwrap --dev-bind / / --ro-bind "$PWD" "$PWD" --bind "$OUT" "$OUT" --bind "$OUT/fresh" "$PWD/dist/fresh" \
      --overlay-src "$U" --tmp-overlay "$U" --perms 1777 --tmpfs /tmp/.X11-unix --unshare-net --die-with-parent \
      dbus-run-session kwin_wayland --virtual --width 2560 --height 1440 --xwayland --no-lockscreen --no-global-shortcuts \
      --socket ghost_probe_$$ --exit-with-session "$PWD/tests/app/out_of_sight_probe.sh --inside $OUT ${3:-100} ${2:-}" \
      > "$OUT/kwin.txt" 2>&1
  grep -a "js: AT" "$OUT/kwin.txt" | sed 's/^js: //' | uniq -c > "$OUT/windows.txt"
  cat "$OUT/windows.txt"; grep -a "js: BORN" "$OUT/kwin.txt"
  grep -aE "successor|took over|SCRIPT ERROR" "$OUT/app.txt"
  exit 0
fi
OUT=$2; END=$(( SECONDS + $3 )); NOTE=${4:-}
cat > "$OUT/list.js" <<'JS'
print("AT", workspace.windowList().filter(w => w.normalWindow).map(w => w.pid + (w.skipTaskbar ? " hidden" : " SHOWN")
	+ (w.active ? " active " : " ") + Math.round(w.frameGeometry.x) + "," + Math.round(w.frameGeometry.y) + " " + w.width + "x" + w.height
	+ " " + w.opacity).join(" | "));
JS
# each window as it comes, the moment it is there: BORN <pid> <opacity> <its place>; a fresh one never at 1
cat > "$OUT/born.js" <<'JS'
const said = [];
workspace.windowAdded.connect(w => {
	const t = new QTimer(); said.push(t); t.singleShot = true; t.interval = 0;
	t.timeout.connect(() => print("BORN", w.pid, w.opacity, Math.round(w.frameGeometry.x) + "," + Math.round(w.frameGeometry.y)));
	t.start();
});
JS
K="busctl --user call org.kde.KWin /Scripting org.kde.kwin.Scripting"
$K loadScript ss "$OUT/born.js" born > /dev/null; $K start > /dev/null
# (no lower than 5: the fresh one is to have somewhere to give way to; --print-fps: what it costs the one open)
nice -n 5 godot --path "$PWD" --print-fps --audio-driver Dummy --log-file "$OUT/log" --position 187,118 --resolution 1125x713 -- ${NOTE:+--note "$NOTE"} \
  > "$OUT/app.txt" 2>&1 &
n=0; asked=0; up=0
while [ $SECONDS -lt $END ]; do
  n=$((n + 1)); $K loadScript ss "$OUT/list.js" "list$n" > /dev/null; $K start > /dev/null
  # (60 askings after its show's process is up, or the 200th where it has none)
  [ $up = 0 ] && pgrep -f -- '^/usr/bin/godot .*--stage' > /dev/null && up=$n
  [ $asked = 0 ] && [ $n -ge $((up == 0 ? ${GHOST_ASK_AT:-200} : up + 60)) ] && asked=1 \
    && { [ -n "${GHOST_FRESH_STEADY:-}" ] && readlink -f dist/steady > "$OUT/fresh" || echo here > "$OUT/fresh"; }
  [ $((n % 5)) = 0 ] && echo "$SECONDS s: $(pgrep -fc -- '^/usr/bin/godot .*--stage')" >> "$OUT/stages.txt"
  sleep 0.4
done
