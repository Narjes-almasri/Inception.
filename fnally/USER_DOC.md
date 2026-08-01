# User Documentation — Inception

This guide explains how an end user or administrator interacts with the Inception stack.

---

## What Services Are Provided?

This project runs three services:

| Service | What it does |
|---------|-------------|
| **WordPress** | The website itself. It lets you create posts, manage pages, and use the administration panel. |
| **MariaDB** | The database that stores WordPress content, users, and settings. |
| **NGINX** | The web server that exposes the site on HTTPS and forwards PHP requests to WordPress. |

---

## Starting and Stopping the Project

### Start everything (first time or after a clean):
```bash
make
```

### Stop all containers (your data is preserved):
```bash
make down
```

### Start again after stopping:
```bash
make up
```

### Full restart (stop + start):
```bash
make re
```

### Stop and delete all data (WARNING: this erases your WordPress site):
```bash
make clean
```

---

## Accessing the Website

After running `make`, open your web browser and go to:

```
https://<your-login>.42.fr
```

For example, if your login is `jdoe`:
```
https://jdoe.42.fr
```

> **Browser security warning:** Your browser will show a warning because the SSL certificate is self-signed (not from a trusted authority). This is normal for a local development setup. Click **Advanced** → **Accept the Risk and Continue** (Firefox) or **Advanced** → **Proceed** (Chrome).

### WordPress Admin Panel

To manage your WordPress site (posts, users, settings, plugins):

```
https://<your-login>.42.fr/wp-admin
```

Log in with the admin credentials from your `srcs/.env` file:
- **Username**: value of `WP_ADMIN_USER`
- **Password**: value of `WP_ADMIN_PASSWORD`

---

## Locating and Managing Credentials

All credentials are stored in `srcs/.env`.

### `srcs/.env` — the main credentials file

This file is on your local machine only. Open it with any text editor:

```bash
nano srcs/.env
```

It contains:
- MariaDB database name, user, and passwords
- WordPress admin username, password, and email
- WordPress second user username, password, and email
- Your domain name

Current values in this repository:

- Database user: `narjosa`
- Database password: `nars12345`
- WordPress admin user: `narjosa`
- WordPress admin password: `nars12345`
- WordPress second user: `nars`
- WordPress second user password: `nars12345`

---

## Checking That Services Are Running

### Check all containers are running:
```bash
docker ps
```
You should see three containers: `nginx`, `wordpress`, `mariadb` — all with status `Up`.

### Check that the website loads:
```bash
curl -k https://<your-login>.42.fr
```
You should see HTML output (WordPress homepage).

### Check that HTTPS is using TLSv1.2 or TLSv1.3:
```bash
openssl s_client -connect <your-login>.42.fr:443 2>/dev/null | grep "Protocol"
```
Expected output: `Protocol : TLSv1.3`

### Check volumes exist:
```bash
docker volume ls
```
You should see `srcs_wordpress_data` and `srcs_mariadb_data` in the list.

### Check the Docker network:
```bash
docker network ls | grep inception
```
You should see `srcs_inception`.

### View container logs (useful for troubleshooting):
```bash
docker logs nginx       # NGINX logs
docker logs wordpress   # WordPress/PHP logs
docker logs mariadb     # MariaDB logs
```

---

## Verifying the Two WordPress Users

The subject requires two WordPress users: one administrator and one regular user.

1. Go to `https://naalmasr.42.fr/wp-admin`
2. Log in as `narjosa`
3. Open **Users** in the left menu
4. You should see two users:
   - `narjosa` — role **Administrator**
   - `nars` — role **Author**
