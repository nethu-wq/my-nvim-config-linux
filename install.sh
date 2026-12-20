#!/usr/bin/env bash
# Sets up Ubuntu (WSL) for the nvim config at github.com/nethu-wq/my-nvim-config-linux.
# Safe to run again: every step skips or updates what is already there.
set -euo pipefail

step() { printf '\n\033[1;34m==> %s\033[0m\n' "$1"; }
mkdir -p ~/.local/bin
export PATH="$HOME/.local/bin:$PATH"

step "Ubuntu packages"
sudo apt update
sudo apt install -y git curl wget unzip tar gzip build-essential \
  ripgrep fd-find python3 python3-pip python3-venv python-is-python3 \
  openjdk-25-jdk maven pandoc poppler-utils
ln -sf "$(command -v fdfind)" ~/.local/bin/fd

step "Neovim (latest release; the config needs 0.12+)"
curl -fLo /tmp/nvim.tar.gz https://github.com/neovim/neovim/releases/latest/download/nvim-linux-x86_64.tar.gz
sudo rm -rf /opt/nvim-linux-x86_64
sudo tar -C /opt -xzf /tmp/nvim.tar.gz
sudo ln -sf /opt/nvim-linux-x86_64/bin/nvim /usr/local/bin/nvim

step "Node.js (20 or newer)"
sudo apt install -y nodejs npm
if [ "$(node -p 'process.versions.node.split(".")[0]')" -lt 20 ]; then
  curl -fsSL https://deb.nodesource.com/setup_22.x | sudo -E bash -
  sudo apt install -y nodejs
fi

step "lazygit"
if ! sudo apt install -y lazygit; then
  LG=$(curl -s https://api.github.com/repos/jesseduffield/lazygit/releases/latest | grep -Po '"tag_name": *"v\K[^"]*')
  curl -fLo /tmp/lazygit.tar.gz "https://github.com/jesseduffield/lazygit/releases/download/v${LG}/lazygit_${LG}_Linux_x86_64.tar.gz"
  tar -xf /tmp/lazygit.tar.gz -C /tmp lazygit
  sudo install /tmp/lazygit /usr/local/bin
fi

step "Windows clipboard for nvim (win32yank)"
curl -fLo /tmp/win32yank.zip https://github.com/equalsraf/win32yank/releases/latest/download/win32yank-x64.zip
unzip -p /tmp/win32yank.zip win32yank.exe > ~/.local/bin/win32yank.exe
chmod +x ~/.local/bin/win32yank.exe

step "wslview (opens files and links in their Windows app: <leader>fo, gx, :Open)"
# Ubuntu 26.04 has no wslu package. nvim prefers wslview, and its explorer.exe fallback is
# handed Linux paths it can't open, so this converts them with wslpath first.
cat > ~/.local/bin/wslview <<'WSLVIEW'
#!/bin/sh
for arg in "$@"; do
  case "$arg" in
    *://*|mailto:*) explorer.exe "$arg" ;;
    *) explorer.exe "$(wslpath -w "$arg")" ;;
  esac
done
exit 0 # explorer.exe exits 1 even when it worked
WSLVIEW
chmod +x ~/.local/bin/wslview

step "wezterm CLI (smart-splits moves between nvim and WezTerm panes with it)"
ln -sf "/mnt/c/Program Files/WezTerm/wezterm.exe" ~/.local/bin/wezterm

step "Claude Code CLI"
command -v claude >/dev/null || curl -fsSL https://claude.ai/install.sh | bash

step "~/.bashrc: PATH, and the current folder for WezTerm tab titles"
grep -q 'HOME/.local/bin' ~/.bashrc || echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.bashrc
if ! grep -q '__wezterm_osc7' ~/.bashrc; then
  cat >> ~/.bashrc <<'BASHRC'

# Tell WezTerm the current folder (OSC 7): tab titles, and new panes open in the same folder
if [ -n "$WEZTERM_PANE" ]; then
  __wezterm_osc7() { printf '\e]7;file://%s%s\e\\' "$HOSTNAME" "$PWD"; }
  PROMPT_COMMAND="__wezterm_osc7${PROMPT_COMMAND:+;$PROMPT_COMMAND}"
fi
BASHRC
fi

step "nvim config"
if [ -d ~/.config/nvim/.git ]; then
  git -C ~/.config/nvim pull --ff-only
else
  git clone https://github.com/nethu-wq/my-nvim-config-linux.git ~/.config/nvim
fi

step "Plugins (same versions as lazy-lock.json)"
nvim --headless "+Lazy! restore" +qa

step "kulala.nvim v5.3.4 (HTTP client)"
# lazy.nvim clones the newest kulala and then checks out v5.3.4, which fails: v5.3.4 has a git
# submodule (fmt) that later versions removed. Clone v5.3.4 directly when that left it broken.
KULALA="${XDG_DATA_HOME:-$HOME/.local/share}/nvim/lazy/kulala.nvim"
if [ "$(git -C "$KULALA" describe --tags --exact-match 2>/dev/null)" != "v5.3.4" ] \
  || [ -n "$(git -C "$KULALA" status --porcelain 2>/dev/null)" ]; then
  rm -rf "$KULALA"
  git -c advice.detachedHead=false clone -q --filter=blob:none --branch v5.3.4 --recurse-submodules \
    https://github.com/mistweaverco/kulala.nvim.git "$KULALA"
fi

mkdir -p ~/projects
step "Done. Open a new Ubuntu tab, run nvim and wait for Mason to finish installing."
