#!/usr/bin/env bash
# ============================================================================
#  DroidScope v1.0 (Termux) — Android Logical Acquisition Toolkit
#  EDUCATIONAL USE ONLY — AUTHORIZED DEVICES ONLY
#  Unauthorized access is illegal. Proceed responsibly.
#
#  Phone-side variant: runs INSIDE Termux on the phone itself.
#  Same acquisition as the PC version, but the phone talks to its
#  own adbd over its own 5555 listener (the one kept on for Shizuku
#  and Panda Mouse) — no computer needed.
#
#  Requires (in Termux): pkg install android-tools
#  First run: adb connect 127.0.0.1:5555, then accept the RSA prompt
#  on the phone screen (it is your own phone authorizing Termux's key).
#  Case folders land in ~/storage/downloads/DroidScope when Termux
#  storage is set up (termux-setup-storage), else ~/droidscope-cases.
# ============================================================================
set -u

ADB_BIN="${ADB:-adb}"
SERIAL=""
CASE_DIR=""

say()  { printf '%s\n' "$*"; }
info() { printf '[INFO] %s\n' "$*"; }
ok()   { printf '[ ✓ ] %s\n' "$*"; }
warn() { printf '[ ! ] %s\n' "$*"; }
die()  { printf '[ X ] %s\n' "$*" >&2; exit 1; }

banner() {
cat <<'EOF'

  ____            _     _ ____
 |  _ \ _ __ ___ (_) __| / ___|  ___ ___  _ __   ___
 | | | | '__/ _ \| |/ _` \___ \ / __/ _ \| '_ \ / _ \
 | |_| | | | (_) | | (_| |___) | (_| (_) | |_) |  __/
 |____/|_|  \___/|_|\__,_|____/ \___\___/| .__/ \___|
                                         |_|
        Android Logical Acquisition Toolkit  v1.0 (Termux)
        EDUCATIONAL USE ONLY — AUTHORIZED DEVICES ONLY

EOF
}

A() { "$ADB_BIN" -s "$SERIAL" "$@"; }

check_device() {
  command -v "$ADB_BIN" >/dev/null 2>&1 \
    || die "adb not found. Install platform-tools / android-tools first."
  "$ADB_BIN" start-server >/dev/null 2>&1
  info "adb found: $("$ADB_BIN" version | head -n1)"
  info "Scanning for devices..."
  SERIAL="$("$ADB_BIN" devices | awk '$2=="device"{print $1; exit}')"
  if [ -z "$SERIAL" ]; then
    info "No device yet — connecting to this phone's own adbd (127.0.0.1:5555)..."
    "$ADB_BIN" connect 127.0.0.1:5555 >/dev/null 2>&1
    sleep 2
    SERIAL="$("$ADB_BIN" devices | awk '$2=="device"{print $1; exit}')"
  fi
  [ -n "$SERIAL" ] || die "No authorized device. Run: adb connect 127.0.0.1:5555, then accept the RSA prompt on the phone screen."
  ok "Device: $SERIAL"
}

new_case() {
  local model ts base
  model="$(A shell getprop ro.product.model | tr -d '\r' | tr ' /' '__')"
  ts="$(date +%Y%m%d-%H%M%S)"
  if [ -d "$HOME/storage/downloads" ]; then
    base="$HOME/storage/downloads/DroidScope"
  else
    base="$HOME/droidscope-cases"
  fi
  CASE_DIR="$base/droidscope-${model:-device}-${ts}"
  mkdir -p "$CASE_DIR"
  info "Case folder: $CASE_DIR"
}

save_query() {
  # save_query <outfile> <content-uri> [projection]
  local out="$1" uri="$2" proj="${3:-}"
  if [ -n "$proj" ]; then
    A shell content query --uri "$uri" --projection "$proj" 2>&1 | tr -d '\r' > "$CASE_DIR/$out"
  else
    A shell content query --uri "$uri" 2>&1 | tr -d '\r' > "$CASE_DIR/$out"
  fi
  if grep -q '^Row:' "$CASE_DIR/$out"; then
    ok "$out — $(grep -c '^Row:' "$CASE_DIR/$out") rows"
  else
    warn "$out — no rows returned (provider may be restricted on this device)"
  fi
}

acq_info() {
  local gp; gp() { A shell getprop "$1" | tr -d '\r'; }
  {
    echo "Brand        : $(gp ro.product.brand)"
    echo "Manufacturer : $(gp ro.product.manufacturer)"
    echo "Model        : $(gp ro.product.model)"
    echo "Device       : $(gp ro.product.device)"
    echo "Android      : $(gp ro.build.version.release) (SDK $(gp ro.build.version.sdk))"
    echo "Build        : $(gp ro.build.display.id)"
    echo "Patch level  : $(gp ro.build.version.security_patch)"
    echo "Serial       : $(gp ro.serialno)"
    echo "Carrier      : $(gp gsm.operator.alpha)"
    echo "Battery      : $(A shell dumpsys battery | grep -E 'level:' | head -1)"
    echo "Uptime       : $(A shell uptime)"
    echo "Storage      :"; A shell df -h /data | tail -2
  } 2>&1 | tr -d '\r' > "$CASE_DIR/device-info.txt"
  ok "device-info.txt"
}

acq_screenshot() {
  if A exec-out screencap -p > "$CASE_DIR/screenshot.png" 2>/dev/null \
     && [ -s "$CASE_DIR/screenshot.png" ]; then
    ok "screenshot.png"
  else
    rm -f "$CASE_DIR/screenshot.png"
    warn "screenshot failed (screen locked?)"
  fi
}

acq_sms()      { save_query sms.txt      content://sms                       address:body:date:type; }
acq_contacts() { save_query contacts.txt content://com.android.contacts/data/phones; }
acq_calls()    { save_query call-log.txt content://call_log/calls           number:date:duration:type; }

acq_apps() {
  {
    echo "=== third-party apps ==="; A shell pm list packages -3
    echo; echo "=== all packages with paths ==="; A shell pm list packages -f
  } 2>&1 | tr -d '\r' > "$CASE_DIR/apps.txt"
  ok "apps.txt — $(grep -c '^package:' "$CASE_DIR/apps.txt") entries"
}

acq_apks() {
  local dir="$CASE_DIR/apks" pkg path n=0 fail=0 list
  mkdir -p "$dir"
  info "Extracting APKs (base APK of each third-party app)..."
  list="$(A shell pm list packages -3 | sed 's/^package://' | tr -d '\r')"
  for pkg in $list; do
    path="$(A shell pm path "$pkg" 2>/dev/null | grep '^package:' | head -1 | cut -d: -f2- | tr -d '\r')"
    if [ -n "$path" ] && A pull "$path" "$dir/$pkg.apk" >/dev/null 2>&1; then
      n=$((n+1))
    else
      fail=$((fail+1))
    fi
  done
  ok "apks/ — $n APKs extracted, $fail failed"
}

acq_secret_codes() {
  local out="$CASE_DIR/secret-codes.txt" pkg list n=0
  info "Enumerating secret codes from system packages (this is slow)..."
  list="$(A shell pm list packages -s | sed 's/^package://' | tr -d '\r')"
  : > "$out"
  for pkg in $list; do
    {
      echo "Package: $pkg"
      A shell pm dump "$pkg" 2>/dev/null | grep -E 'Scheme: "android_secret_code"|Authority: "[0-9A-Z].*"' | tr -d '\r'
      echo
    } >> "$out"
    n=$((n+1))
  done
  ok "secret-codes.txt — $n system packages scanned, $(grep -c 'android_secret_code' "$out") code entries"
}

acq_media() {
  local dir="$CASE_DIR/media" d
  mkdir -p "$dir"
  info "Pulling media folders (this can take a while)..."
  for d in DCIM Pictures Documents Movies Download; do
    if A shell test -d "/sdcard/$d" 2>/dev/null; then
      if A pull "/sdcard/$d" "$dir/$d" >/dev/null 2>&1; then
        ok "media/$d"
      else
        warn "media/$d — pull failed"
      fi
    fi
  done
}

restore_apks() {
  local dir apks apk n=0 fail=0 base newest
  printf '  Path to apks folder (empty = newest case): '
  read -r dir
  if [ -z "$dir" ]; then
    if [ -d "$HOME/storage/downloads/DroidScope" ]; then
      base="$HOME/storage/downloads/DroidScope"
    else
      base="."
    fi
    newest="$(ls -dt "$base"/droidscope-*/ 2>/dev/null | head -1)"
    dir="${newest}apks"
  fi
  [ -d "$dir" ] || { warn "Folder not found: $dir"; return; }
  apks="$(ls "$dir"/*.apk 2>/dev/null)"
  [ -n "$apks" ] || { warn "No APKs found in $dir"; return; }
  info "Installing APKs from: $dir"
  info "Pausing adb-install verification during install (restored right after)..."
  A shell settings put global verifier_verify_adb_installs 0 >/dev/null 2>&1
  for apk in $apks; do
    if A install -r -g "$apk" >/dev/null 2>&1; then
      n=$((n+1))
    else
      fail=$((fail+1))
    fi
  done
  A shell settings put global verifier_verify_adb_installs 1 >/dev/null 2>&1
  ok "Installed $n APKs, $fail failed (split-APK apps can fail — they need all their parts)"
}

finish_case() {
  ( cd "$CASE_DIR" && find . -type f ! -name SHA256SUMS.txt -exec sha256sum {} + > SHA256SUMS.txt )
  {
    echo "DroidScope acquisition summary"
    echo "Device : $SERIAL"
    echo "Date   : $(date '+%Y-%m-%d %H:%M:%S %Z')"
    echo "Files  :"
    ls -1 "$CASE_DIR"
  } > "$CASE_DIR/summary.txt"
  ok "Case complete: $CASE_DIR (hashes in SHA256SUMS.txt)"
}

run_all() {
  acq_info; acq_screenshot; acq_sms; acq_contacts; acq_calls; acq_apps; acq_apks
  finish_case
}

menu() {
  while true; do
    cat <<'EOF'

  [1] Device info        [6] Installed apps
  [2] Screenshot         [7] Extract APKs
  [3] SMS                [8] Media pull
  [4] Contacts           [9] Full acquisition
  [5] Call log           [10] Secret codes
                         [11] Install APKs
                         [0] Exit
EOF
    printf '  Choose: '
    read -r choice
    case "$choice" in
      1) acq_info ;;
      2) acq_screenshot ;;
      3) acq_sms ;;
      4) acq_contacts ;;
      5) acq_calls ;;
      6) acq_apps ;;
      7) acq_apks ;;
      8) acq_media ;;
      9) run_all; return ;;
      10) acq_secret_codes ;;
      11) restore_apks ;;
      0) return ;;
      *) warn "Unknown choice" ;;
    esac
  done
}

main() {
  banner
  check_device
  new_case
  if [ "${1:-}" = "--all" ]; then
    run_all
  else
    menu
  fi
}

main "$@"
