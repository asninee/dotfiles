# dotfiles

where I store all my dotfiles :)

## setup

For Copilot Astra, select the [Pi profile](pi/README.md) **before** the general link step. The original OpenCode Go configuration remains the default for a fresh general setup.

```sh
./link.sh                              # symlink configs into place
brew bundle --file=~/Brewfile          # install packages and apps
mise install                           # install runtimes
```

The live configs are symlinks into this repo, so edits made anywhere show up in `git status` here.
