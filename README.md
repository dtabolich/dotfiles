# dotfiles

Watch the walkthrough: <https://youtu.be/5N-okeDdIuI>

My personal Mac setup, managed with nix-darwin and home-manager.
One repo, one command, and a fresh Mac ends up configured the same way every time.

## Contributing / Using This Repo

These are my personal dotfiles, shared publicly so people can read them, learn from them, and fork them freely.
Feature requests and pull requests are not accepted here, and PRs are auto-closed.
If you find a bug, please open a GitHub Issue using the bug report template.

## What you get

Running the switch builds:

- System settings (dark mode, key repeat, dock, Finder, trackpad)
- Nix user packages for everyday and cloud/k8s CLIs (ripgrep, fd, fzf, bat, gh, kubectl, helm, aws/azure/gcloud CLIs, and more)
- Python from Nix (`python313` plus the mkdocs toolchain and `pipx`), so it never links a Homebrew library that `zap` can delete
- mise for Node (global default in `home/.config/mise/config.toml`; per-project Node/Python overrides via `.mise.toml`)
- Minimal Homebrew: Colima/Docker CLI stack, `herdr`, the `leaf` markdown viewer, and GUI/darwin casks (WezTerm, .NET SDK, etc.)
- PowerShell via Nix (`pwsh`); the Homebrew powershell cask currently breaks `brew bundle`
- Shell (home-manager zsh, aliases, starship, direnv, zoxide) - not Oh My Zsh
- Editor (Neovim config with the rose-pine moon theme)
- Terminal (WezTerm config with the rose-pine moon theme and dimmed unfocused windows)
- Agent configs (Claude, Codex, opencode, and `~/AGENTS.md` all share one `home/AGENTS.md`)
- Optional Pi theme and local extensions, generic UI settings and model overrides, plus pinned third-party Pi packages

## Prerequisites

- Apple Silicon Mac, by default.
- Intel Mac: change one line.
  In `configuration.nix`, set `nixpkgs.hostPlatform = "x86_64-darwin";` (the comment right there tells you the same thing).

## Fresh-machine setup

On a brand new Mac, from a bare clone of this repo:

```sh
git clone https://github.com/dtabolich/dotfiles.git
cd dotfiles
```

Before you run it: review "Make it yours" below.
Change the host label or CPU architecture if needed, and read the Homebrew cleanup warning.
`bootstrap.sh` applies the config to your machine, so do this first.

```sh
./bootstrap.sh
```

`bootstrap.sh` does four things, in order:

1. Installs Determinate Nix, if it isn't already installed.
2. Symlinks this repo to `~/.dotfiles`.
   This has to happen before the first build, because `home.nix` points at config files through `~/.dotfiles`.
3. Checks the `user` configured in `flake.nix` against your actual macOS username, and offers to fix it for you if they differ.
4. Runs the first `darwin-rebuild switch`.
   It fetches the `darwin-rebuild` tool from the nix-darwin 26.05 release branch, then applies this repo's locked flake config.

After that, `darwin-rebuild` exists and you're on the normal workflow below.

### Validate without applying

Once Nix is installed (`bootstrap.sh` step 1 handles that), you can check that the config builds without touching your system - handy when you have edited something:

```sh
nix flake check --no-build
nix build .#darwinConfigurations.mac.system --dry-run
```

If you renamed the host label in "Make it yours", substitute your label for `mac` in these commands.

## Daily use

Edit the config files in place, then apply:

```sh
./rebuild.sh
```

That's it.
No separate build-and-copy step.

## Make it yours

This repo is mine.
If you clone it, review these before you run `bootstrap.sh`:

- **Username**: run `./bootstrap.sh` (it detects your macOS username and offers to set it) OR change the single `user = "dtabolich"` line in `flake.nix`.
  Everything else (`configuration.nix`, `home.nix`, home directory paths) is threaded from that one variable.
- **Host label** `"mac"`, in three places: `flake.nix` (the `darwinConfigurations."mac"` name), `rebuild.sh:5` (the `#mac` at the end of the flake reference), and `bootstrap.sh`'s first-switch command (also `#mac`).
  All three have to match.
- **CPU architecture**, `hostPlatform` in `configuration.nix` (see Prerequisites above).

**Git identity:** this config deliberately does not set your git name or email.
Git will stop your first commit and tell you to set them (`git config --global user.name "Your Name"` and `git config --global user.email you@example.com`).
If you'd rather manage that declaratively, add this back to `home.nix` with your own identity:

```nix
programs.git = {
  enable = true;
  settings.user = {
    name = "Your Name";
    email = "you@example.com";
  };
};
```

**Homebrew cleanup warning:** `configuration.nix` sets `homebrew.onActivation.cleanup = "zap"`.
Brew is intentionally minimal here - CLIs and Python come from Nix, Node comes from mise.
Every switch removes any Homebrew package or cask that isn't listed in `brews` / `casks`.
Read those lists before the first `bootstrap.sh` or `rebuild.sh`, and add anything you still need via brew.

**About `herdr`:** it's in the `brews` list.
It's a real public Homebrew formula (`brew info herdr` finds it in homebrew-core, no tap needed), so it will install fine.
If you don't use it, just remove it from `brews` in your copy.

**After the first switch (mise / npm):** Nix does not install Node itself - mise does.

```sh
mise install
# optional: reinstall platform npm globals under mise's Node
npm install -g wrangler @hubspot/cli azurite azure-functions-core-tools
```

Legacy `~/.nvm` and `~/.oh-my-zsh` are gone; Node/tooling is mise, shell is home-manager.

If Homebrew leaves a few root-owned kegs behind after zap (for example `certbot` or `python@3.12`),
remove them once with:

```sh
sudo rm -rf /opt/homebrew/Cellar/certbot /opt/homebrew/Cellar/python@3.12
brew autoremove
```

`pip install` does the same outside the keg, where zap cannot see it: console scripts land as real files in `/opt/homebrew/bin` and packages in `/opt/homebrew/lib/python3.x`.
Both keep hard references to the interpreter that just vanished, so the command fails with `bad interpreter` or a missing `libintl.8.dylib`.
That is why no Python lives in Homebrew here. To find leftovers after a zap:

```sh
grep -l '^#!/opt/homebrew/opt/python' /opt/homebrew/bin/*
```

**Heads-up:**

- `home/AGENTS.md` is my personal agent policy, and `home.nix` installs it for Claude, Codex, and opencode.
  If you clone this repo, you'd silently inherit my agent instructions - edit or delete `home/AGENTS.md` if you don't want that.
- The `cc` and `co` shell aliases in `home.nix` are high-agency shortcuts: `claude --dangerously-skip-permissions` and `codex --full-auto`.
  They're convenient for me, but know what they do before you use them.

## Repo tour

- `flake.nix` - the entry point.
  Wires up nixpkgs, nix-darwin, home-manager, and nix-homebrew, and declares the `mac` machine.
- `configuration.nix` - system-level config: macOS defaults, Homebrew.
- `home.nix` - user-level config: shell, Nix packages, mise, prompt, and the symlinks described below.
- `rebuild.sh` - re-applies the config after the first switch.
  Run this every time you make a change.
- `home/` - the actual config files that get symlinked into place; the sections below explain the shared symlink model and Pi's narrower selective setup.

## How the symlinks work

The files under `home/` are the real files - editing them here is editing your live config, no rebuild needed to see the change in your editor.
`home.nix` uses `mkOutOfStoreSymlink` to point paths like `~/.config/nvim` straight at `home/.config/nvim` in this repo, so the two never drift out of sync.
You only run `./rebuild.sh` when you change something that isn't just a symlinked file, like a package list or a system default.

## Optional Pi configuration

Pi is an opt-in CLI, not a dependency this repository vendors. Install it from its owner with the [official Pi instructions](https://pi.dev), for example:

```sh
npm install -g --ignore-scripts @earendil-works/pi-coding-agent
```

[Pi Launcher](https://github.com/kunchenguid/homebrew-tap) is also optional and installed from its owner, not declared by this config:

```sh
brew install --cask kunchenguid/tap/pi-launcher
```

Home Manager owns exactly two repository-authored Pi directories: `~/.pi/agent/themes` and `~/.pi/agent/extensions`. It also links `models.json` and `settings.json` as individual files. The local extension directory is for public, repository-authored extensions only - third-party package code never belongs there. Run `/reload` after editing a local extension or other Pi resources. The terminal-title extension shows a spinner while Pi is working, then a completion mark with the session name or current directory. The `rose-pine-moon` theme was authored clean-room from the public [Rosé Pine Moon palette](https://rosepinetheme.com/palette) and Pi's [public theme schema](https://raw.githubusercontent.com/earendil-works/pi/main/packages/coding-agent/src/modes/interactive/theme/theme-schema.json), not from a private or live theme file.

### Pi Calm

`home/.pi/agent/extensions/calm` is a standalone local Pi extension. Home Manager's existing global extensions-directory link makes Pi auto-load it without another declaration. `/calm` toggles a conversation-only presentation mode and is off by default. Its choice is stored locally in `~/.pi/agent/calm` (or the directory selected by `PI_CODING_AGENT_DIR`), not in this repository or Home Manager. Adapted from Firstmate under the bundled MIT license, Calm imports no Firstmate modules and has no Firstmate runtime dependency.

When enabled, Calm hides collapsed thinking and the call/result shells for Pi's seven built-in tools (`read`, `bash`, `edit`, `write`, `grep`, `find`, and `ls`) without leaving blank transcript rows. During an active run it replaces Pi's working row with a two-line animated blue-water, yellow-boat widget. `/calm` restores Pi's stock rendering and preserves the existing Ctrl+O tool-expansion choice.

Calm never changes prompts, tool execution, model context, session data, or ordering. `/share` and `/export` use the complete stock transcript. Generic custom tools, images, and unsupported Pi transcript classes deliberately remain visible because Pi has no safe general-purpose transcript filter. If a future Pi release no longer exports the exact collapsed-thinking rendering seam, Calm logs one diagnostic and leaves only that adapter disabled; all other behavior remains available.

Pi's linked global `settings.json` uses exact npm versions and commit pins. Pi does not move these pins during package updates. A deliberate update requires a source review and an explicit pin change. Global declarations install missing pinned packages automatically at startup. Pi keeps downloaded npm and git package trees in its unmanaged `~/.pi/agent/npm` and `~/.pi/agent/git` directories, outside Home Manager and Git tracking.

The agent workflow additions are:

- `git:github.com/obra/superpowers` - design, TDD, systematic debugging, review, and verification skills. Its Pi extension loads the bootstrap after startup and compaction.
- `npm:pi-subagents` - focused scout, reviewer, worker, oracle, and research agents, including bounded background execution and Herdr integration.
- `worktrunk` - parallel-agent worktrees, shell switching, merge automation, and shared build caches. Home Manager installs its zsh integration through `wt config shell init zsh`.
- `openspec` - per-repository durable specifications for substantial changes. Initialize it only in repositories that opt in:

```bash
openspec init --tools pi,kimi
```

OpenSpec owns requirements and task artifacts when enabled. Superpowers continues to provide TDD, debugging, and verification, so the two do not create competing plans. OpenSpec telemetry is disabled with `OPENSPEC_TELEMETRY=0` in `home.nix`.

All third-party packages execute with your full user permissions and require the same review as other executable code. The OpenAI server-compaction package is experimental and sends relevant compaction data to OpenAI when used with compatible OpenAI models.

One installed package is patched in place. `pi-background-tasks` moves its fallback from `Ctrl+Alt+C` to `Ctrl+Alt+N`, while powerline's copy-editor action uses `Ctrl+Alt+E`. The edit lives in Pi's unmanaged npm tree, so an update or reinstall can revert it. Run `pi-extension-patches` after changing any pinned package version. The script reapplies the patch, verifies shortcut ownership, checks powerline bindings, and reports drift.

Home Manager deliberately does not manage `~/.pi/agent` itself, or Pi authentication, sessions, trust decisions, caches, npm/git package trees, or any other runtime state. The model overrides contain no credentials and only take effect after you authenticate Pi yourself.

## Notes

The first time you launch `nvim`, it bootstraps [lazy.nvim](https://github.com/folke/lazy.nvim) by cloning plugins from GitHub.
That needs network access once; after that it's offline.
Neovim and WezTerm both use the rose-pine moon theme.
Neovim keeps italics off and uses a transparent background on macOS, Windows, and WSL so it matches the terminal setup.

## License

This repo is licensed under MIT No Attribution.
See `LICENSE`.
