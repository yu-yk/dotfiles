#!/usr/bin/env bash
# dotfiles 安裝腳本：安裝工具，並將設定檔以 symlink 連結至正確位置
# 支援 macOS（Homebrew）及 Debian/Ubuntu（apt）
# 可重複執行
set -euo pipefail

DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BIN_DIR="$HOME/.local/bin"

log() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
die() { printf '\033[1;31m錯誤：\033[0m%s\n' "$*" >&2; exit 1; }

# 將 repo 中的檔案 symlink 至目標位置；目標已存在時先備份
link() {
  local src="$DOTFILES/$1" dst="$2"
  mkdir -p "$(dirname "$dst")"
  if [ -L "$dst" ] && [ "$(readlink "$dst")" = "$src" ]; then
    return
  fi
  if [ -e "$dst" ] || [ -L "$dst" ]; then
    local bak="$dst.bak.$(date +%Y%m%d%H%M%S)"
    mv "$dst" "$bak"
    log "已備份 $dst -> $bak"
  fi
  ln -s "$src" "$dst"
  log "已連結 $dst -> $src"
}

install_macos() {
  if ! command -v brew >/dev/null; then
    log "安裝 Homebrew"
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    if [ -x /opt/homebrew/bin/brew ]; then
      eval "$(/opt/homebrew/bin/brew shellenv)"
    else
      eval "$(/usr/local/bin/brew shellenv)"
    fi
  fi
  log "brew bundle"
  brew bundle --file "$DOTFILES/Brewfile"
}

# Linux：將 Go 官方 tarball 安裝至 /usr/local/go；已是最新穩定版時略過
install_go_linux() {
  local sudo="" arch release version file sha tmp
  [ "$(id -u)" -ne 0 ] && sudo="sudo"
  case "$(uname -m)" in
    x86_64) arch=amd64 ;;
    aarch64 | arm64) arch=arm64 ;;
    *) die "Go 不支援自動安裝的架構：$(uname -m)" ;;
  esac

  release="$(curl -fsSL 'https://go.dev/dl/?mode=json' | jq -r --arg arch "$arch" '
    .[0].files[] | select(.os == "linux" and .arch == $arch and .kind == "archive")
    | "\(.version) \(.filename) \(.sha256)"')"
  read -r version file sha <<<"$release"
  [ -n "$sha" ] || die "無法取得 Go 最新版本資訊"

  if [ "$(head -n 1 /usr/local/go/VERSION 2>/dev/null)" = "$version" ]; then
    log "Go 已是最新版本（$version）"
  else
    log "安裝 $version 至 /usr/local/go"
    tmp="$(mktemp -d)"
    curl -fsSL -o "$tmp/$file" "https://go.dev/dl/$file"
    echo "$sha  $tmp/$file" | sha256sum -c --quiet - || die "Go checksum 不符"
    # 官方要求先移除舊版，不可直接覆蓋解壓
    $sudo rm -rf /usr/local/go
    $sudo tar -C /usr/local -xzf "$tmp/$file"
    rm -rf "$tmp"
  fi

  # 必須置於 ~/.profile 最前：其後載入的 .bashrc 會 exec fish。
  # 經 SSH 連線的編輯器透過 login bash 取得 PATH，不會讀取 config.fish
  if ! grep -qF '/usr/local/go/bin' "$HOME/.profile" 2>/dev/null; then
    log "於 ~/.profile 加入 Go 的 PATH"
    tmp="$(mktemp)"
    {
      echo '# Go（須置於載入 .bashrc 之前，因為 .bashrc 會 exec fish）'
      echo 'export PATH=$PATH:/usr/local/go/bin:$HOME/go/bin'
      echo
      if [ -f "$HOME/.profile" ]; then cat "$HOME/.profile"; fi
    } >"$tmp"
    cat "$tmp" >"$HOME/.profile"
    rm -f "$tmp"
  fi
  export PATH="/usr/local/go/bin:$PATH"
}

install_gopls() {
  log "安裝 gopls"
  go install golang.org/x/tools/gopls@latest
}

# macOS 及 Linux 均使用官方 rustup；rustup 會自行設定 bash 及 fish 的 PATH
install_rust() {
  export PATH="$HOME/.cargo/bin:$PATH"
  if command -v rustup >/dev/null; then
    log "更新 Rust"
    rustup update stable
  else
    log "以 rustup 安裝 Rust"
    curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y
  fi
  rustup component add rust-analyzer
}

install_linux() {
  command -v apt-get >/dev/null || die "Linux 僅支援 Debian/Ubuntu（apt）"

  local sudo=""
  [ "$(id -u)" -ne 0 ] && sudo="sudo"

  log "以 apt 安裝工具"
  $sudo apt-get update -qq
  $sudo env DEBIAN_FRONTEND=noninteractive apt-get install -y -qq \
    ca-certificates fish fzf git curl wget vim jq ripgrep fd-find build-essential >/dev/null

  mkdir -p "$BIN_DIR"
  # Debian/Ubuntu 的 fd 指令名稱為 fdfind
  if command -v fdfind >/dev/null; then
    ln -sf "$(command -v fdfind)" "$BIN_DIR/fd"
  fi

  # GCP OS Login 無法使用 chsh，因此由互動式 bash 切換至 fish
  local marker="# >>> dotfiles: exec fish >>>"
  if ! grep -qF "$marker" "$HOME/.bashrc" 2>/dev/null; then
    log "於 ~/.bashrc 加入自動切換至 fish"
    cat >>"$HOME/.bashrc" <<'EOF'

# >>> dotfiles: exec fish >>>
# 互動式 bash 啟動後立即切換至 fish；如需停留在 bash，請執行 `FISH_STARTED=1 bash`
if [[ $- == *i* ]] && command -v fish >/dev/null && [[ -z ${FISH_STARTED-} ]]; then
  export FISH_STARTED=1
  exec fish
fi
# <<< dotfiles: exec fish <<<
EOF
  fi

  install_go_linux
}

case "$(uname -s)" in
  Darwin) install_macos ;;
  Linux) install_linux ;;
  *) die "不支援的作業系統：$(uname -s)" ;;
esac

install_gopls
install_rust

link fish/config.fish "$HOME/.config/fish/config.fish"
link git/.gitconfig "$HOME/.gitconfig"

log "完成！重新開啟 terminal（或重新 SSH 登入）即可使用 fish"
