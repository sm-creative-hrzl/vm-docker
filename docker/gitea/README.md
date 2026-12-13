# Gitea

Runs Gitea with its own PostgreSQL (`db`) behind Traefik at `http://git.<BASE_DOMAIN>/`.
SSH clone port is `2222`. Deployed by `scripts/provision.sh` to `/opt/homelab/gitea` on the VM.

The web install wizard is disabled (`INSTALL_LOCK=true`) and the database is pre-configured from
`/opt/homelab/.env` (`GITEA_DB_PASSWORD`, from the org secret of the same name). There is no
default admin: create one after the first start.

## First-time setup

On the VM:

```bash
cd /opt/homelab
docker compose --env-file .env -f gitea/compose.yaml ps        # gitea + db should be Up (db healthy)

docker compose --env-file .env -f gitea/compose.yaml exec -u git gitea \
  gitea admin user create --admin \
  --username <admin> --email <admin@example.com> \
  --password '<strong password>' --must-change-password=false
```

Then:

1. Add DNS (or `/etc/hosts`) for `git.<BASE_DOMAIN>` pointing at the VM and open `http://git.<BASE_DOMAIN>/`.
2. Sign in with the admin user.
3. Add your SSH key under Settings → SSH Keys. Clone with `ssh://git@git.<BASE_DOMAIN>:2222/<user>/<repo>.git`.

## Actions runner

The `runner` service registers itself on first start using `RUNNER_TOKEN_GITEA` (org secret, passed by
the deploy workflow to `provision.sh` and written to `/opt/homelab/.env`). Get the token in Gitea:
Site Administration → Actions → Runners → Create new Runner. The registration is kept in the
`runner-data` volume, so rotating the token later only matters for a fresh volume.
Workflows use `runs-on: ubuntu-latest`. The runner mounts the Docker socket, so only run trusted repos on it.

## Optional

- Close public sign-up: add `GITEA__service__DISABLE_REGISTRATION: "true"` to the `gitea` service and re-run `docker compose up -d`.
- Single sign-on: Site Administration → Authentication Sources → add an OAuth2 source using Authentik (`auth.<BASE_DOMAIN>`) as OpenID Connect provider.
- Reset a lost password: `... exec -u git gitea gitea admin user change-password --username <admin> --password '<new>'`.

## Troubleshooting

- `gitea` restarts with a DB error: check `docker compose ... logs db gitea`. Postgres only reads `GITEA_DB_PASSWORD` when the `gitea-db` volume is first created; changing the secret later needs `ALTER USER gitea PASSWORD '...'` or removing the volume.
- A `gitea-data` volume left from a SQLite run keeps its old `app.ini` and ignores the DB env vars. Remove the volume if it holds nothing you need (`docker volume rm gitea_gitea-data`).

## Backup

Back up both volumes, `gitea-data` (repos, `app.ini`) and `gitea-db`. For the DB prefer a dump:

```bash
docker compose --env-file .env -f gitea/compose.yaml exec db pg_dump -U gitea gitea > gitea.sql
```
