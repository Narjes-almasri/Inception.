_This project has been created as part of the 42 curriculum by naalmasr._

# Inception

## Description

This project sets up a small web infrastructure using **Docker** and **Docker Compose**. It runs three services in isolated containers:

| Container   | Service             | Purpose                                                                              |
| ----------- | ------------------- | ------------------------------------------------------------------------------------ |
| `nginx`     | NGINX web server    | The **only** entry point — handles HTTPS (TLSv1.2/1.3) and forwards PHP to WordPress |
| `wordpress` | WordPress + PHP-FPM | Runs the WordPress application (no nginx inside)                                     |
| `mariadb`   | MariaDB database    | Stores all WordPress data (no nginx inside)                                          |

All containers share a single custom Docker network, and their data is stored in two named Docker volumes that persist across restarts.

## Project Description

The goal of this project is to deploy a complete WordPress stack with a secure and reproducible Docker-based architecture. The source tree is split by service, with each container having its own Docker build context and configuration.

- `srcs/docker-compose.yml` defines the service topology and shared network.
- `srcs/requirements/nginx/` contains the NGINX image, SSL configuration, and entrypoint script.
- `srcs/requirements/wordpress/` contains the PHP-FPM image, WordPress bootstrap logic, and WordPress configuration.
- `srcs/requirements/mariadb/` contains the MariaDB image, database initialization, and user setup logic.
- `Makefile` automates environment creation, volume setup, host resolution, container startup, and cleanup.

Main design choices:

- NGINX is the only exposed entry point and listens on HTTPS.
- WordPress runs through PHP-FPM only, without an extra web server in that container.
- MariaDB is isolated behind the private Docker network and is not exposed to the host.
- Persistent data is stored in Docker volumes mapped to host directories under `$(HOME)/data/`.

### Design Choices

#### Virtual Machines vs Docker

|           | Virtual Machine     | Docker Container           |
| --------- | ------------------- | -------------------------- |
| Isolation | Full OS isolation   | Process isolation only     |
| Boot time | Minutes             | Seconds                    |
| Size      | GBs (full OS)       | MBs (shared OS kernel)     |
| Use case  | Full OS environment | Single application/service |

Virtual machines run a complete operating system on virtualized hardware. Docker containers share the host's OS kernel and only package the application and its dependencies. Containers are lighter and faster to start, which makes them ideal for this project.

#### Secrets vs Environment Variables

|            | Secrets                            | Environment Variables        |
| ---------- | ---------------------------------- | ---------------------------- |
| Storage    | Files on disk, injected at runtime | Passed directly to container |
| Visibility | Not visible in `docker inspect`    | Visible in `docker inspect`  |
| Security   | Better — not in image layers       | Worse — can appear in logs   |
| Use case   | Passwords, API keys                | Configuration values         |

This project uses a `.env` file for environment variables (gitignored) and a `secrets/` folder (also gitignored) for sensitive credentials. The `.env` file is never committed to git.

#### Docker Network vs Host Network

|                   | Docker Network (`bridge`)                   | Host Network                          |
| ----------------- | ------------------------------------------- | ------------------------------------- |
| Isolation         | Containers are isolated from the host       | Container shares host's network stack |
| Service discovery | Containers reach each other by service name | Must use `localhost` or actual IPs    |
| Security          | Better — limited exposure to host           | Worse — full host network access      |
| Subject rule      | ✅ Required                                 | ❌ Forbidden                          |

This project uses a custom bridge network named `inception`. Containers communicate using service names (e.g. `wordpress:9000`, `mariadb:3306`). Using `network: host` is explicitly forbidden by the subject.

#### Docker Volumes vs Bind Mounts

|               | Named Docker Volume                | Bind Mount           |
| ------------- | ---------------------------------- | -------------------- |
| Managed by    | Docker                             | You (host path)      |
| Portability   | High                               | Low (hardcoded path) |
| Data location | Docker's storage area (by default) | Any host path        |
| Subject rule  | ✅ Required                        | ❌ Forbidden         |

This project uses **named volumes** (`wordpress` and `mariadb`) created with a local driver pointing to `$(HOME)/data/` on the host. This keeps the data under the current user's home directory while still using Docker-managed volumes.

---

## Instructions

### Prerequisites

- A Linux virtual machine with Docker and Docker Compose installed
- `sudo` access (needed to edit `/etc/hosts` and manage Docker)
- Your 42 login: `naalmasr`

### Setup

**1. Clone the repository and go into the project:**

```bash
git clone <your-repo-url>
cd inception
```

**2. Create and configure the `.env` file:**

First, make sure the `.env` file is properly set up:

```bash
touch srcs/.env
```

Then open it with the editor of your choice. You can use `nano`:

```bash
nano srcs/.env
```

Put the following variables inside it:

```bash
DOMAIN_NAME=naalmasr.42.fr
CERTS_KEY=/etc/ssl/private/nginx-selfsigned.key
CERTS_CRT=/etc/ssl/certs/nginx-selfsigned.crt
MYSQL_DATABASE=wordpress
MYSQL_USER=narjosa
MYSQL_PASSWORD=nars12345
MYSQL_ROOT_PASSWORD=rootpassword
WP_TITLE=Inception
WP_URL=https://naalmasr.42.fr
WP_ADMIN_USER=narjosa
WP_ADMIN_PASSWORD=nars12345
WP_ADMIN_EMAIL=admin@naalmasr.42.fr
WP_USER=nars
WP_USER_PASSWORD=nars12345
WP_USER_EMAIL=editor@naalmasr.42.fr
```

**3. Build and start the project:**

```bash
make
```

This will:

- Generate `srcs/.env` if it does not already exist
- Create the host data directories and Docker volumes
- Add `naalmasr.42.fr` to `/etc/hosts`
- Build all images and start the containers

**4. Access the site:**

Open your browser and go to:

```bash
https://naalmasr.42.fr
```

> Your browser will warn about a self-signed certificate. This is expected.

### Common Commands

```bash
make          # Start everything
make down     # Stop containers (data is preserved)
make clean    # Stop containers and remove data/volumes
make fclean   # Clean everything and remove images
make re       # Full reset and restart
```

---

## Resources

### Documentation

- [Docker official docs](https://docs.docker.com/) — reference for all Docker commands and concepts
- [Docker Compose docs](https://docs.docker.com/compose/) — how docker-compose.yml works
- [MariaDB Knowledge Base](https://mariadb.com/kb/en/) — MariaDB configuration and SQL
- [WordPress developer docs](https://developer.wordpress.org/) — WordPress internals
- [NGINX docs](https://nginx.org/en/docs/) — NGINX configuration reference
- [WP-CLI handbook](https://make.wordpress.org/cli/handbook/) — the WordPress command-line tool
- [OpenSSL man page](https://www.openssl.org/docs/manpages.html) — generating SSL certificates

### AI Usage

AI was used in this project for the following tasks:

- **Understanding Docker concepts**: Asked AI to explain the difference between Docker containers and VMs, and how Docker networking works, to better understand the architecture before writing configuration.
- **Debugging shell scripts**: Used AI to identify and fix a MariaDB startup problem caused by an incompatible persisted datadir.
- **NGINX configuration**: Asked AI to explain `fastcgi_pass` and the PHP-FPM request flow.
- **Writing MariaDB SQL**: Used AI to clarify the correct SQL syntax for `CREATE USER`, `GRANT PRIVILEGES`, and `ALTER USER` in MariaDB.
- **README review**: Used AI to check the document against the project requirements and align the instructions with the current repository layout.

All AI-generated suggestions were reviewed, tested, and understood before being included in the project.
