#!/usr/bin/env bash
# New PC Setup - password-protected menu installer for a new machine.
#
#   Windows (Git Bash) : curl -fsSL https://raw.githubusercontent.com/NazmulGit/New-PC-Setup/main/setup.sh  | bash
#   Linux              : curl -fsSL https://raw.githubusercontent.com/NazmulGit/New-PC-Setup/main/linux.sh  | bash
#   macOS              : curl -fsSL https://raw.githubusercontent.com/NazmulGit/New-PC-Setup/main/mac.sh    | bash
#   Docker container   : curl -fsSL https://raw.githubusercontent.com/NazmulGit/New-PC-Setup/main/docker.sh | bash -s -- --essentials --yes
#   flags              : ... | bash -s -- --apps --dry-run
#
# setup.sh auto-detects the platform (override: --target windows|linux|mac|docker or NEWPC_TARGET).
#   Windows -> runs setup.ps1 (winget engine).  Linux / macOS / Docker -> the bash engine below
#   (apt, dnf, pacman, zypper, apk / Homebrew). Written for bash 3.2, so the macOS system bash works.
#
# Flags: --all --apps --essentials --only a,b --dry-run --yes --list --set-password --target X --help
#        (the PowerShell spellings -All -Apps -Only -DryRun -Yes -List -SetPassword work too)
# Env:   NEWPC_SETUP_PASSWORD (non-interactive password), NEWPC_REF (git ref), NEWPC_BASE (base URL), NEWPC_TARGET
set -uo pipefail

NPS_VERSION="2.0.1"
REPO="NazmulGit/New-PC-Setup"

# ============================================================ bootstrap (piped from curl)
nps_dir=""
if [ -n "${BASH_SOURCE[0]:-}" ] && [ -f "${BASH_SOURCE[0]}" ]; then
  nps_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
fi

fetch() { # fetch URL OUTFILE
  if command -v curl >/dev/null 2>&1; then curl -fsSL "$1" -o "$2"
  elif command -v wget >/dev/null 2>&1; then wget -qO "$2" "$1"
  else echo "Need curl or wget." >&2; return 1; fi
}
fetch_stdout() {
  if command -v curl >/dev/null 2>&1; then curl -fsSL -H 'User-Agent: new-pc-setup' "$1"
  elif command -v wget >/dev/null 2>&1; then wget -qO- "$1"
  else return 1; fi
}

if [ -z "$nps_dir" ] || [ ! -f "$nps_dir/password.hash" ]; then
  ref="${NEWPC_REF:-}"
  if [ -z "$ref" ]; then
    ref="$(fetch_stdout "https://api.github.com/repos/$REPO/releases/latest" 2>/dev/null \
           | sed -n 's/.*"tag_name"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -n1)"
    ref="${ref:-main}"
  fi
  base="${NEWPC_BASE:-https://raw.githubusercontent.com/$REPO/$ref}"
  tmp="$(mktemp -d 2>/dev/null || echo "/tmp/new-pc-setup-$$")"; mkdir -p "$tmp"
  # Git Bash: curl/powershell are native Windows programs - hand them C:/... paths (works with MSYS_NO_PATHCONV=1 too)
  if command -v cygpath >/dev/null 2>&1; then tmp="$(cygpath -m "$tmp")"; fi
  echo "New PC Setup: fetching $ref ..."
  export NPS_TMP_RUN=1
  for f in setup.sh setup.ps1 password.hash; do
    fetch "$base/$f" "$tmp/$f" || { echo "Download failed: $base/$f" >&2; exit 1; }
  done
  if [ ! -t 0 ] && { : </dev/tty; } 2>/dev/null; then exec bash "$tmp/setup.sh" "$@" </dev/tty; fi
  exec bash "$tmp/setup.sh" "$@"
fi
# from here on we run from a file, with password.hash next to us
if [ ! -t 0 ] && { : </dev/tty; } 2>/dev/null; then exec </dev/tty; fi

# ============================================================ helpers
lower() { printf '%s' "$1" | tr '[:upper:]' '[:lower:]'; }
if [ -t 1 ]; then C_R=$'\033[31m'; C_G=$'\033[32m'; C_Y=$'\033[33m'; C_C=$'\033[36m'; C_D=$'\033[90m'; C_0=$'\033[0m'
else C_R=""; C_G=""; C_Y=""; C_C=""; C_D=""; C_0=""; fi
log_dir="${XDG_CACHE_HOME:-$HOME/.cache}/new-pc-setup"
mkdir -p "$log_dir" 2>/dev/null || log_dir="/tmp/new-pc-setup"; mkdir -p "$log_dir" 2>/dev/null
LOG="$log_dir/setup-$(date +%Y%m%d-%H%M%S).log"
say()  { printf '%s\n' "$*"; printf '%s  %s\n' "$(date +%H:%M:%S)" "$*" >>"$LOG" 2>/dev/null; }
sayc() { local c="$1"; shift; printf '%s%s%s\n' "$c" "$*" "$C_0"; printf '%s  %s\n' "$(date +%H:%M:%S)" "$*" >>"$LOG" 2>/dev/null; }
head1() { printf '\n%s%s%s\n  %s%s%s\n%s%s%s\n' "$C_C" "============================================================" "$C_0" "$C_C" "$1" "$C_0" "$C_C" "============================================================" "$C_0"; }
is_tty() { [ -t 0 ]; }
ask() { local a; read -r -p "$1" a || { printf '\n' >&2; say "Bye (end of input)."; exit 0; }; printf '%s' "$a"; }

# ============================================================ args
A_ALL=0; A_APPS=0; A_ESS=0; A_ONLY=""; A_DRY=0; A_YES=0; A_LIST=0; A_SETPW=0; A_TARGET="${NEWPC_TARGET:-}"
ORIG_ARGS=("$@")
while [ $# -gt 0 ]; do
  case "$(lower "$1")" in
    --all|-all) A_ALL=1 ;;
    --apps|-apps) A_APPS=1 ;;
    --essentials|-essentials) A_ESS=1 ;;
    --only|-only) shift; A_ONLY="${A_ONLY:+$A_ONLY,}${1:-}" ;;
    --only=*|-only=*) A_ONLY="${A_ONLY:+$A_ONLY,}${1#*=}" ;;
    --dry-run|-dryrun|--dryrun) A_DRY=1 ;;
    --yes|-yes|-y) A_YES=1 ;;
    --list|-list) A_LIST=1 ;;
    --set-password|-setpassword) A_SETPW=1 ;;
    --target|-target) shift; A_TARGET="${1:-}" ;;
    --target=*) A_TARGET="${1#*=}" ;;
    -h|--help|-help) sed -n '2,20p' "$nps_dir/setup.sh"; exit 0 ;;
    *) echo "Unknown option: $1 (see --help)" >&2; exit 2 ;;
  esac
  shift
done
A_TARGET="$(lower "$A_TARGET")"

# ============================================================ platform
in_container() {
  [ -f /.dockerenv ] || [ -f /run/.containerenv ] && return 0
  grep -qE 'docker|containerd|kubepods|libpod|lxc' /proc/1/cgroup 2>/dev/null && return 0
  return 1
}
if [ -z "$A_TARGET" ] || [ "$A_TARGET" = auto ]; then
  case "$(uname -s)" in
    MINGW*|MSYS*|CYGWIN*) A_TARGET=windows ;;
    Darwin) A_TARGET=mac ;;
    Linux) if in_container; then A_TARGET=docker; else A_TARGET=linux; fi ;;
    *) echo "Unsupported OS: $(uname -s)" >&2; exit 1 ;;
  esac
fi
case "$A_TARGET" in windows|linux|mac|docker) ;; *) echo "Unknown --target: $A_TARGET (windows|linux|mac|docker)" >&2; exit 2 ;; esac

# ============================================================ Windows -> setup.ps1
if [ "$A_TARGET" = windows ]; then
  command -v powershell.exe >/dev/null 2>&1 || { echo "powershell.exe not found: run this on Windows." >&2; exit 1; }
  ps1="$nps_dir/setup.ps1"
  [ -f "$ps1" ] || { echo "setup.ps1 missing next to setup.sh" >&2; exit 1; }
  if command -v cygpath >/dev/null 2>&1; then ps1="$(cygpath -w "$ps1")"; elif command -v wslpath >/dev/null 2>&1; then ps1="$(wslpath -w "$ps1")"; fi
  wargs=()
  set -- "${ORIG_ARGS[@]+"${ORIG_ARGS[@]}"}"
  while [ $# -gt 0 ]; do
    case "$(lower "$1")" in
      --all|-all) wargs+=(-All) ;; --apps|-apps) wargs+=(-Apps) ;; --essentials|-essentials) wargs+=(-Essentials) ;;
      --only|-only) shift; wargs+=(-Only "${1:-}") ;; --only=*|-only=*) wargs+=(-Only "${1#*=}") ;;
      --dry-run|-dryrun|--dryrun) wargs+=(-DryRun) ;; --yes|-yes|-y) wargs+=(-Yes) ;; --list|-list) wargs+=(-List) ;;
      --set-password|-setpassword) wargs+=(-SetPassword) ;;
      --target|-target) shift ;; --target=*) ;;
      *) wargs+=("$1") ;;
    esac
    shift
  done
  cmd=(powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$ps1" "${wargs[@]+"${wargs[@]}"}")
  # A plain Git Bash (mintty) window has no real console, so Read-Host needs winpty there.
  if [ -z "${WT_SESSION:-}" ] && [ "${TERM_PROGRAM:-}" != vscode ] && is_tty && command -v winpty >/dev/null 2>&1; then cmd=(winpty "${cmd[@]}"); fi
  exec "${cmd[@]}"
fi

# ============================================================ catalog (Linux / macOS / Docker)
# key | group | name | scope | linux method | mac method | check (binaries, or app:X.app) | url | note when not available
# scope: cli = also inside Docker, host = real machine only, gui = desktop app (real machine only)
# methods: pkg:<pkgs> or pkg:apt=..;dnf=..;pacman=..;zypper=..;apk=..   sh:<url> (curl|sh)   bash:<url> (curl|bash)
#          npm:<pkg>   brew:<formulae>   cask:<casks>   fn:<function>   -  (not available)
CATALOG='
gdrive|Apps|Google Drive|gui|-|cask:google-drive|-|https://www.google.com/drive/download/|Linux: no official client (use rclone or drive.google.com)
claude|Apps|Claude Desktop|gui|-|cask:claude|-|https://claude.ai/download|Linux: no desktop app (use claude.ai)
claudecode|Apps|Claude Code (CLI)|cli|bash:https://claude.ai/install.sh|cask:claude-code|claude|https://docs.claude.com/en/docs/claude-code/setup|
codex|Apps|OpenAI Codex (CLI)|cli|npm:@openai/codex|cask:codex|codex|https://github.com/openai/codex|
chatgpt|Apps|ChatGPT Desktop|gui|-|cask:chatgpt|-|https://openai.com/chatgpt/desktop/|Linux: no desktop app (use chatgpt.com)
clipfox|Apps|ClipFox (clipboard + shots)|gui|-|fn:clipfox_mac|app:ClipFox.app|https://github.com/NazmulGit/ClipFox/releases/latest|Linux: no build yet (use copyq + flameshot)
copyq|Apps|CopyQ (clipboard history)|gui|pkg:copyq|-|copyq|https://hluk.github.io/CopyQ/|macOS: use ClipFox
flameshot|Apps|Flameshot (screenshots)|gui|pkg:flameshot|-|flameshot|https://flameshot.org/|macOS: use ClipFox
tailscale|Apps|Tailscale|host|sh:https://tailscale.com/install.sh|cask:tailscale-app|tailscale|https://tailscale.com/download|
rdm|Apps|Remote Desktop Manager|gui|-|cask:remote-desktop-manager|-|https://devolutions.net/remote-desktop-manager/home/download/|Linux: get the .deb/.rpm from the download page
brave|Apps|Brave Browser|gui|sh:https://dl.brave.com/install.sh|cask:brave-browser|brave-browser brave|https://brave.com/download/|
chrome|Apps|Google Chrome|gui|fn:chrome_linux|cask:google-chrome|google-chrome google-chrome-stable|https://www.google.com/chrome/|
git|Essentials|Git|cli|pkg:git|brew:git|git|https://git-scm.com/downloads|
gh|Essentials|GitHub CLI|cli|pkg:apt=gh;dnf=gh;pacman=github-cli;zypper=gh;apk=github-cli|brew:gh|gh|https://cli.github.com/|
node|Essentials|Node.js + npm|cli|fn:node_linux|brew:node|node|https://nodejs.org/en/download|
python|Essentials|Python 3 + pip|cli|pkg:apt=python3 python3-pip python3-venv;dnf=python3 python3-pip;pacman=python python-pip;zypper=python3 python3-pip;apk=python3 py3-pip|brew:python@3.13|python3|https://www.python.org/downloads/|
uv|Essentials|uv (Python manager)|cli|sh:https://astral.sh/uv/install.sh|brew:uv|uv|https://docs.astral.sh/uv/|
bun|Essentials|Bun|cli|bash:https://bun.sh/install|brew:bun|bun|https://bun.sh/|
build|Essentials|Build tools (gcc, make)|cli|pkg:apt=build-essential;dnf=gcc gcc-c++ make;pacman=base-devel;zypper=gcc gcc-c++ make;apk=build-base|fn:xcode_clt|make|https://developer.apple.com/xcode/resources/|
curl|Essentials|curl + wget|cli|pkg:curl wget|brew:wget|wget|https://curl.se/|
unzip|Essentials|zip + unzip|cli|pkg:zip unzip|-|unzip|https://infozip.sourceforge.net/|macOS: built in
jq|Essentials|jq|cli|pkg:jq|brew:jq|jq|https://jqlang.org/download/|
ripgrep|Essentials|ripgrep (rg)|cli|pkg:ripgrep|brew:ripgrep|rg|https://github.com/BurntSushi/ripgrep|
7zip|Essentials|7-Zip|cli|pkg:apt=p7zip-full;dnf=p7zip p7zip-plugins;pacman=p7zip;zypper=p7zip;apk=7zip|brew:sevenzip|7z 7zz|https://www.7-zip.org/|
tmux|Essentials|htop + tmux|cli|pkg:htop tmux|brew:htop tmux|tmux|https://github.com/tmux/tmux|
vscode|Essentials|VS Code|gui|fn:vscode_linux|cask:visual-studio-code|code|https://code.visualstudio.com/download|
docker|Essentials|Docker|host|fn:docker_linux|cask:docker-desktop|docker|https://docs.docker.com/get-docker/|
'
K=(); G=(); N=(); S=(); LM=(); MM=(); CK=(); U=(); T=()
while IFS='|' read -r k g n s l m c u t; do
  [ -z "$k" ] && continue
  K+=("$k"); G+=("$g"); N+=("$n"); S+=("$s"); LM+=("$l"); MM+=("$m"); CK+=("$c"); U+=("$u"); T+=("$t")
done <<EOF
$CATALOG
EOF
COUNT=${#K[@]}

CONTAINER=0; [ "$A_TARGET" = docker ] && CONTAINER=1
PLAT=linux; [ "$A_TARGET" = mac ] && PLAT=mac
method_of() { if [ "$PLAT" = mac ]; then printf '%s' "${MM[$1]}"; else printf '%s' "${LM[$1]}"; fi; }
# why an item is not available here ("" = available)
unavail_reason() {
  local i=$1 m; m="$(method_of "$i")"
  if [ "$m" = "-" ]; then
    if [ -n "${T[$i]}" ]; then printf '%s' "${T[$i]}"; else printf 'not available on %s' "$PLAT"; fi; return
  fi
  if [ "$CONTAINER" = 1 ] && [ "${S[$i]}" != cli ]; then printf 'not in containers (needs a real machine)'; return; fi
  if [ "$PLAT" = linux ]; then
    case "$m" in pkg:*=*) pkg_for "${m#pkg:}" >/dev/null || { printf 'no package for %s' "${PM:-this distro}"; return; } ;; esac
  fi
  printf ''
}

# ============================================================ package managers / sudo
PM=""
if [ "$PLAT" = linux ]; then
  for p in apt-get dnf yum pacman zypper apk; do command -v "$p" >/dev/null 2>&1 && { PM="$p"; break; }; done
  case "$PM" in apt-get) PM=apt ;; yum) PM=dnf ;; esac
fi
SUDO=""
if [ "$(id -u)" != 0 ]; then
  if command -v sudo >/dev/null 2>&1; then SUDO="sudo"; else SUDO="__nosudo__"; fi
fi
need_root() { [ "$SUDO" = "__nosudo__" ] && { echo "needs root: run as root or install sudo" >>"$LOG"; return 1; }; return 0; }
asroot() { need_root || return 1; if [ -n "$SUDO" ]; then sudo "$@"; else "$@"; fi; }

pkg_for() { # resolve "apt=a b;dnf=c" or "a b" to the package list for $PM
  local spec="$1" part
  case "$spec" in
    *=*) local IFS=';'
         for part in $spec; do case "$part" in "$PM="*) printf '%s' "${part#*=}"; return 0 ;; esac; done
         return 1 ;;
    *) printf '%s' "$spec" ;;
  esac
}
APT_UPDATED=0; PAC_SYNCED=0
pm_install() { # pm_install pkg...
  need_root || return 1
  case "$PM" in
    apt) if [ "$APT_UPDATED" = 0 ]; then asroot env DEBIAN_FRONTEND=noninteractive apt-get update -y </dev/null >>"$LOG" 2>&1 || return 1; APT_UPDATED=1; fi
         asroot env DEBIAN_FRONTEND=noninteractive apt-get install -y "$@" </dev/null >>"$LOG" 2>&1 ;;
    dnf) asroot dnf install -y "$@" </dev/null >>"$LOG" 2>&1 ;;
    pacman) if [ "$PAC_SYNCED" = 0 ]; then asroot pacman -Syu --needed --noconfirm "$@" </dev/null >>"$LOG" 2>&1 || return 1; PAC_SYNCED=1
            else asroot pacman -S --needed --noconfirm "$@" </dev/null >>"$LOG" 2>&1; fi ;;
    zypper) asroot zypper --non-interactive install "$@" </dev/null >>"$LOG" 2>&1 ;;
    apk) asroot apk add --no-cache "$@" </dev/null >>"$LOG" 2>&1 ;;
    *) echo "no supported package manager" >>"$LOG"; return 1 ;;
  esac
}
pm_has() { # is a distro package installed?
  case "$PM" in
    apt) dpkg -s "$1" >/dev/null 2>&1 ;; dnf|zypper) rpm -q "$1" >/dev/null 2>&1 ;;
    pacman) pacman -Q "$1" >/dev/null 2>&1 ;; apk) apk info -e "$1" >/dev/null 2>&1 ;; *) return 1 ;;
  esac
}
export PATH="$HOME/.local/bin:$HOME/.bun/bin:$HOME/.cargo/bin:$PATH"
[ -x /opt/homebrew/bin/brew ] && eval "$(/opt/homebrew/bin/brew shellenv)"
[ -x /usr/local/bin/brew ] && [ "$PLAT" = mac ] && eval "$(/usr/local/bin/brew shellenv)"
[ -x /home/linuxbrew/.linuxbrew/bin/brew ] && [ "$PLAT" = mac ] && eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"

ensure_brew() {
  command -v brew >/dev/null 2>&1 && return 0
  say "  Homebrew not found - installing it (asks for your Mac password)..."
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)" || return 1
  local b; for b in /opt/homebrew/bin/brew /usr/local/bin/brew; do
    if [ -x "$b" ]; then
      eval "$("$b" shellenv)"
      grep -qs "brew shellenv" "$HOME/.zprofile" || printf '\neval "$(%s shellenv)"\n' "$b" >>"$HOME/.zprofile"
      return 0
    fi
  done
  return 1
}
ensure_curl() {
  command -v curl >/dev/null 2>&1 && return 0
  [ "$PLAT" = linux ] && pm_install curl ca-certificates
}

# ============================================================ password (PBKDF2-SHA256, same file as setup.ps1)
HASHFILE="$nps_dir/password.hash"
ITER=200000
pbkdf2_b64() { # env NP_PW NP_SALT(b64) NP_IT -> base64 key on stdout
  if perl -MDigest::SHA -MMIME::Base64 -e1 >/dev/null 2>&1; then
    perl -MDigest::SHA=hmac_sha256 -MMIME::Base64 -e '
      my $pw=$ENV{NP_PW}; my $s=decode_base64($ENV{NP_SALT}); my $it=$ENV{NP_IT};
      my $u=hmac_sha256($s.pack("N",1),$pw); my $t=$u;
      for (2..$it) { $u=hmac_sha256($u,$pw); $t^=$u }
      print encode_base64($t,"")'
    return
  fi
  if command -v python3 >/dev/null 2>&1 && { [ "$(uname -s)" != Darwin ] || xcode-select -p >/dev/null 2>&1; }; then
    python3 -c 'import hashlib,base64,os;print(base64.b64encode(hashlib.pbkdf2_hmac("sha256",os.environ["NP_PW"].encode(),base64.b64decode(os.environ["NP_SALT"]),int(os.environ["NP_IT"]),32)).decode())'
    return
  fi
  if command -v openssl >/dev/null 2>&1 && openssl kdf -help >/dev/null 2>&1; then
    local hex; hex="$(printf '%s' "$NP_SALT" | openssl base64 -d -A | od -An -tx1 | tr -d ' \n')"
    local k; k="$(openssl kdf -keylen 32 -kdfopt digest:SHA256 -kdfopt "pass:$NP_PW" -kdfopt "hexsalt:$hex" -kdfopt "iter:$NP_IT" -binary PBKDF2 | openssl base64 -A)" || return 1
    [ -n "$k" ] || return 1; printf '%s\n' "$k"; return 0
  fi
  return 9
}
ensure_hasher() {
  NP_PW=x NP_SALT=AAAAAAAAAAAAAAAAAAAAAA== NP_IT=1 pbkdf2_b64 >/dev/null 2>&1 && return 0
  say "  No password checker found (perl / python3 / openssl 3): installing openssl..."
  [ "$PLAT" = linux ] && pm_install openssl >/dev/null 2>&1
  NP_PW=x NP_SALT=AAAAAAAAAAAAAAAAAAAAAA== NP_IT=1 pbkdf2_b64 >/dev/null 2>&1
}
check_password() {
  local line algo it salt want got
  line="$(tr -d '\r\n' <"$HASHFILE")"
  IFS='$' read -r algo it salt want <<EOF
$line
EOF
  [ "$algo" = pbkdf2-sha256 ] || { sayc "$C_R" "password.hash is damaged. Run: setup.sh --set-password"; exit 1; }
  got="$(NP_PW="$1" NP_SALT="$salt" NP_IT="$it" pbkdf2_b64 2>/dev/null | tr -d '\r\n')"
  [ -n "$got" ] && [ "$got" = "$want" ]
}
read_secret() { local p; read -r -s -p "$1" p || p=""; printf '\n' >&2; printf '%s' "$p"; }
set_password() {
  head1 "Set password"
  if [ -n "${NPS_TMP_RUN:-}" ]; then
    sayc "$C_Y" "This copy was downloaded to a temp folder. Change the password in a clone of the repo:"
    say "  git clone https://github.com/$REPO && cd New-PC-Setup && bash setup.sh --set-password"; return 1
  fi
  ensure_hasher || { sayc "$C_R" "Cannot hash passwords here (need perl, python3 or openssl 3)."; return 1; }
  if [ -f "$HASHFILE" ]; then
    local old; old="$(read_secret 'Current password: ')"
    check_password "$old" || { sayc "$C_R" "Wrong current password. Nothing changed."; return 1; }
  fi
  local p1 p2 salt key
  p1="$(read_secret 'New password (min 6 chars): ')"; p2="$(read_secret 'Repeat new password: ')"
  [ "$p1" = "$p2" ] || { sayc "$C_R" "Passwords do not match. Nothing changed."; return 1; }
  [ ${#p1} -ge 6 ] || { sayc "$C_R" "Too short. Nothing changed."; return 1; }
  salt="$(head -c 16 /dev/urandom | base64 | tr -d '\n')"
  key="$(NP_PW="$p1" NP_SALT="$salt" NP_IT="$ITER" pbkdf2_b64 | tr -d '\r\n')"
  [ -n "$key" ] && [ -n "$salt" ] || { sayc "$C_R" "Hashing failed. Nothing changed."; return 1; }
  printf 'pbkdf2-sha256$%s$%s$%s\n' "$ITER" "$salt" "$key" >"$HASHFILE"
  sayc "$C_G" "Password saved to $HASHFILE. Commit it and cut a release so new downloads carry it."
}
unlock() {
  ensure_hasher || { sayc "$C_R" "Cannot check the password here (need perl, python3 or openssl 3)."; exit 1; }
  if [ -n "${NEWPC_SETUP_PASSWORD:-}" ]; then
    check_password "$NEWPC_SETUP_PASSWORD" && { echo "unlocked (env)" >>"$LOG"; return; }
    sayc "$C_R" "Wrong password (NEWPC_SETUP_PASSWORD)."; exit 1
  fi
  is_tty || { sayc "$C_R" "No terminal: set NEWPC_SETUP_PASSWORD (e.g. docker run -e NEWPC_SETUP_PASSWORD=...)."; exit 1; }
  local try pw
  for try in 1 2 3; do
    pw="$(read_secret "Password ($try/3): ")"
    if check_password "$pw"; then sayc "$C_G" "Unlocked."; return; fi
    sayc "$C_R" "Wrong password."; sleep $((2 * try))
  done
  sayc "$C_R" "Too many wrong tries. Bye."; exit 1
}

# ============================================================ installed?
is_installed() {
  local i=$1 m c b; m="$(method_of "$i")"; c="${CK[$i]}"
  case "$m" in
    fn:xcode_clt) xcode-select -p >/dev/null 2>&1; return ;;
    cask:*) command -v brew >/dev/null 2>&1 || return 1; for b in ${m#cask:}; do brew list --cask "$b" >/dev/null 2>&1 || return 1; done; return 0 ;;
    brew:*) command -v brew >/dev/null 2>&1 || return 1; for b in ${m#brew:}; do brew list --formula "$b" >/dev/null 2>&1 || return 1; done; return 0 ;;
  esac
  case "$c" in
    -|"") return 1 ;;
    app:*) [ -d "/Applications/${c#app:}" ]; return ;;
  esac
  for b in $c; do command -v "$b" >/dev/null 2>&1 && return 0; done
  return 1
}

# ============================================================ custom installers
arch_deb() { case "$(uname -m)" in x86_64|amd64) echo amd64 ;; aarch64|arm64) echo arm64 ;; *) uname -m ;; esac; }
dl_tmp() { local f; f="$(mktemp -d)/$2"; fetch "$1" "$f" >>"$LOG" 2>&1 && printf '%s' "$f"; }

inst_node_linux() {
  ensure_curl || return 1
  case "$PM" in
    apt) need_root && curl -fsSL https://deb.nodesource.com/setup_lts.x | asroot bash - >>"$LOG" 2>&1 && pm_install nodejs ;;
    dnf) need_root && curl -fsSL https://rpm.nodesource.com/setup_lts.x | asroot bash - >>"$LOG" 2>&1 && pm_install nodejs ;;
    pacman) pm_install nodejs npm ;;
    zypper) pm_install nodejs-default npm-default ;;
    apk) pm_install nodejs npm ;;
    *) return 1 ;;
  esac
}
inst_chrome_linux() {
  [ "$(arch_deb)" = amd64 ] || { echo "Chrome for Linux is x86_64 only" >>"$LOG"; return 1; }
  local f
  case "$PM" in
    apt) f="$(dl_tmp https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb chrome.deb)" && pm_install "$f" ;;
    dnf) pm_install https://dl.google.com/linux/direct/google-chrome-stable_current_x86_64.rpm ;;
    zypper) f="$(dl_tmp https://dl.google.com/linux/direct/google-chrome-stable_current_x86_64.rpm chrome.rpm)" && asroot zypper --non-interactive --no-gpg-checks install "$f" </dev/null >>"$LOG" 2>&1 ;;
    *) echo "Chrome: no package for $PM (use the AUR / Flatpak)" >>"$LOG"; return 1 ;;
  esac
}
inst_vscode_linux() { # official Microsoft repo (code.visualstudio.com/docs/setup/linux)
  ensure_curl || return 1
  local key; key="$(mktemp)"
  case "$PM" in
    apt)
      pm_install gpg apt-transport-https || return 1
      curl -fsSL https://packages.microsoft.com/keys/microsoft.asc | gpg --dearmor >"$key" 2>>"$LOG" || return 1
      asroot install -D -o root -g root -m 644 "$key" /usr/share/keyrings/microsoft.gpg || return 1
      printf 'Types: deb\nURIs: https://packages.microsoft.com/repos/code\nSuites: stable\nComponents: main\nArchitectures: amd64,arm64,armhf\nSigned-By: /usr/share/keyrings/microsoft.gpg\n' \
        | asroot tee /etc/apt/sources.list.d/vscode.sources >/dev/null || return 1
      echo "code code/add-microsoft-repo boolean false" | asroot debconf-set-selections 2>>"$LOG"
      APT_UPDATED=0; pm_install code ;;
    dnf|zypper)
      asroot rpm --import https://packages.microsoft.com/keys/microsoft.asc >>"$LOG" 2>&1 || return 1
      printf '[code]\nname=Visual Studio Code\nbaseurl=https://packages.microsoft.com/yumrepos/vscode\nenabled=1\nautorefresh=1\ntype=rpm-md\ngpgcheck=1\ngpgkey=https://packages.microsoft.com/keys/microsoft.asc\n' \
        | asroot tee "$( [ "$PM" = dnf ] && echo /etc/yum.repos.d/vscode.repo || echo /etc/zypp/repos.d/vscode.repo )" >/dev/null || return 1
      pm_install code ;;
    pacman) pm_install code ;;
    *) echo "VS Code: no package for $PM" >>"$LOG"; return 1 ;;
  esac
}
inst_docker_linux() {
  ensure_curl || return 1
  case "$PM" in
    pacman|apk) pm_install docker || return 1 ;;
    *) need_root && curl -fsSL https://get.docker.com | asroot sh >>"$LOG" 2>&1 || return 1 ;;
  esac
  command -v systemctl >/dev/null 2>&1 && asroot systemctl enable --now docker >>"$LOG" 2>&1
  if [ "$(id -u)" != 0 ]; then asroot usermod -aG docker "$(id -un)" >>"$LOG" 2>&1 && say "   (log out and back in to use docker without sudo)"; fi
  return 0
}
inst_xcode_clt() {
  xcode-select -p >/dev/null 2>&1 && return 0
  xcode-select --install >>"$LOG" 2>&1
  say "   Apple's installer window opened: finish it, then re-run setup for the rest."
  return 0
}
inst_clipfox_mac() {
  local json dmg sha tmpd f want got mnt
  json="$(fetch_stdout "https://api.github.com/repos/NazmulGit/ClipFox/releases/latest")" || return 1
  dmg="$(printf '%s' "$json" | grep -o '"browser_download_url": *"[^"]*-universal\.dmg"' | head -n1 | sed 's/.*"\(http[^"]*\)"/\1/')"
  sha="$(printf '%s' "$json" | grep -o '"browser_download_url": *"[^"]*-universal\.dmg\.sha256"' | head -n1 | sed 's/.*"\(http[^"]*\)"/\1/')"
  [ -n "$dmg" ] && [ -n "$sha" ] || { echo "ClipFox: dmg or .sha256 missing in latest release" >>"$LOG"; return 1; }
  tmpd="$(mktemp -d)"; f="$tmpd/ClipFox.dmg"
  fetch "$dmg" "$f" || return 1
  want="$(fetch_stdout "$sha" | awk '{print tolower($1)}')"
  got="$(shasum -a 256 "$f" | awk '{print tolower($1)}')"
  [ -n "$want" ] && [ "$want" = "$got" ] || { echo "ClipFox: sha256 mismatch" >>"$LOG"; return 1; }
  mnt="$tmpd/mnt"; mkdir -p "$mnt"
  hdiutil attach -nobrowse -quiet -mountpoint "$mnt" "$f" >>"$LOG" 2>&1 || return 1
  rm -rf /Applications/.ClipFox.app.new
  cp -R "$mnt/ClipFox.app" /Applications/.ClipFox.app.new >>"$LOG" 2>&1; local rc=$?
  hdiutil detach -quiet "$mnt" >>"$LOG" 2>&1
  [ $rc = 0 ] || { rm -rf /Applications/.ClipFox.app.new; return 1; }
  rm -rf /Applications/ClipFox.app && mv /Applications/.ClipFox.app.new /Applications/ClipFox.app || return 1
  xattr -dr com.apple.quarantine /Applications/ClipFox.app 2>/dev/null   # checksum-verified, ad-hoc signed build
  open -a /Applications/ClipFox.app 2>/dev/null
  return 0
}

# ============================================================ install one item
install_item() { # -> sets R (result text)
  local i=$1 m spec pkgs; m="$(method_of "$i")"
  case "$m" in
    pkg:*)  spec="${m#pkg:}"; pkgs="$(pkg_for "$spec")" || { R="FAILED (no package for $PM)"; return; }
            if [ "$A_DRY" = 1 ]; then R="dry-run"; sayc "$C_Y" "  [dry-run] $PM install $pkgs"; return; fi
            # shellcheck disable=SC2086
            pm_install $pkgs ;;
    sh:*|bash:*)
            local sh="${m%%:*}" url="${m#*:}"
            if [ "$A_DRY" = 1 ]; then R="dry-run"; sayc "$C_Y" "  [dry-run] curl -fsSL $url | $sh"; return; fi
            ensure_curl && curl -fsSL "$url" | "$sh" >>"$LOG" 2>&1 ;;
    npm:*)  if [ "$A_DRY" = 1 ]; then R="dry-run"; sayc "$C_Y" "  [dry-run] npm install -g ${m#npm:}  (installs Node.js first if missing)"; return; fi
            if ! command -v npm >/dev/null 2>&1; then say "   npm missing - installing Node.js first"; inst_node_linux || { R="FAILED (could not install Node.js)"; return; }; fi
            if [ -w "$(npm prefix -g 2>/dev/null)/lib" ] 2>/dev/null; then npm install -g "${m#npm:}" </dev/null >>"$LOG" 2>&1
            else asroot npm install -g "${m#npm:}" </dev/null >>"$LOG" 2>&1; fi ;;
    brew:*) if [ "$A_DRY" = 1 ]; then R="dry-run"; sayc "$C_Y" "  [dry-run] brew install ${m#brew:}"; return; fi
            ensure_brew || { R="FAILED (Homebrew install failed)"; return; }
            # shellcheck disable=SC2086
            brew install ${m#brew:} >>"$LOG" 2>&1 ;;
    cask:*) if [ "$A_DRY" = 1 ]; then R="dry-run"; sayc "$C_Y" "  [dry-run] brew install --cask ${m#cask:}"; return; fi
            ensure_brew || { R="FAILED (Homebrew install failed)"; return; }
            # shellcheck disable=SC2086
            brew install --cask ${m#cask:} >>"$LOG" 2>&1 ;;
    fn:*)   if [ "$A_DRY" = 1 ]; then R="dry-run"; sayc "$C_Y" "  [dry-run] ${m#fn:} (custom installer)"; return; fi
            "inst_${m#fn:}" ;;
    *)      R="FAILED (not available)"; return ;;
  esac
  local rc=$?
  if [ $rc = 0 ]; then R="ok"
  elif [ "${m%%:*}" = cask ] && tail -n 20 "$LOG" | grep -q "already an App at"; then R="skipped (app already in /Applications)"
  elif is_installed "$i"; then R="ok (installer warnings, see log)"
  else R="FAILED (exit $rc, see log)"; fi
}

# ============================================================ selection
AVAIL=()   # indexes available here
for ((i = 0; i < COUNT; i++)); do [ -z "$(unavail_reason "$i")" ] && AVAIL+=("$i"); done
group_idx() { local g=$1 i; for i in ${AVAIL[@]+"${AVAIL[@]}"}; do { [ "$g" = Both ] || [ "${G[$i]}" = "$g" ]; } && printf '%s ' "$i"; done; }
expand_sel() { # expand_sel "1,3,5-7|a" max -> numbers
  local text max tok a b t n out=""
  text="$(lower "$1")"; max=$2
  case "$text" in a|all|'*') n=1; while [ $n -le "$max" ]; do out="$out $n"; n=$((n + 1)); done; printf '%s' "$out"; return ;; esac
  for tok in $(printf '%s' "$text" | tr ',' ' '); do
    if printf '%s' "$tok" | grep -qE '^[0-9]{1,6}-[0-9]{1,6}$'; then
      a=$((10#${tok%-*})); b=$((10#${tok#*-})); [ $a -gt $b ] && { t=$a; a=$b; b=$t; }
      [ $a -lt 1 ] && a=1; [ $b -gt "$max" ] && b=$max
      n=$a; while [ $n -le $b ]; do out="$out $n"; n=$((n + 1)); done
    elif printf '%s' "$tok" | grep -qE '^[0-9]{1,6}$'; then
      n=$((10#$tok)); [ $n -ge 1 ] && [ $n -le "$max" ] && out="$out $n"
    fi
  done
  printf '%s' "$out" | tr ' ' '\n' | awk 'NF && !seen[$0]++' | tr '\n' ' '
}
show_list() { # show_list "idx idx ..." [status]
  local n=0 i tag
  for i in $1; do
    n=$((n + 1)); tag=""
    if [ "${2:-}" = status ] && is_installed "$i"; then tag="  [installed]"; fi
    if [ -n "$tag" ]; then printf '%s  %2d) %-28s %-12s%s%s\n' "$C_D" "$n" "${N[$i]}" "${K[$i]}" "$tag" "$C_0"
    else printf '  %2d) %-28s %s\n' "$n" "${N[$i]}" "${K[$i]}"; fi
  done
}
show_unavailable() {
  local i r shown=0
  for ((i = 0; i < COUNT; i++)); do
    r="$(unavail_reason "$i")"; [ -z "$r" ] && continue
    [ $shown = 0 ] && { printf '%s  Not available here:%s\n' "$C_D" "$C_0"; shown=1; }
    printf '%s     - %-28s %s%s\n' "$C_D" "${N[$i]}" "$r" "$C_0"
  done
}

# ============================================================ run installs
FAILED_N=0
run_install() { # run_install "idx idx ..."
  local list="$1" total=0 n=0 i r
  for i in $list; do total=$((total + 1)); done
  [ $total = 0 ] && { sayc "$C_Y" "Nothing to install."; return; }
  if [ "$A_DRY" = 1 ]; then head1 "Will install $total item(s)  [DRY RUN - nothing changes]  ($A_TARGET${PM:+, $PM})"
  else head1 "Will install $total item(s)  ($A_TARGET${PM:+, $PM})"; fi
  for i in $list; do printf '   - %s\n' "${N[$i]}"; done
  if [ "$A_YES" != 1 ]; then
    is_tty || { sayc "$C_R" "No terminal to confirm: add --yes."; FAILED_N=1; return; }
    case "$(lower "$(ask 'Continue? (y/n) ')")" in y|yes) ;; *) sayc "$C_Y" "Cancelled."; return ;; esac
  fi
  if [ "$A_DRY" != 1 ] && [ -n "$SUDO" ] && [ "$SUDO" != "__nosudo__" ] && [ "$PLAT" = linux ] && is_tty; then
    sudo -v || { sayc "$C_R" "sudo failed."; FAILED_N=1; return; }
  fi
  if [ "$A_DRY" != 1 ] && [ "$PLAT" = linux ] && { ! command -v curl >/dev/null 2>&1 || ! command -v unzip >/dev/null 2>&1; }; then
    say "  Installing prerequisites (curl, ca-certificates, unzip)..."
    pm_install curl ca-certificates unzip || sayc "$C_R" "  prerequisites failed - some installers may fail (see log)"
  fi
  local summary=""
  for i in $list; do
    n=$((n + 1)); printf '\n'; sayc "$C_C" "[$n/$total] ${N[$i]}"
    if [ "$A_DRY" != 1 ] && is_installed "$i"; then R="skipped (already installed)"; else install_item "$i"; fi
    case "$R" in FAILED*) tail -n 4 "$LOG" | sed 's/^/      | /'; sayc "$C_R" "   -> $R"; FAILED_N=$((FAILED_N + 1)) ;;
                 skipped*) sayc "$C_D" "   -> $R" ;; *) sayc "$C_G" "   -> $R" ;; esac
    summary="$summary$(printf '  %-28s %s' "${N[$i]}" "$R")
"
  done
  head1 "Summary"; printf '%s' "$summary"; printf '%s' "$summary" >>"$LOG"
  say "Log: $LOG"
  [ "$A_DRY" = 1 ] || sayc "$C_Y" "Open a NEW terminal so PATH changes (node, uv, bun, claude, ...) are picked up."
}
open_url() {
  if [ "$PLAT" = mac ]; then open "$1"; elif command -v xdg-open >/dev/null 2>&1 && [ -n "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ]; then xdg-open "$1" >/dev/null 2>&1 &
  else printf '     %s\n' "$1"; fi
}
manual_mode() {
  head1 "Manual mode - official download pages"
  local all="" i; for ((i = 0; i < COUNT; i++)); do all="$all $i"; done
  show_list "$all"
  local sel; sel="$(expand_sel "$(ask 'Numbers to open (a = all): ')" "$COUNT")"
  for i in $sel; do say "  ${N[$((i - 1))]}: ${U[$((i - 1))]}"; [ "$A_DRY" = 1 ] || open_url "${U[$((i - 1))]}"; done
}
status_mode() {
  head1 "Status ($A_TARGET)"
  local g i
  for g in Apps Essentials; do
    printf '%s  -- %s%s\n' "$C_C" "$g" "$C_0"
    for i in $(group_idx "$g"); do
      if is_installed "$i"; then printf '%s     [x] %s%s\n' "$C_G" "${N[$i]}" "$C_0"; else printf '%s     [ ] %s%s\n' "$C_D" "${N[$i]}" "$C_0"; fi
    done
  done
  show_unavailable
}
select_mode() {
  printf '\n  1) PC Apps\n  2) PC Essentials (CLI / dev)\n  3) Both lists\n  B) Back\n'
  local pool
  case "$(lower "$(ask 'Group: ')")" in 1) pool="$(group_idx Apps)" ;; 2) pool="$(group_idx Essentials)" ;; 3) pool="$(group_idx Both)" ;; *) return ;; esac
  head1 "Pick items  (examples: 1,3,5   2-6   a = all in this list)"
  show_list "$pool" status
  local arr=() i sel picked=""; for i in $pool; do arr+=("$i"); done
  sel="$(expand_sel "$(ask 'Numbers: ')" "${#arr[@]}")"
  for i in $sel; do picked="$picked ${arr[$((i - 1))]}"; done
  [ -z "${picked// /}" ] && { sayc "$C_Y" "Nothing picked."; return; }
  run_install "$picked"
}

# ============================================================ main
printf '\n%s  New PC Setup v%s  (%s%s)%s\n' "$C_C" "$NPS_VERSION" "$A_TARGET" "${PM:+, $PM}" "$C_0"
echo "start v$NPS_VERSION target=$A_TARGET pm=$PM dry=$A_DRY" >>"$LOG"

if [ "$A_LIST" = 1 ]; then
  for g in Apps Essentials; do
    echo "-- $g"
    for ((i = 0; i < COUNT; i++)); do
      [ "${G[$i]}" = "$g" ] || continue
      r="$(unavail_reason "$i")"
      if [ -z "$r" ]; then printf '  %-12s %-28s %s\n' "${K[$i]}" "${N[$i]}" "$(method_of "$i")"
      else printf '  %-12s %-28s (n/a: %s)\n' "${K[$i]}" "${N[$i]}" "$r"; fi
    done
  done
  exit 0
fi
if [ "$A_SETPW" = 1 ]; then set_password; exit $?; fi
if [ "$PLAT" = linux ] && [ -z "$PM" ]; then sayc "$C_R" "No supported package manager (apt, dnf, pacman, zypper, apk)."; exit 1; fi

unlock

picked=""
[ "$A_ALL" = 1 ] && picked="${AVAIL[*]:-}"
[ "$A_APPS" = 1 ] && picked="$picked $(group_idx Apps)"
[ "$A_ESS" = 1 ] && picked="$picked $(group_idx Essentials)"
if [ -n "$A_ONLY" ]; then
  bad=""
  for key in $(lower "$A_ONLY" | tr ',' ' '); do
    found=""
    for ((i = 0; i < COUNT; i++)); do [ "${K[$i]}" = "$key" ] && found=$i; done
    if [ -z "$found" ]; then bad="$bad $key"; continue; fi
    r="$(unavail_reason "$found")"
    if [ -n "$r" ]; then sayc "$C_Y" "Skipping ${N[$found]}: $r"; else picked="$picked $found"; fi
  done
  [ -n "$bad" ] && { sayc "$C_R" "Unknown key(s):$bad  (see --list)"; exit 2; }
fi
picked="$(printf '%s' "$picked" | tr ' ' '\n' | awk 'NF && !seen[$0]++' | tr '\n' ' ')"   # union, keep order
if [ -n "${picked// /}" ] || [ "$A_ALL" = 1 ] || [ -n "$A_ONLY" ] || [ "$A_APPS" = 1 ] || [ "$A_ESS" = 1 ]; then
  run_install "$picked"
  [ "$FAILED_N" -gt 0 ] && exit 3
  exit 0
fi

is_tty || { sayc "$C_R" "No terminal for the menu: pass --all, --apps, --essentials or --only."; exit 2; }
while true; do
  head1 "Main menu"
  printf '  1) Install ALL        (every app + every essential available here)\n'
  printf '  2) SELECT             (choose Apps / Essentials, then pick items)\n'
  printf '  3) MANUAL             (show / open official download pages)\n'
  printf '  4) STATUS             (what is already installed)\n'
  printf '  5) Change password\n  Q) Quit\n'
  choice=""; read -r -p 'Choice: ' choice || { printf '\n'; say "Bye."; exit 0; }
  case "$(lower "$choice")" in
    1) run_install "${AVAIL[*]:-}" ;;
    2) select_mode ;;
    3) manual_mode ;;
    4) status_mode ;;
    5) set_password ;;
    q|quit|exit) say "Bye."; exit 0 ;;
    *) printf '  Pick 1-5 or Q\n' ;;
  esac
done
