#!/usr/bin/env bash
# Offers to sign in to GitHub CLI when the Dev Container is created.
# The login is kept in this project's own Docker volume, not taken from the host.
# When signed in, gh is also set up as git's credential helper for GitHub, so git
# uses this login; otherwise VS Code keeps forwarding the host's credentials.
# ~/.gitconfig is recreated with the container, hence the setup on every run.
# Always exits 0: skipping or failing the login must not fail the container setup.

use_login_for_git() {
    gh auth setup-git || echo "Git setup failed. Run 'gh auth setup-git' to try again."
}

if gh auth status >/dev/null 2>&1; then
    use_login_for_git
    exit 0
fi

if [ ! -t 0 ]; then
    echo "GitHub CLI is not signed in. Run 'gh auth login' when you need it."
    exit 0
fi

read -r -p "Sign in to GitHub now? [y/N] " answer
case "$answer" in
    [yY]*)
        if gh auth login; then
            use_login_for_git
        else
            echo "Sign-in failed. Run 'gh auth login' to try again."
        fi
        ;;
    *) echo "Skipped. Run 'gh auth login' when you need it." ;;
esac
exit 0
