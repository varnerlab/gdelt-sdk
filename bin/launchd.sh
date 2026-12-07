#!/bin/bash
# Sets up (or removes) two macOS background jobs for the GDELT recorder:
#
#   recorder  starts when you log in, restarts after a crash, and keeps the
#             Mac from going to sleep while it runs
#   watchdog  checks the recorder every 10 minutes and raises a macOS
#             notification if it needs attention
#
# Usage (run from anywhere; use "bash" so no permission change is needed):
#   bash bin/launchd.sh install     create both jobs and start them
#   bash bin/launchd.sh status      show whether they are loaded, then run one check
#   bash bin/launchd.sh show        print the job files without installing anything
#   bash bin/launchd.sh uninstall   stop and remove both jobs
#
# Notes:
# - These are per-user jobs ("LaunchAgents"). They start when this user logs
#   in, not at power-on. Turn on automatic login if the Mac must record after a
#   reboot with nobody present.
# - The recorder exits with code 0 when it halts (disk nearly full, bad filters or
#   settings, a changed file layout, or another copy running), and launchd does not
#   restart it then. The watchdog reports it. A crash (exit code 1) is restarted
#   after at least 30 seconds.
# - Stop any copy you started by hand before installing.
set -eu

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
RECORDER_LABEL="edu.cornell.dsai.gdelt-recorder"
WATCHDOG_LABEL="edu.cornell.dsai.gdelt-watchdog"
AGENT_DIR="$HOME/Library/LaunchAgents"
DOMAIN="gui/$(id -u)"
LOG_DIR="$ROOT/data/logs"
JULIA="$(command -v julia || true)"

fail() {
  echo "Error: $*" >&2
  exit 1
}

# The job files are plain text, so a few characters in the path would break them.
case "$ROOT$JULIA" in
  *"<"*|*">"*|*"&"*) fail "The folder path contains one of < > & which this script cannot handle." ;;
esac

render_recorder() {
  cat <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key>
  <string>$RECORDER_LABEL</string>
  <key>ProgramArguments</key>
  <array>
    <string>/usr/bin/caffeinate</string>
    <string>-i</string>
    <string>${JULIA:-julia}</string>
    <string>--project=$ROOT</string>
    <string>$ROOT/bin/run.jl</string>
  </array>
  <key>WorkingDirectory</key>
  <string>$ROOT</string>
  <key>RunAtLoad</key>
  <true/>
  <key>KeepAlive</key>
  <dict>
    <key>SuccessfulExit</key>
    <false/>
  </dict>
  <key>ThrottleInterval</key>
  <integer>30</integer>
  <key>StandardOutPath</key>
  <string>$LOG_DIR/recorder.out.log</string>
  <key>StandardErrorPath</key>
  <string>$LOG_DIR/recorder.err.log</string>
</dict>
</plist>
PLIST
}

render_watchdog() {
  cat <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key>
  <string>$WATCHDOG_LABEL</string>
  <key>ProgramArguments</key>
  <array>
    <string>${JULIA:-julia}</string>
    <string>--project=$ROOT</string>
    <string>$ROOT/bin/watchdog.jl</string>
  </array>
  <key>WorkingDirectory</key>
  <string>$ROOT</string>
  <key>EnvironmentVariables</key>
  <dict>
    <key>NOTIFY</key>
    <string>1</string>
  </dict>
  <key>StartInterval</key>
  <integer>600</integer>
  <key>StandardOutPath</key>
  <string>$LOG_DIR/watchdog.log</string>
  <key>StandardErrorPath</key>
  <string>$LOG_DIR/watchdog.log</string>
</dict>
</plist>
PLIST
}

install_jobs() {
  [ "$(uname)" = "Darwin" ] || fail "This script is for macOS."
  [ -n "$JULIA" ] || fail "Julia was not found on the PATH. Install it first, then open a new terminal."
  mkdir -p "$AGENT_DIR" "$LOG_DIR"
  render_recorder > "$AGENT_DIR/$RECORDER_LABEL.plist"
  render_watchdog > "$AGENT_DIR/$WATCHDOG_LABEL.plist"
  plutil -lint "$AGENT_DIR/$RECORDER_LABEL.plist" "$AGENT_DIR/$WATCHDOG_LABEL.plist"
  launchctl bootout "$DOMAIN/$RECORDER_LABEL" 2>/dev/null || true
  launchctl bootout "$DOMAIN/$WATCHDOG_LABEL" 2>/dev/null || true
  sleep 2
  launchctl bootstrap "$DOMAIN" "$AGENT_DIR/$RECORDER_LABEL.plist"
  launchctl bootstrap "$DOMAIN" "$AGENT_DIR/$WATCHDOG_LABEL.plist"
  echo "Installed. The recorder is starting now."
  echo "Logs are in $LOG_DIR"
  echo "Check on it with:  bash bin/launchd.sh status"
}

show_status() {
  for label in "$RECORDER_LABEL" "$WATCHDOG_LABEL"; do
    echo "== $label"
    launchctl print "$DOMAIN/$label" 2>/dev/null | grep -E "^[[:space:]]*(state|pid|runs|last exit code) =" \
      || echo "not loaded"
  done
  echo
  if [ -n "$JULIA" ]; then
    "$JULIA" --project="$ROOT" "$ROOT/bin/watchdog.jl" || true
  fi
}

uninstall_jobs() {
  launchctl bootout "$DOMAIN/$RECORDER_LABEL" 2>/dev/null || true
  launchctl bootout "$DOMAIN/$WATCHDOG_LABEL" 2>/dev/null || true
  rm -f "${AGENT_DIR:?}/${RECORDER_LABEL:?}.plist" "${AGENT_DIR:?}/${WATCHDOG_LABEL:?}.plist"
  echo "Removed both jobs. Saved data and logs were not touched."
}

case "${1:-}" in
  install) install_jobs ;;
  status) show_status ;;
  show) render_recorder; echo; render_watchdog ;;
  uninstall) uninstall_jobs ;;
  *) echo "Usage: bash bin/launchd.sh install | status | show | uninstall"; exit 2 ;;
esac
