# Server Management Scripts

Bash scripts for monitoring and maintaining storage on Ubuntu servers running Docker.

## Scripts

### check-ubuntu-server-storage-space.sh

Reports current storage status including disk usage, Docker resources, and top space consumers. Shows color-coded status and suggests cleanup actions when needed.

```bash
./check-ubuntu-server-storage-space.sh
```

### nightly-storage-cleanup.sh

Automated cleanup script that removes unused Docker resources, old temporary files, and cache. Logs operations to `/home/cama/storage_cleanup.log`.

Run manually:
```bash
./nightly-storage-cleanup.sh
```

Setup as nightly cron job (2:00 AM):
```bash
crontab -e
# Add: 0 2 * * * /home/cama/nightly-storage-cleanup.sh
```

Cleans:
- Unused Docker images, containers, networks, volumes
- Docker build cache
- Temporary files older than 7 days
- Cache files older than 7 days

## Setup

```bash
chmod +x *.sh
```

Update paths in scripts if needed (default uses `/home/cama`).

## Note

The cleanup script uses `docker system prune -a -f` which removes all unused images. Test before using in production.
