# nixfiles

NixOS configurations for Anubis and Rocinante. Host-specific configuration lives in `hosts/`; shared configuration lives in `modules/`.

## Usage

```bash
sudo nixos-rebuild switch --flake .#<host>
nix build .#installer-iso
```

## Dotfiles

NixOS Anywhere provisions a GitHub SSH key for the first setup. Use that key to load the private dotfiles as your normal user:

```bash
MISE_HISTORY_SYNC=manual mise bootstrap --adopt 'git@github.com:hschne/dotfiles.git?ref=main'
```

On a workstation, run `mise run ssh-setup` after bootstrap. It signs in to Proton Pass if needed, checks the agent keys, and tests GitHub access. It switches GitHub to the agent only after the checks pass. See the [dotfiles README](https://github.com/hschne/dotfiles/blob/main/README.md).

On Anubis, set `DOTFILES_BOOTSTRAP_PROFILE=server` for bootstrap. Skip `ssh-setup` and keep the provisioned GitHub key. Backups use agenix. Restore the fnox age key separately.

## Operations

- ClickStack (personal tailnet): UI at https://clickstack.hansschnedlitz.com; send OTLP/HTTP to `https://otlp.schnedlitz.family:8443` with `authorization=<key>` from **Team Settings → API Keys**. The UI login is in Proton Pass → Personal → **Anubis ClickStack**. State lives under `/var/lib/clickstack` and is not backed up; the 30-day telemetry TTL is not a disk quota.
- Host metrics: Anubis and Rocinante use `modules/host-metrics.yaml` and the agenix `clickstack-publisher-env` secret. Canterbury runs `otelcol-contrib.service` with a copy at `/etc/otelcol-contrib/collector.yaml` and its key in `/etc/otelcol-contrib/ingest.env`. Update both credential locations when rotating the ClickStack ingestion key.
- Immich: https://photos.schnedlitz.family. Manage originals through Immich, not through Syncthing or a file manager; its database tracks those files.
- PostgreSQL uses `hosts/anubis/immich/config/postgres.Dockerfile`: a current official PostgreSQL base plus matching Immich vector extensions, because Immich's bundled database image lags PostgreSQL security releases. Update the base version/digest and Compose image tag together; keep the extensions compatible. Major upgrades require a stopped-writer SQL dump/restore into a new data directory, not an image swap over the old cluster.
- The active PostgreSQL cluster is `/var/lib/immich/postgres17`. The old `/var/lib/immich/postgres` cluster is retained for cutover recovery only; rolling back NixOS to it after new writes would lose those writes. Use a verified backup for later recovery.
- Build the database image locally with `docker build -t anubis-postgres:17.11-vectorchord0.4.3 -f hosts/anubis/immich/config/postgres.Dockerfile hosts/anubis/immich/config`, then transfer it with `docker save anubis-postgres:17.11-vectorchord0.4.3 | gzip -1 | ssh anubis 'gunzip | sudo docker load'` before deploying the NixOS closure. Compose can rebuild the image from its deployed store context for recovery.
- The daily personal backup job first pauses Immich for a consistent media/SQL backup; weekly jobs copy the latest recovery point for each dataset offsite and maintain the NAS repository. Schedules and retention live in `hosts/anubis/backups/default.nix`. Do not run imports or rebuild/restart Immich during its backup. Syncthing is not a backup.
- Retention counts are not storage quotas. Budget for unique data growth, retained deleted/changed files, and pruning workspace. Hetzner's separate Storage Box snapshot plan also consumes its quota; keep it small rather than duplicating Restic's full history.
- Anubis's interface and addresses are defined in `hosts/anubis/network.nix`. Its router DHCP reservation and TCP 443 forwarding are outside Nix; preserve them when replacing or resetting the router.
- Diskstation runs DSM, outside the flake. Its recorded `syncthing.service` is installed manually as `/etc/systemd/system/anubis-syncthing.service`.

## Secret recovery

Encrypted files and recipient rules live in `hosts/anubis/secrets/`. Anubis decrypts them with its SSH host key. The independent recovery identity is in Proton Pass → Personal → **Agenix Key**; individual backup credentials are under **Anubis Backup**.

For a replacement host key, update its public recipient in `secrets.nix`, then rekey using a protected temporary copy of the recovery identity:

```bash
cd hosts/anubis/secrets
nix run ../../..#agenix -- -i /path/to/recovery-identity -r
```

Remove the exported identity after use. Keep its recovery copy independent of Anubis.

Before first activation on a replacement machine, provision its SSH host identity or generate a new one and rekey. Restore Tailscale state or authenticate the replacement node; restore Syncthing's identity before starting synchronization, or explicitly reauthorize the new device.

Immich's existing database credential and the Cloudflare DNS token are also managed by agenix. The token serves Traefik's DNS challenge and Immich's dynamic DNS. Traefik certificates live in `/var/lib/traefik`. Preserve the matching database credential when reusing a physical PostgreSQL data directory.

NAS accounts, authorized keys, and repository directories are external provisioning prerequisites. When changing a backup endpoint, verify its SSH identity and update `known_hosts` too.
