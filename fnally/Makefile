# ============================================================
# Inception Makefile
# ============================================================
#
# QUICK START:
#   make        → generates .env, creates volumes, sets up domain, starts all containers
#   make down   → stops all containers (data is kept)
#   make clean  → stops containers and removes all volumes + data
#   make fclean → clean + removes Docker images
#   make re     → full reset and restart
#
# ============================================================

NAME    = Inception

# Automatically detect the current user — no need to edit this
LOGIN   = $(shell whoami)

SRC_DIR = ./srcs
COMPOSE_FILE = $(SRC_DIR)/docker-compose.yml
DATA_DIR = $(HOME)/data

VOL_WP  = wordpress
VOL_DB  = mariadb

# ============================================================
# Main Targets
# ============================================================

all: env volumes hosts up
	@echo ""
	@echo "$(GREEN)===================================================$(NC)"
	@echo "$(GREEN)  $(NAME) is up!"
	@echo "  Site:        https://$(LOGIN).42.fr"
	@echo "  Admin panel: https://$(LOGIN).42.fr/wp-admin"
	@echo "$(GREEN)===================================================$(NC)"
	@echo ""

# Generate .env automatically from the current login
# Only creates it if it doesn't already exist
env:
	@echo "$(YELLOW)--- Checking .env ---$(NC)"
	@if [ ! -f $(SRC_DIR)/.env ]; then \
	    echo "  Generating .env for $(LOGIN).42.fr ..."; \
	    echo "DOMAIN_NAME=$(LOGIN).42.fr" > $(SRC_DIR)/.env; \
	    echo "CERTS_KEY=/etc/ssl/private/nginx-selfsigned.key" >> $(SRC_DIR)/.env; \
	    echo "CERTS_CRT=/etc/ssl/certs/nginx-selfsigned.crt" >> $(SRC_DIR)/.env; \
	    echo "MYSQL_DATABASE=wordpress" >> $(SRC_DIR)/.env; \
	    echo "MYSQL_USER=narjosa" >> $(SRC_DIR)/.env; \
	    echo "MYSQL_PASSWORD=nars12345" >> $(SRC_DIR)/.env; \
	    echo "MYSQL_ROOT_PASSWORD=rootpassword" >> $(SRC_DIR)/.env; \
	    echo "WP_TITLE=Inception" >> $(SRC_DIR)/.env; \
	    echo "WP_URL=https://$(LOGIN).42.fr" >> $(SRC_DIR)/.env; \
		echo "WP_ADMIN_USER=narjosa" >> $(SRC_DIR)/.env; \
		echo "WP_ADMIN_PASSWORD=nars12345" >> $(SRC_DIR)/.env; \
	    echo "WP_ADMIN_EMAIL=admin@$(LOGIN).42.fr" >> $(SRC_DIR)/.env; \
		echo "WP_USER=nars" >> $(SRC_DIR)/.env; \
		echo "WP_USER_PASSWORD=nars12345" >> $(SRC_DIR)/.env; \
	    echo "WP_USER_EMAIL=editor@$(LOGIN).42.fr" >> $(SRC_DIR)/.env; \
	    echo "$(GREEN)  .env created for $(LOGIN).42.fr $(NC)"; \
	else \
	    echo "  .env already exists, skipping."; \
	fi

# Create the host directories, then create named Docker volumes
volumes:
	@echo "$(YELLOW)--- Creating data directories ---$(NC)"
	mkdir -p $(DATA_DIR)/$(VOL_WP)
	mkdir -p $(DATA_DIR)/$(VOL_DB)
	@echo "$(YELLOW)--- Creating Docker named volumes ---$(NC)"
	docker volume create \
	    --driver local \
	    --opt type=none \
	    --opt device=$(DATA_DIR)/$(VOL_WP) \
	    --opt o=bind \
	    $(VOL_WP)
	docker volume create \
	    --driver local \
	    --opt type=none \
	    --opt device=$(DATA_DIR)/$(VOL_DB) \
	    --opt o=bind \
	    $(VOL_DB)
	@echo "$(GREEN)--- Volumes created ---$(NC)"

# Add <login>.42.fr → 127.0.0.1 to /etc/hosts
hosts:
	@echo "$(YELLOW)--- Configuring /etc/hosts ---$(NC)"
	@if ! grep -qF "127.0.0.1 $(LOGIN).42.fr" /etc/hosts; then \
	    echo "  Adding $(LOGIN).42.fr to /etc/hosts..."; \
	    sudo perl -0pi -e 's/\A/127.0.0.1 $(LOGIN).42.fr\n/' /etc/hosts; \
	else \
	    echo "  $(LOGIN).42.fr already in /etc/hosts, skipping."; \
	fi
	@echo "$(GREEN)--- /etc/hosts updated ---$(NC)"

# Build and start all containers
up:
	@echo "$(YELLOW)--- Building and starting containers ---$(NC)"
	docker compose -f $(COMPOSE_FILE) up -d --build
	@echo "$(GREEN)--- Containers started ---$(NC)"

# Stop containers (data kept)
down:
	@echo "$(YELLOW)--- Stopping containers ---$(NC)"
	@docker compose -f $(COMPOSE_FILE) down
	@echo "$(GREEN)--- Containers stopped ---$(NC)"

# Remove containers, volumes, data, .env, and /etc/hosts entry
clean: down
	@echo "$(YELLOW)--- Removing Docker volumes ---$(NC)"
	-docker volume rm $(VOL_WP)
	-docker volume rm $(VOL_DB)
	@echo "$(YELLOW)--- Removing data directories ---$(NC)"
	-sudo rm -rf $(DATA_DIR)/$(VOL_WP)
	-sudo rm -rf $(DATA_DIR)/$(VOL_DB)
	@echo "$(YELLOW)--- Removing domain from /etc/hosts ---$(NC)"
	-sudo perl -0pi -e 's/^127\.0\.0\.1 $(LOGIN)\.42\.fr\n?//m' /etc/hosts
	@echo "$(YELLOW)--- Removing .env ---$(NC)"
	-rm -f $(SRC_DIR)/.env
	@echo "$(RED)--- Clean complete ---$(NC)"

# clean + remove Docker images (fixed: correct image names without :42 tag)
fclean: clean
	@echo "$(YELLOW)--- Removing Docker images ---$(NC)"
	-docker rmi -f mariadb wordpress nginx
	@echo "$(RED)--- Images removed ---$(NC)"

# Full reset
re: fclean all

.PHONY: all env volumes hosts up down clean fclean re

# ============================================================
# Colors
# ============================================================
RED    = \033[0;31m
GREEN  = \033[0;32m
YELLOW = \033[0;33m
NC     = \033[0m
