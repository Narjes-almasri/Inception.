# Developer Documentation — Inception

This guide explains how to set up the Inception project from scratch as a developer.

---

## Prerequisites

You need:

- A **Linux virtual machine** (Debian or Ubuntu recommended)
- **Docker** installed
- **Docker Compose** (v2 recommended) installed
- **sudo** access
- Your 42 login: `naalmasr`

### Install Docker on Debian/Ubuntu (if not already installed):

```bash
sudo apt update
sudo apt install -y docker.io
sudo usermod -aG docker $USER   # Add yourself to the docker group
newgrp docker                    # Apply group change without logout
```

### Install Docker Compose v2:

```bash
sudo apt install -y docker-compose-plugin
docker compose version           # Should print: Docker Compose version v2.x.x
```

---

## Setting Up the Environment from Scratch

### Step 1: Clone the repository

```bash
git clone <your-repo-url>
cd inception
```

### Step 2: Configure `srcs/.env`

This repository already provides `srcs/.env`. If you need to recreate it, edit the file directly:

```bash
nano srcs/.env
```

Key values in this project:

- `DOMAIN_NAME=naalmasr.42.fr`
- `MYSQL_DATABASE=wordpress`
- `MYSQL_USER=narjosa`
- `MYSQL_PASSWORD=nars12345`
- `MYSQL_ROOT_PASSWORD=rootpassword`
- `WP_ADMIN_USER=narjosa`
- `WP_ADMIN_PASSWORD=nars12345`
- `WP_USER=nars`
- `WP_USER_PASSWORD=nars12345`
- `WP_URL=https://naalmasr.42.fr`

The project does not use a separate secrets system. All runtime credentials are stored in `srcs/.env` and injected into the containers through Docker Compose.

### Step 3: Understand the Makefile

The `Makefile` automatically detects the current Linux user with:

```makefile
LOGIN = $(shell whoami)
```

---

## Building and Launching with Makefile and Docker Compose

### Build images and start everything:

```bash
make
```

This runs three targets in order:

1. `make volumes` — creates host directories and Docker named volumes
2. `make hosts` — adds `<login>.42.fr` to `/etc/hosts`
3. `make up` — builds Docker images and starts containers

### Under the hood — what `make up` does:

```bash
docker compose -f srcs/docker-compose.yml up -d --build
```

- `-d` → runs containers in the background (detached)
- `--build` → forces a rebuild of all images

---

## Managing Containers and Volumes

### See what is running:

```bash
docker ps
```

### Stop containers (keep data):

```bash
make down
# or directly:
docker compose -f srcs/docker-compose.yml down
```

### View container logs:

```bash
docker logs mariadb     # MariaDB startup and errors
docker logs wordpress   # WordPress / PHP-FPM logs
docker logs nginx       # NGINX access and error logs

# Follow logs in real time:
docker logs -f wordpress
```

### Open a shell inside a container:

```bash
docker exec -it mariadb bash
docker exec -it wordpress bash
docker exec -it nginx bash
```

### Connect to MariaDB from inside its container:

```bash
docker exec -it mariadb bash
# then inside the container:
mariadb -u root -p   # enter MYSQL_ROOT_PASSWORD when prompted
SHOW DATABASES;
USE wordpress;
SHOW TABLES;
```

### Rebuild a single service (after changing its Dockerfile):

```bash
docker compose -f srcs/docker-compose.yml build mariadb
docker compose -f srcs/docker-compose.yml up -d mariadb
```

---

## Where Data Is Stored and How It Persists

### Host machine locations:

```
/home/<your-login>/data/
├── wordpress/    ← WordPress PHP files and uploads
└── mariadb/      ← MariaDB database files
```

### Docker named volumes:

```bash
docker volume ls
# shows: srcs_wordpress_data and srcs_mariadb_data
```

### How volumes work in this project:

The Makefile creates named Docker volumes using the **local driver with bind** option:

```bash
docker volume create \
    --driver local \
    --opt type=none \
    --opt device=$HOME/data/wordpress \
    --opt o=bind \
    srcs_wordpress_data
```

This creates a named Docker volume (satisfying the "named volumes" requirement) that stores its data in a specific host folder (satisfying the "data in /home/login/data" requirement).

**Why this matters:** The data survives container deletion because it lives on the host filesystem. If you run `make clean`, it deletes both the Docker volume and the host directory — so your WordPress site and database are gone.

---

## Project Structure

```
inception/
├── Makefile                                ← Entry point: build, start, stop, clean
├── README.md                               ← Project overview (required)
├── USER_DOC.md                             ← End-user guide (required)
├── DEV_DOC.md                              ← Developer guide (required — this file)
├── .gitignore                              ← Ignores generated files
└── srcs/
    ├── .env                                ← Real environment variables (gitignored)
    ├── docker-compose.yml                  ← Orchestrates all 3 containers
    └── requirements/
        ├── mariadb/
        │   ├── Dockerfile                  ← Installs MariaDB
        │   ├── conf/mariadb.conf           ← MariaDB server config
        │   └── tools/setup.sh              ← Runtime: initializes DB on first start
        ├── nginx/
        │   ├── Dockerfile                  ← Installs NGINX and OpenSSL
        │   ├── conf/nginx.conf             ← NGINX site config (HTTPS only)
        │   └── tools/setup.sh              ← Runtime: generates cert, starts NGINX
        └── wordpress/
            ├── Dockerfile                  ← Installs PHP-FPM, downloads WordPress
            ├── conf/www.conf               ← PHP-FPM pool config
            └── tools/
                └── setup.sh                ← Runtime: installs WP, creates users, starts PHP-FPM
```

---

## Troubleshooting

### Problem: Containers keep restarting

```bash
docker logs <container-name>   # Check what error is happening
```

Common causes:

- MariaDB not ready when WordPress starts → normal, WordPress retries automatically
- Wrong password in `.env` → fix `.env` values
- Port 443 already in use → `sudo lsof -i :443` to find what is using it

### Problem: Browser shows "This site can't be reached"

1. Check `/etc/hosts` has your domain: `grep yourlogin /etc/hosts`
2. Check NGINX is running: `docker ps | grep nginx`
3. Check NGINX logs: `docker logs nginx`

### Problem: `make volumes` fails with "volume already exists"

The volumes already exist from a previous run. Options:

- Remove them first: `make clean`
- Or skip `make volumes` and just run `make up`

### Quick verification commands

```bash
docker ps
docker network ls | grep srcs_inception
docker volume ls | grep srcs_
curl -k https://naalmasr.42.fr
```

### Problem: WordPress shows database connection error

MariaDB might still be initializing. Wait 30 seconds and refresh. If it persists:

```bash
docker logs mariadb    # Look for errors
docker logs wordpress  # See if it's retrying
```

### Full reset (delete everything and start over):

```bash
make clean
make
```
