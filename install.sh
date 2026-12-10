#!/bin/bash

set -e

# Status lines: ✅ applied, ⏭️ skipped, ⚠️ needs your action, ❌ failed.
applied() { echo "  ✅ $*"; }
skipped() { echo "  ⏭️  $*"; }
warn() { echo "  ⚠️  $*" >&2; }
failed() { echo "  ❌ $*" >&2; }

# set -e stops at the first failed command; say so instead of exiting quietly.
on_exit() {
    rc=$?
    if [ "$rc" -ne 0 ]; then
        echo "❌ install.sh stopped early (exit $rc)" >&2
    fi
}
trap on_exit EXIT

echo "Installing dotfiles (idempotent)..."

# Machine profile: work | personal | sandbox, from $DOTFILES_PROFILE.
# Saved in ~/.zshenv (untracked; ~/.zshrc is a synced file). Unset and no
# terminal (sandbox provisioning) means sandbox, without saving it.
profile="${DOTFILES_PROFILE:-}"
if [ -z "$profile" ] && [ -f "$HOME/.zshenv" ]; then
    profile=$(sed -n 's/^export DOTFILES_PROFILE=//p' "$HOME/.zshenv" | tail -1)
fi
if [ -z "$profile" ]; then
    if [ -t 0 ]; then
        while :; do
            printf "  What machine is this? [w]ork, [p]ersonal, [s]andbox: "
            read -r reply || { echo; failed "no machine type chosen"; exit 1; }
            case "$reply" in
                w) profile=work; break ;;
                p) profile=personal; break ;;
                s) profile=sandbox; break ;;
            esac
        done
        echo "export DOTFILES_PROFILE=$profile" >> "$HOME/.zshenv"
        applied "saved DOTFILES_PROFILE=$profile to ~/.zshenv"
    else
        profile=sandbox
    fi
fi
case "$profile" in
    work|personal|sandbox) echo "Profile: $profile" ;;
    *) failed "DOTFILES_PROFILE='$profile' must be work, personal or sandbox"; exit 1 ;;
esac

# --- Submodules (fzf-tab, vendored skills, etc.; before symlinks that point into them) ---
# Checks out the commit this repo records; never moves to a newer upstream commit.

if [ -f "$HOME/dotfiles/.gitmodules" ]; then
    git -C "$HOME/dotfiles" submodule update --init --recursive
fi

# --- Symlinks ---

# Claude Code
mkdir -p "$HOME/.claude"
link_if_missing() {
    local target="$1" linkname="$2"
    if [ ! -e "$linkname" ] && [ ! -L "$linkname" ]; then
        ln -s "$target" "$linkname"
        applied "linked $linkname"
    else
        skipped "$linkname exists"
    fi
}

# Physical path of a directory, or empty if it isn't one.
resolve_dir() { (cd "$1" 2>/dev/null && pwd -P); }

# ~/.config/<name> → ~/dotfiles/<name>. Three cases beyond a plain link:
#   - ~/.config is itself the dotfiles symlink, so the path already resolves;
#   - an empty dir sits there (usually left by an earlier mkdir), so remove it;
#   - a real dir with contents, so ask before moving it aside.
link_config_dir() {
    local name="$1"
    local target="$HOME/dotfiles/$name"
    local linkname="$HOME/.config/$name"

    if [ "$(resolve_dir "$HOME/.config")" = "$(resolve_dir "$HOME/dotfiles")" ]; then
        skipped "~/.config is the dotfiles symlink, $name already in place"
        return
    fi

    if [ -L "$linkname" ]; then
        if [ "$(resolve_dir "$linkname")" = "$(resolve_dir "$target")" ]; then
            skipped "$linkname already linked"
        else
            warn "$linkname points to $(readlink "$linkname"), not $target"
        fi
        return
    fi

    if [ ! -e "$linkname" ]; then
        ln -s "$target" "$linkname"
        applied "linked $linkname"
        return
    fi

    # Empty dir holds no data; take it without asking.
    if [ -d "$linkname" ] && rmdir "$linkname" 2>/dev/null; then
        ln -s "$target" "$linkname"
        applied "linked $linkname (removed empty dir)"
        return
    fi

    if [ -t 0 ]; then
        local backup="$linkname.bak.$(date +%Y%m%d-%H%M%S)"
        printf "  %s is a real directory. Move it to %s and link? [y/N] " "$linkname" "$(basename "$backup")"
        read -r reply
        case "$reply" in
            y|Y|yes|YES)
                mv "$linkname" "$backup"
                ln -s "$target" "$linkname"
                applied "linked $linkname (old contents kept in $backup)"
                ;;
            *)
                skipped "kept existing $linkname"
                ;;
        esac
    else
        warn "$linkname is a real directory; re-run install.sh interactively to replace it"
    fi
}

link_if_missing "$HOME/dotfiles/ai/aiSystemInstructions.md" "$HOME/.claude/CLAUDE.md"
mkdir -p "$HOME/.codex"
link_if_missing "$HOME/dotfiles/ai/aiSystemInstructions.md" "$HOME/.codex/AGENTS.md"
link_if_missing "$HOME/dotfiles/ai/agents" "$HOME/.claude/agents"
link_if_missing "$HOME/dotfiles/ai/slash_cmds/Claude" "$HOME/.claude/commands"

# Gemini slash commands
mkdir -p "$HOME/.gemini"
link_if_missing "$HOME/dotfiles/ai/slash_cmds/Gemini" "$HOME/.gemini/commands"

# Skills: link per-skill into both ~/.claude/skills and ~/.agents/skills —
# not the whole dir, since both also hold skills installed by other tooling
# that aren't tracked here.
mkdir -p "$HOME/.claude/skills" "$HOME/.agents/skills"

# Work profile: no dotfiles skills. Remove links an earlier run made;
# skills from other tooling (real dirs or links elsewhere) stay.
if [ "$profile" = work ]; then
    for link in "$HOME"/.claude/skills/* "$HOME"/.agents/skills/*; do
        [ -L "$link" ] || continue
        case "$(readlink "$link")" in
            "$HOME"/dotfiles/ai/*)
                rm "$link"
                applied "removed $link (work profile)"
                ;;
        esac
    done
else
    for skill in "$HOME"/dotfiles/ai/skills/*/; do
        name=$(basename "$skill")
        link_if_missing "$skill" "$HOME/.claude/skills/$name"
        link_if_missing "$skill" "$HOME/.agents/skills/$name"
    done

    # Third-party skills: each one is a git submodule under ai/vendor, pinned to
    # the commit this repo records. Link its skills the same way as the dotfiles
    # skills above. A name that already exists is kept.
    # Each line is "<submodule dir> <dir in it that holds skill dirs>".
    # To update: check out a new tag in the submodule, then commit and push.
    while read -r repo subdir; do
        for skill in "$HOME/dotfiles/$repo/$subdir"/*/; do
            [ -f "$skill/SKILL.md" ] || continue
            name=$(basename "$skill")
            link_if_missing "$skill" "$HOME/.claude/skills/$name"
            link_if_missing "$skill" "$HOME/.agents/skills/$name"
        done
    done <<EOF_SKILLS
ai/vendor/mattpocock-skills skills/engineering
ai/vendor/mattpocock-skills skills/productivity
EOF_SKILLS
fi

# settings.json: if a regular file exists, ask whether to replace it with the
# dotfile symlink (machine-specific overrides belong in settings.local.json).
settings_link="$HOME/.claude/settings.json"
settings_target="$HOME/dotfiles/ai/claude_settings.json"
if [ -L "$settings_link" ]; then
    skipped "$settings_link already linked"
elif [ -f "$settings_link" ]; then
    if [ -t 0 ]; then
        printf "  %s is a regular file. Replace with symlink to dotfile? [y/N] " "$settings_link"
        read -r reply
        case "$reply" in
            y|Y|yes|YES)
                rm "$settings_link"
                ln -s "$settings_target" "$settings_link"
                applied "linked $settings_link (old file removed; put machine overrides in settings.local.json)"
                ;;
            *)
                skipped "kept existing $settings_link"
                ;;
        esac
    else
        warn "$settings_link is a regular file; re-run install.sh interactively to replace with symlink"
    fi
else
    ln -s "$settings_target" "$settings_link"
    applied "linked $settings_link"
fi

# T3 keybindings: only if T3 is installed (~/.t3 exists). T3 writes a real
# file on first run, so ask before moving it aside.
if [ -d "$HOME/.t3" ]; then
    t3_link="$HOME/.t3/userdata/keybindings.json"
    t3_target="$HOME/dotfiles/t3/keybindings.json"
    mkdir -p "$HOME/.t3/userdata"
    if [ -L "$t3_link" ]; then
        skipped "$t3_link already linked"
    elif [ ! -e "$t3_link" ]; then
        ln -s "$t3_target" "$t3_link"
        applied "linked $t3_link"
    elif [ -t 0 ]; then
        t3_backup="$t3_link.bak.$(date +%Y%m%d-%H%M%S)"
        printf "  %s is a regular file. Move it to %s and link? [y/N] " "$t3_link" "$(basename "$t3_backup")"
        read -r reply
        case "$reply" in
            y|Y|yes|YES)
                mv "$t3_link" "$t3_backup"
                ln -s "$t3_target" "$t3_link"
                applied "linked $t3_link (old file kept in $t3_backup)"
                ;;
            *)
                skipped "kept existing $t3_link"
                ;;
        esac
    else
        warn "$t3_link is a regular file; re-run install.sh interactively to replace it"
    fi
else
    skipped "T3 not installed, skipping keybindings"
fi

# Configs linked one by one into ~/.config. Add a line here for each new one.
mkdir -p "$HOME/.config"
link_config_dir nvim
link_config_dir herdr
link_config_dir btop
link_config_dir rex
link_config_dir lazygit

# Herdr.app: link only keys.json; the rest of ~/.config/herdr-app is app state.
mkdir -p "$HOME/.config/herdr-app"
link_if_missing "$HOME/dotfiles/herdr-app/keys.json" "$HOME/.config/herdr-app/keys.json"

# herdr plugins live in the repo, but the link to them is machine state
# (~/.config/herdr/plugins.json), so register them here.
# Each line is "<plugin id> <dir under herdr/>".
while read -r plugin_id plugin_dir; do
    if ! command -v herdr >/dev/null 2>&1; then
        skipped "herdr not installed, skipping $plugin_id plugin"
    elif herdr plugin list --plugin "$plugin_id" </dev/null 2>/dev/null | grep -q "$plugin_id"; then
        skipped "$plugin_id plugin already linked"
    else
        if herdr plugin link "$HOME/dotfiles/herdr/$plugin_dir" </dev/null >/dev/null; then
            applied "linked $plugin_id plugin"
        else
            failed "could not link $plugin_id plugin"
        fi
    fi
done <<EOF_PLUGINS
saif.herdr-mru mru
saif.herdr-pane-titles pane-titles
EOF_PLUGINS

# Global gitignore
if [ ! -L "$HOME/.gitignore_global" ]; then
    ln -sf "$HOME/dotfiles/global.gitignore" "$HOME/.gitignore_global"
    git config --global core.excludesfile "$HOME/.gitignore_global"
    applied "linked global gitignore"
else
    skipped "global gitignore already linked"
fi

# Shared Git configuration
git_config="$HOME/dotfiles/git/pub.gitconfig"
if git config --global --get-all include.path | grep -Fxq "$git_config"; then
    skipped "shared git config already included"
else
    git config --global --add include.path "$git_config"
    applied "included shared git config"
fi

# --- Zsh ---

if ! command -v zsh >/dev/null 2>&1; then
    echo "  installing zsh..."
    if command -v brew >/dev/null 2>&1; then
        brew install zsh
    elif command -v apt-get >/dev/null 2>&1; then
        sudo apt-get update && sudo apt-get install -y zsh
    elif command -v dnf >/dev/null 2>&1; then
        sudo dnf install -y zsh
    elif command -v pacman >/dev/null 2>&1; then
        sudo pacman -S --noconfirm zsh
    else
        warn "install zsh manually (no known package manager found)"
    fi
    command -v zsh >/dev/null 2>&1 && applied "installed zsh"
else
    skipped "zsh already installed"
fi

mkdir -p "$HOME/.zsh"
if [ ! -d "$HOME/.zsh/zsh-autosuggestions" ]; then
    git clone https://github.com/zsh-users/zsh-autosuggestions "$HOME/.zsh/zsh-autosuggestions"
    applied "installed zsh-autosuggestions"
else
    skipped "zsh-autosuggestions already installed"
fi
if [ ! -d "$HOME/.zsh/zsh-syntax-highlighting" ]; then
    git clone https://github.com/zsh-users/zsh-syntax-highlighting "$HOME/.zsh/zsh-syntax-highlighting"
    applied "installed zsh-syntax-highlighting"
else
    skipped "zsh-syntax-highlighting already installed"
fi

# Just zsh completion (brew ships it; apt/cargo/tarball installs don't)
if command -v just >/dev/null 2>&1; then
    mkdir -p "$HOME/.zsh/completions"
    if [ ! -f "$HOME/.zsh/completions/_just" ]; then
        just --completions zsh > "$HOME/.zsh/completions/_just"
        applied "generated _just completion"
    else
        skipped "_just completion already present"
    fi
fi

# Source pub.zsh from .zshrc
touch "$HOME/.zshrc"
if ! grep -qF 'source $HOME/dotfiles/pub.zsh' "$HOME/.zshrc"; then
    echo 'source $HOME/dotfiles/pub.zsh' >> "$HOME/.zshrc"
    applied "added pub.zsh source to .zshrc"
else
    skipped "pub.zsh already sourced in .zshrc"
fi


# --- npm supply-chain hardening ---

if command -v npm >/dev/null 2>&1; then
    npm_ver=$(npm --version)
    npm_major=${npm_ver%%.*}
    npm_minor=${npm_ver#*.}; npm_minor=${npm_minor%%.*}
    if [ "$npm_major" -gt 11 ] || { [ "$npm_major" -eq 11 ] && [ "$npm_minor" -ge 10 ]; }; then
        for pair in min-release-age=7 allow-git=none; do
            key=${pair%%=*}; value=${pair#*=}
            if [ "$(npm config get "$key")" = "$value" ]; then
                skipped "npm $key already $value"
            else
                npm config set "$key" "$value"
                applied "set npm $key=$value"
            fi
        done

        # Codex and its platform packages can update immediately; other npm
        # packages still have the seven-day release-age window.
        if [ "$npm_major" -gt 11 ] || { [ "$npm_major" -eq 11 ] && [ "$npm_minor" -ge 17 ]; }; then
            npm_userconfig=$(npm config get userconfig)
            if grep -qxF 'min-release-age-exclude[]=@openai/codex*' "$npm_userconfig" 2>/dev/null; then
                skipped "npm Codex release-age exemption already set"
            else
                printf '\n%s\n' 'min-release-age-exclude[]=@openai/codex*' >> "$npm_userconfig"
                applied "exempted @openai/codex* from npm min-release-age"
            fi
        else
            warn "npm $npm_ver needs 11.17+ for the Codex release-age exemption."
        fi
    else
        failed "npm $npm_ver is too old — min-release-age/allow-git need 11.10+."
        echo "     An older npm drops both keys in silence, so the machine would" >&2
        echo "     install with no supply-chain guard. Upgrade npm, then re-run." >&2
        exit 1
    fi
fi

# --- tree-sitter-cli (required by nvim-treesitter main branch) ---

if ! command -v tree-sitter >/dev/null 2>&1; then
    echo "  installing tree-sitter-cli..."
    if command -v brew >/dev/null 2>&1; then
        brew install tree-sitter-cli
    elif command -v npm >/dev/null 2>&1; then
        npm install -g tree-sitter-cli
    elif command -v cargo >/dev/null 2>&1 && rustup default 2>/dev/null | grep -q .; then
        cargo install tree-sitter-cli
    else
        warn "install tree-sitter-cli manually (brew/npm/cargo+toolchain not found)"
    fi
    command -v tree-sitter >/dev/null 2>&1 && applied "installed tree-sitter-cli"
else
    skipped "tree-sitter-cli already installed"
fi

echo "✅ Done."
