# PATH（順序與 zsh 相同，排在前面的優先；fish_add_path 會自動略過不存在的目錄）
fish_add_path -g ~/.local/bin /opt/homebrew/opt/curl/bin \
    /opt/homebrew/bin /usr/local/bin
fish_add_path -g -a /usr/local/go/bin ~/go/bin

# gcloud（Mac 透過 brew cask 安裝；GCP VM 已內建於 /usr/bin）
set -l gcloud_inc /opt/homebrew/Caskroom/google-cloud-sdk/latest/google-cloud-sdk/path.fish.inc
test -f $gcloud_inc; and source $gcloud_inc

# taskfile remote
set -gx TASK_X_REMOTE_TASKFILES 1

if status is-interactive; and type -q fzf
    # fzf 0.48 以上才支援 --fish；apt 的舊版改用套件附帶的 key bindings
    fzf --fish 2>/dev/null | source
    if test $pipestatus[1] -ne 0
        # Ubuntu 會自動載入 vendor_functions.d 中的 fzf_key_bindings；Debian 12 只在 doc 目錄提供
        if not functions -q fzf_key_bindings; and test -f /usr/share/doc/fzf/examples/key-bindings.fish
            source /usr/share/doc/fzf/examples/key-bindings.fish
        end
        functions -q fzf_key_bindings; and fzf_key_bindings
    end
end
