#!/bin/bash
# =============================================================================
# GdeltSDK | the recorder as two macOS background jobs
# =============================================================================
# Sets up, or removes, two background jobs of macOS for the GDELT recorder:
#
#   recorder   starts scripts/record.jl when this user logs in, starts it again
#              after a crash, and keeps the Mac awake while the recorder runs
#   watchdog   runs scripts/watchdog.jl every 10 minutes, and raises a macOS
#              notification when the recorder needs attention
#
# Run from any folder. With "bash", the file needs no permission change:
#
#   bash scripts/launchd.sh install     write both jobs and start them
#   bash scripts/launchd.sh status      show both jobs, then run the watchdog once
#   bash scripts/launchd.sh show        print both job files, and install nothing
#   bash scripts/launchd.sh uninstall   stop both jobs and remove them
#
# The status command exits with the exit code of the watchdog: 0 for a healthy
# recorder, 1 otherwise. A data folder named after "status" is checked in place
# of the data folder of config/settings.toml.
#
# Notes:
# - The two jobs belong to this user ("LaunchAgents"). They start when this
#   user logs in, not when the Mac is switched on. Turn on automatic login if
#   the Mac has to record after a restart with nobody present.
# - The recorder exits with code 0 when it halts on a problem that a person has
#   to fix: a disk that is nearly full, settings or filters that cannot be
#   used, or a changed format of the GKG file. launchd does not start the
#   recorder again then, and the watchdog reports the halt. After a crash, exit
#   code 1, launchd starts the recorder again after at least 30 seconds.
# - The recorder exits with code 75 when another recorder holds the data
#   folder, e.g. a recorder that you started by hand. launchd then starts the
#   recorder again every 30 seconds, until the other recorder has ended. Stop a
#   recorder that you started by hand before you install the jobs.
# - The recorder exits with code 0 when it is ended with kill, as a stopped
#   run, and launchd does not start the recorder again before the next login.
#   To start the recorder again, run: bash scripts/launchd.sh install
# - The JULIA environment variable names the julia program to use. Without it,
#   the script uses the julia on the PATH.
# =============================================================================
set -eu

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
RECORDER_LABEL="edu.cornell.dsai.gdelt-recorder"
WATCHDOG_LABEL="edu.cornell.dsai.gdelt-watchdog"
AGENT_DIR="$HOME/Library/LaunchAgents"
DOMAIN="gui/$(id -u)"
LOG_DIR="$ROOT/data/logs"
JULIA="${JULIA:-$(command -v julia || true)}"

# Print an error and stop.
fail() {
  echo "Error: $*" >&2
  exit 1
}

# A job file is XML, where & < > have a meaning. Print the text with these
# three characters written the way XML wants them, so that any path works.
xml_text() {
  printf '%s' "$1" | sed -e 's/&/\&amp;/g' -e 's/</\&lt;/g' -e 's/>/\&gt;/g'
}

X_ROOT="$(xml_text "$ROOT")"
X_LOG_DIR="$(xml_text "$LOG_DIR")"
X_JULIA="$(xml_text "${JULIA:-julia}")"

# Print the job file of the recorder.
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
    <string>$X_JULIA</string>
    <string>--project=$X_ROOT</string>
    <string>--startup-file=no</string>
    <string>$X_ROOT/scripts/record.jl</string>
  </array>
  <key>WorkingDirectory</key>
  <string>$X_ROOT</string>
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
  <string>$X_LOG_DIR/recorder.out.log</string>
  <key>StandardErrorPath</key>
  <string>$X_LOG_DIR/recorder.err.log</string>
</dict>
</plist>
PLIST
}

# Print the job file of the watchdog.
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
    <string>$X_JULIA</string>
    <string>--project=$X_ROOT</string>
    <string>--startup-file=no</string>
    <string>$X_ROOT/scripts/watchdog.jl</string>
  </array>
  <key>WorkingDirectory</key>
  <string>$X_ROOT</string>
  <key>EnvironmentVariables</key>
  <dict>
    <key>NOTIFY</key>
    <string>1</string>
  </dict>
  <key>StartInterval</key>
  <integer>600</integer>
  <key>StandardOutPath</key>
  <string>$X_LOG_DIR/watchdog.log</string>
  <key>StandardErrorPath</key>
  <string>$X_LOG_DIR/watchdog.log</string>
</dict>
</plist>
PLIST
}

# Whether launchd holds the job with the label $1.
is_loaded() {
  launchctl print "$DOMAIN/$1" >/dev/null 2>&1
}

# Stop the job with the label $1, and wait up to 30 seconds for launchd to let
# go of it. launchd kills a program that has not ended 20 seconds after the
# request to stop.
stop_job() {
  launchctl bootout "$DOMAIN/$1" 2>/dev/null || true
  local waited=0
  while [ "$waited" -lt 30 ]; do
    is_loaded "$1" || return 0
    sleep 1
    waited=$((waited + 1))
  done
  return 1
}

install_jobs() {
  [ "$(uname)" = "Darwin" ] || fail "This script is for macOS."
  [ -n "$JULIA" ] || fail "Julia was not found on the PATH. Install Julia, then open a new terminal."
  mkdir -p "$AGENT_DIR" "$LOG_DIR"

  # Write both job files to a temporary folder and check them there, so that
  # the installed job files change only when both new files are good.
  staging="$(mktemp -d)"
  render_recorder > "$staging/$RECORDER_LABEL.plist"
  render_watchdog > "$staging/$WATCHDOG_LABEL.plist"
  if ! plutil -lint "$staging/$RECORDER_LABEL.plist" "$staging/$WATCHDOG_LABEL.plist" >/dev/null; then
    rm -rf "$staging"
    fail "A job file is not well-formed. Nothing was installed."
  fi

  stop_job "$RECORDER_LABEL" || fail "launchd did not stop the job $RECORDER_LABEL. Nothing was installed."
  stop_job "$WATCHDOG_LABEL" || fail "launchd did not stop the job $WATCHDOG_LABEL. Nothing was installed."
  mv "$staging/$RECORDER_LABEL.plist" "$staging/$WATCHDOG_LABEL.plist" "$AGENT_DIR/"
  rmdir "$staging"

  # Start both jobs, or neither: a recorder without its watchdog fails without a message.
  launchctl bootstrap "$DOMAIN" "$AGENT_DIR/$RECORDER_LABEL.plist" \
    || fail "launchd did not start the job $RECORDER_LABEL."
  if ! launchctl bootstrap "$DOMAIN" "$AGENT_DIR/$WATCHDOG_LABEL.plist"; then
    stop_job "$RECORDER_LABEL" || true
    fail "launchd did not start the job $WATCHDOG_LABEL, so the job $RECORDER_LABEL was stopped again."
  fi

  echo "Installed. The recorder is starting now."
  echo "The output of both jobs is in $LOG_DIR"
  echo "Check the recorder with:  bash scripts/launchd.sh status"
}

# Show both jobs, then run the watchdog once, on the data folder $1 when given.
# The exit code of the watchdog is the exit code of this command.
show_status() {
  for label in "$RECORDER_LABEL" "$WATCHDOG_LABEL"; do
    echo "== $label"
    launchctl print "$DOMAIN/$label" 2>/dev/null | grep -E "^[[:space:]]*(state|pid|runs|last exit code) =" \
      || echo "not loaded"
  done
  echo
  [ -n "$JULIA" ] || fail "Julia was not found on the PATH, so the watchdog was not run."
  if [ -n "${1:-}" ]; then
    "$JULIA" --project="$ROOT" --startup-file=no "$ROOT/scripts/watchdog.jl" "$1"
  else
    "$JULIA" --project="$ROOT" --startup-file=no "$ROOT/scripts/watchdog.jl"
  fi
}

uninstall_jobs() {
  left=0
  for label in "$RECORDER_LABEL" "$WATCHDOG_LABEL"; do
    if ! stop_job "$label"; then
      echo "The job $label is still loaded." >&2
      left=1
    fi
  done
  [ "$left" = 0 ] || fail "launchd did not stop every job, so the job files were not removed. Run the uninstall command again."
  rm -f "${AGENT_DIR:?}/${RECORDER_LABEL:?}.plist" "${AGENT_DIR:?}/${WATCHDOG_LABEL:?}.plist"
  echo "Removed both jobs. The saved data and the logs were not touched."
}

case "${1:-}" in
  install) install_jobs ;;
  status) show_status "${2:-}" ;;
  show) render_recorder; echo; render_watchdog ;;
  uninstall) uninstall_jobs ;;
  *) echo "Usage: bash scripts/launchd.sh install | status [data folder] | show | uninstall"; exit 2 ;;
esac
