# nixfiles

## Git workflow

Work directly on `main`. Commit and push approved changes to `origin/main`, and leave the checkout clean. Keep `main` as the only local and remote branch; do not create feature branches or linked worktrees.

## Deployment

Follow the nixfiles skill's build-and-deploy procedure: build locally and deploy the closure over SSH by default.

For local activation `nixos-rebuild <action> --flake .#rocinante --elevate run0` when `sudo` requires a password.

## Comments

Keep comments to one line explaining intent.
