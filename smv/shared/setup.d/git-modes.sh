# git here is /opt/smv/bin/git, which gives the Mac's copy of a script its executable bit
# after git writes it (bin/git-fix-modes says why). Then repair what this repo's worktrees
# already hold. Runs at every Claude start.
mkdir -p "$HOME/.local/bin"
ln -sfn /opt/smv/bin/git "$HOME/.local/bin/git"
ln -sfn /opt/smv/bin/git-fix-modes "$HOME/.local/bin/git-fix-modes"
/opt/smv/bin/git-fix-modes --all || true
