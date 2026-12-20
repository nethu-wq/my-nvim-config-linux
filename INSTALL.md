# Setup Guide (Ubuntu / WSL)

This is the Linux version of the config, for Ubuntu (tested target: Ubuntu 26.04 on WSL 2).
The Windows version lives in [my-nvim-config](https://github.com/nethu-wq/my-nvim-config).

---

## Quick install

From a fresh Ubuntu, one script installs everything below and clones this config:

```bash
curl -fsSL https://raw.githubusercontent.com/nethu-wq/my-nvim-config-linux/main/install.sh -o ~/install-nvim.sh
bash ~/install-nvim.sh
```

It asks for your sudo password and is safe to run again. Then open a new terminal, run `nvim`,
and wait for Mason to finish installing language servers (`:Mason` shows progress).

The sections below say what it installs and why, if you'd rather do it by hand.

---

## 1. Neovim (0.12 or later)

The Spring Boot plugin needs 0.12+, newer than Ubuntu's package, so use the release build:

```bash
curl -fLo /tmp/nvim.tar.gz https://github.com/neovim/neovim/releases/latest/download/nvim-linux-x86_64.tar.gz
sudo rm -rf /opt/nvim-linux-x86_64 && sudo tar -C /opt -xzf /tmp/nvim.tar.gz
sudo ln -sf /opt/nvim-linux-x86_64/bin/nvim /usr/local/bin/nvim
```

## 2. Basics: git, a C compiler (Treesitter), ripgrep and fd (search)

```bash
sudo apt install -y git curl wget unzip tar gzip build-essential ripgrep fd-find
mkdir -p ~/.local/bin && ln -sf "$(command -v fdfind)" ~/.local/bin/fd   # Ubuntu calls fd "fdfind"
```

## 3. A Nerd Font

Icons need one. On WSL the font comes from the Windows terminal (WezTerm, Windows Terminal), so
install it on Windows. On desktop Ubuntu, unzip JetBrainsMono from https://www.nerdfonts.com into
`~/.local/share/fonts` and run `fc-cache -f`.

## 4. Node.js 20+ (TypeScript, Tailwind, several Mason tools)

```bash
sudo apt install -y nodejs npm
node --version   # if below 20: curl -fsSL https://deb.nodesource.com/setup_22.x | sudo -E bash - && sudo apt install -y nodejs
```

## 5. Java JDK 25 + Maven (Java workflow)

```bash
sudo apt install -y openjdk-25-jdk maven
```

The config looks for JDK 25 in `/usr/lib/jvm`, SDKMAN (`~/.sdkman/candidates/java/25*`) or
`$JAVA_HOME`, and runs jdtls on it. Projects with a `mvnw` / `gradlew` wrapper (every Spring
Initializr project has one) use it; Gradle itself is optional.

## 5b. Spring Boot (optional)

- The Spring Boot language server and the `pom.xml` server (`lemminx`) are installed by Mason on
  first launch. Restart Neovim once `:Mason` shows them done.
- The Spring Initializr wizard (`<leader>jn`) needs `curl` and `unzip`.
- Test panel (neotest), once inside Neovim: `:NeotestJava setup`
- Database UI (`<leader>D`): install your database's client (`psql`, `mysql`, `sqlite3`...).
- Troubleshooting: `:checkhealth spring_boot`, log at `~/.local/state/nvim/spring-boot-ls.log`.

## 6. Python (Python LSP, `<leader>r` runs the file with `python3`)

```bash
sudo apt install -y python3 python3-pip python3-venv python-is-python3
```

## 7. Documents and tools

```bash
sudo apt install -y pandoc poppler-utils   # open .docx/.pptx and .pdf as text
sudo apt install -y lazygit                # <leader>gg
```

## 8. Claude CLI (`<leader>ac`)

```bash
curl -fsSL https://claude.ai/install.sh | bash
```

## 9. WSL only

```bash
# <leader>fo, gx and :Open open files in their Windows app. Ubuntu 26.04 has no wslu package,
# so install.sh writes a small ~/.local/bin/wslview that runs explorer.exe on the wslpath -w path.

# y / p use the Windows clipboard
curl -fLo /tmp/win32yank.zip https://github.com/equalsraf/win32yank/releases/latest/download/win32yank-x64.zip
unzip -p /tmp/win32yank.zip win32yank.exe > ~/.local/bin/win32yank.exe && chmod +x ~/.local/bin/win32yank.exe

# Ctrl+Alt+h/j/k/l moves between nvim splits and WezTerm panes (smart-splits)
ln -sf "/mnt/c/Program Files/WezTerm/wezterm.exe" ~/.local/bin/wezterm
```

WezTerm must pass `WEZTERM_PANE`, `WEZTERM_UNIX_SOCKET` and `SMART_SPLITS_WEZTERM` into WSL
through `WSLENV` for the pane navigation to work. Check with `:checkhealth smart-splits-backend-wezterm`.

Keep projects in the Linux home (`~/projects`), not under `/mnt/c`: jdtls is very slow there.

---

## Installing the Config

```bash
git clone https://github.com/nethu-wq/my-nvim-config-linux.git ~/.config/nvim
nvim    # then :Lazy restore, :Mason, :checkhealth
```

On first launch, lazy.nvim downloads every plugin; `:Lazy restore` pins them to `lazy-lock.json`.

The HTTP client (kulala) is pinned to v5.3.4, the last release without the closed-source,
license-token backend. lazy.nvim can't check that version out over a newer clone (it has a git
submodule later versions dropped), so if kulala shows an error, clone it directly (install.sh
does this for you):

```bash
rm -rf ~/.local/share/nvim/lazy/kulala.nvim
git clone --filter=blob:none --branch v5.3.4 --recurse-submodules \
  https://github.com/mistweaverco/kulala.nvim.git ~/.local/share/nvim/lazy/kulala.nvim
```

---

## Keybinds

Check `vim-shorts.md` in this repo for a full list of keybinds and shortcuts.
