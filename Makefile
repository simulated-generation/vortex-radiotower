###############################################################################
# Paths & constants
###############################################################################

APP_NAME := vortex-radiotower
GROUP := radio

PREFIX := /usr/local
BIN_DIR := $(PREFIX)/bin

ETC_DIR := /etc/$(APP_NAME)
VAR_LIB := /var/lib/$(APP_NAME)
VAR_LOG := /var/log/$(APP_NAME)

DATA_CURRENT := $(VAR_LIB)/current
DATA_REPLAYS := $(VAR_LIB)/replays
DATA_STATE := $(VAR_LIB)/state
CADDY_STATE := $(VAR_LIB)/caddy
CADDY_CONFIG := $(ETC_DIR)/caddy

FIFO := $(VAR_LIB)/audio.fifo

WWW_ROOT := /var/www/html/$(APP_NAME)/live
FRONTEND_DST := /var/www/html/$(APP_NAME)/app
FRONTEND_SRC := frontend


# User running make (doas preserves USER, but be explicit)
TARGET_USER ?= $(USER)

# Resolve home directory safely
TARGET_HOME := $(shell getent passwd $(TARGET_USER) | cut -d: -f6)

USER_CONF_DIR := $(TARGET_HOME)/.config/$(APP_NAME)




INSTALL_LOG := $(VAR_LOG)/install.log
DATE := $$(date -Iseconds)

###############################################################################
# Helpers
###############################################################################

define log
	echo "$(DATE) [$1] $2" | tee -a $(INSTALL_LOG)
endef

define require_user
	test -n "$(USER)" || { echo "ERROR: USER is required (USER=alice)"; exit 1; }
endef

###############################################################################
# System install
###############################################################################

install:
	echo "== Installing $(APP_NAME) (system) =="

	mkdir -p $(VAR_LOG)
	$(call log,INFO,"Starting installation")

	# Group
	if ! getent group $(GROUP) >/dev/null; then \
		$(call log,INFO,"Creating group $(GROUP)"); \
		addgroup $(GROUP); \
	else \
		$(call log,INFO,"Group $(GROUP) already exists"); \
	fi

	# Directories
	$(call log,INFO,"Creating data and web directories")
	mkdir -p \
		$(BIN_DIR) \
		$(ETC_DIR) \
		$(VAR_LIB) \
		$(VAR_LOG) \
		$(DATA_CURRENT) \
		$(DATA_REPLAYS) \
		$(DATA_STATE) \
		$(WWW_ROOT) \
		$(CADDY_CONFIG) \
		$(CADDY_STATE) \
		$(FRONTEND_DST)

	# Ownership & permissions
	$(call log,INFO,"Setting permissions group-writable")
	chown -R root:$(GROUP) $(VAR_LIB) $(VAR_LOG) $(WWW_ROOT)
	chmod -R 2775 $(VAR_LIB) $(VAR_LOG) $(WWW_ROOT)

	# FIFO
	if [ ! -p $(FIFO) ]; then \
		$(call log,INFO,"Creating FIFO $(FIFO)"); \
		mkfifo $(FIFO); \
	fi
	chown root:$(GROUP) $(FIFO)
	chmod 660 $(FIFO)

	# Binaries
	$(call log,INFO,"Installing binaries")
	install -m 755 bin/* $(BIN_DIR)/

	# Config
	if [ ! -f $(ETC_DIR)/defaults.config ]; then \
		$(call log,INFO,"Installing default config"); \
		install -m 640 config/defaults.config $(ETC_DIR)/; \
	fi

	# Frontend
	$(call log,INFO,"Installing frontend")
	rm -rf $(FRONTEND_DST)
	cp -r $(FRONTEND_SRC) $(FRONTEND_DST)
	chown -R root:$(GROUP) $(FRONTEND_DST)
	chmod -R 2755 $(FRONTEND_DST)

        # Caddy
	$(call log,INFO,"Installing Caddy config")
	rm -f $(CADDY_CONFIG)/Caddyfile
	cp -r ./caddy/Caddyfile $(CADDY_CONFIG)
	mkdir -p $(CADDY_CONFIG_AND_STATE)/data
	mkdir -p $(CADDY_CONFIG_AND_STATE)/config

	echo
	echo "INSTALL COMPLETE"
	echo "→ Next: doas make user-init-config USER=<you>"
	echo

###############################################################################
# User init
###############################################################################

guard-user-home:
	@if [ -z "$(TARGET_HOME)" ]; then \
		echo "ERROR: Could not resolve home directory for user '$(TARGET_USER)'"; \
		echo "Make sure the user exists (getent passwd $(TARGET_USER))"; \
		exit 1; \
	fi

user-init-config: guard-user-home
	$(call require_user)

	$(call log,INFO,"Initializing user $(USER) $(HOME_DIR) $(CONF_DIR)")
	addgroup $(USER) $(GROUP) || true

	echo
	echo "IMPORTANT:"
	echo "User $(USER) was added to group '$(GROUP)'."
	echo "You MUST log out and log back in for this to take effect."
	echo

###############################################################################
# User config dir
###############################################################################
	@echo "==> Initialising user config for $(TARGET_USER)"
	@echo "    Home directory : $(TARGET_HOME)"
	@echo "    Config dir     : $(USER_CONF_DIR)"

	@mkdir -p $(USER_CONF_DIR)

	@if [ ! -f "$(USER_CONF_DIR)/config" ]; then \
		echo "==> Installing default user config"; \
		cp config/defaults.config "$(USER_CONF_DIR)/config"; \
	else \
		echo "==> User config already exists, not overwriting"; \
	fi

	@chown -R $(TARGET_USER):$(GROUP) "$(USER_CONF_DIR)"

	@echo
	@echo "User configuration ready."
	@echo "Edit the following file to customise behaviour:"
	@echo "  $(USER_CONF_DIR)/config"


###############################################################################
# OpenRC install (separate)
###############################################################################

install-openrc:
	echo "== Installing OpenRC services =="
	install -m 755 services/vortex-radiotower-* /etc/init.d/
	rc-update add vortex-radiotower-fifo default
	rc-update add vortex-radiotower-ffmpeg default
	rc-update add vortex-radiotower-feeder default
	echo "Services installed but NOT started."

###############################################################################
# Uninstall
###############################################################################

uninstall:
	echo "== Uninstalling $(APP_NAME) =="
	rm -f $(BIN_DIR)/vortex-radiotower-*
	rm -f /etc/init.d/vortex-radiotower-*
	echo "Data directories preserved:"
	echo "  $(VAR_LIB)"
	echo "  $(WWW_ROOT)"


###############################################################################
# Deinit user config
###############################################################################

user-deinit-config: guard-user-home
	@echo "==> Removing user config for $(TARGET_USER)"
	@echo "    Path: $(USER_CONF_DIR)"

	@rm -rf "$(USER_CONF_DIR)"

	@echo "User configuration removed."

