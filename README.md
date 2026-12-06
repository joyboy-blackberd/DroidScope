<div align="center">

# 🔭 DroidScope

**Android logical acquisition toolkit — pure Bash, over ADB.**
Every command is plain and readable. No closed binaries, no magic.

![Bash](https://img.shields.io/badge/Bash-4%2B-4EAA25?logo=gnubash&logoColor=white)
![ADB](https://img.shields.io/badge/ADB-platform--tools-3DDC84?logo=android&logoColor=white)
![Termux](https://img.shields.io/badge/Runs%20in-Termux-black)
![License](https://img.shields.io/badge/License-MIT-blue)
![Use](https://img.shields.io/badge/Use-Educational%20%2F%20Authorized%20devices%20only-red)

</div>

---

## Why DroidScope?

Most "one-click Android extraction" scripts floating around are **closed,
paid, and unreadable** — you run them blind on your own phone.
DroidScope is the opposite: a single readable Bash script you can audit
line by line, built for learning mobile forensics on **your own devices**.

It performs a **logical acquisition**: it asks Android, through ADB, for
the data the system is willing to give — messages, contacts, call logs,
media, app packages — and stores everything in a timestamped **case
folder** with SHA-256 hashes, like a real forensic tool.

## Screenshots (Termux variant)

![DroidScope menu in Termux](docs/images/termux-menu.svg)

![Full acquisition run](docs/images/termux-run.svg)

## Two variants

| Script | Runs on | Talks to |
|---|---|---|
| `droidscope.sh` | PC (Linux / WSL) | A phone over USB or Wi-Fi ADB |
| `droidscope-termux.sh` | **Inside Termux on the phone itself** | The phone's own adbd at `127.0.0.1:5555` — no computer needed |

## Menu reference

| # | Command | What it does | Output |
|---|---|---|---|
| 1 | Device info | Curated ~12 lines: model, Android + SDK, build, patch level, serial, carrier, battery, storage | `device-info.txt` |
| 2 | Screenshot | Captures the current screen | `screenshot.png` |
| 3 | SMS | All SMS messages via the content provider | `sms.txt` |
| 4 | Contacts | Phone contacts | `contacts.txt` |
| 5 | Call log | Full call history | `call-log.txt` |
| 6 | Installed apps | Third-party list + all packages with paths | `apps.txt` |
| 7 | **Extract APKs** | Pulls the **base APK of every third-party app** — ready to install on another phone | `apks/*.apk` |
| 8 | Media pull | Photos, videos and documents | `media/` |
| 9 | Full acquisition | Runs 1–7 in one go, then hashes everything | whole case |
| 10 | Secret codes | Enumerates hidden dialer codes (`*#*#…#*#*`) declared by system packages | `secret-codes.txt` |
| 11 | **Install APKs** | Restores a folder of extracted APKs onto a device — pauses ADB-install verification during the install and restores it right after | — |

Every case ends with `summary.txt` and `SHA256SUMS.txt` covering **all**
files, subfolders included.

## Installation

### PC variant

```bash
# install platform-tools (adb), connect the phone, then:
bash droidscope.sh
bash droidscope.sh --all     # full acquisition without the menu
```

### Termux variant (on the phone)

```bash
pkg install android-tools        # one-time, needs internet
termux-setup-storage             # one-time, accept the permission
adb connect 127.0.0.1:5555       # accept the RSA prompt on your own screen
bash droidscope-termux.sh
```

Case folders land in `~/storage/downloads/DroidScope` (visible from any
file manager) when Termux storage is set up, else `~/droidscope-cases`.

## Typical flow: moving your apps to a new phone

1. Old phone → run **9** (full acquisition) or just **7** (APKs only).
2. Copy the case folder anywhere: USB flash (OTG), cable, cloud.
3. New phone → connect it via ADB, run **11**, point it at the `apks/` folder.
4. Sign in again inside your apps — see the limits below.

## Case folder anatomy

```
droidscope-RMX3630-20261205-211447/
├── device-info.txt
├── screenshot.png
├── sms.txt  contacts.txt  call-log.txt  apps.txt
├── secret-codes.txt
├── apks/           ← installable base APKs
├── media/          ← DCIM, Pictures, Documents, Movies, Download
├── SHA256SUMS.txt
└── summary.txt
```

## Honest limits

- **No root, no miracles.** App-internal data and account sessions cannot
  be copied — Android's per-app sandbox forbids it. APKs move; logins
  don't. WhatsApp has its own in-app transfer.
- APK extraction takes the **base APK**; split-APK apps need all parts.
- Saved Wi-Fi **passwords** and the **IMEI** are unreachable without root
  on Android 10+.
- Option 10 is slow by nature — it inspects every system package.

## ⚠️ Case folders are personal data

A case folder contains your messages, contacts and photos.
The included `.gitignore` excludes `droidscope-*/` case folders —
**never commit or share them.**

## Legal

**EDUCATIONAL USE ONLY — AUTHORIZED DEVICES ONLY.**
Use DroidScope only on devices you own or are explicitly authorized to
examine. Unauthorized access is illegal in most jurisdictions.

## شرح بالعربية

DroidScope أداة استخراج منطقي لأندرويد مكتوبة بـ Bash فوق ADB: رسائل،
جهات اتصال، سجل مكالمات، وسائط، واستخراج التطبيقات كملفات APK جاهزة
للتثبيت على هاتف آخر — مع بصمات SHA-256 لكل ملف. تعمل من الكمبيوتر أو
من Termux داخل الهاتف نفسه. الكود مفتوح ومقروء بالكامل، ومجلدات القضايا
الناتجة بيانات شخصية لا تُرفع ولا تُشارك أبدًا.

## License

MIT — see [LICENSE](LICENSE).
