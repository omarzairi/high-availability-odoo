# Connect Docker to Your Docker Hub Account

## One-time login (from your Rocky Linux VM)

```bash
docker login
```

- **Username:** your Docker Hub username (or email for older accounts)
- **Password:** your Docker Hub password (or Access Token recommended)

To use an **Access Token** (recommended):
1. Go to https://hub.docker.com → Account Settings → Security → New Access Token
2. Create a token with Read & Write permissions
3. Use the token as password when running `docker login`

## Verify

```bash
docker login
# Login Succeeded

docker info | grep -A2 "Username"
# Shows your username if logged in
```

## Logout (optional)

```bash
docker logout
```

Credentials are stored in `~/.docker/config.json` (root: `/root/.docker/config.json` if you run as root).
