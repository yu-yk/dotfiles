# dotfiles

個人 shell 設定（fish + fzf），適用於 macOS 及 Debian/Ubuntu。

## 安裝

```bash
git clone https://github.com/yu-yk/dotfiles.git ~/dotfiles
~/dotfiles/install.sh
```

`install.sh` 會執行以下操作：

- **macOS**：若未安裝 Homebrew 則先安裝，再以 `brew bundle` 安裝 `Brewfile` 中的工具
- **Linux**：以 apt 安裝 fish、fzf 等工具，並於 `~/.bashrc` 加入自動切換至 fish 的設定（GCP OS Login 無法使用 `chsh`）。若 apt 的 fzf 版本低於 0.48，`config.fish` 會自動改用套件附帶的 key bindings
- 將 `fish/config.fish` 及 `git/.gitconfig` symlink 至 home 目錄；目標檔案已存在時會先備份為 `.bak.<時間>`

## 結構

| 檔案 | 連結至 |
|---|---|
| `fish/config.fish` | `~/.config/fish/config.fish` |
| `git/.gitconfig` | `~/.gitconfig` |
| `Brewfile` | （macOS 專用） |

## 注意事項

- 此為私人 repo：於 VM 上 clone 前需先執行 `gh auth login`，或使用具權限的 token
- 在 Linux 上如需停留在 bash：`FISH_STARTED=1 bash`
