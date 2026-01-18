APP=vortex-radiotower

PREFIX=/usr/local
BINDIR=$(PREFIX)/bin
SYSCONFDIR=/etc
LOGDIR=/var/log/$(APP)
DESTINATION=/var/www/current

RADIO_GROUP=radio

install:
	@echo "Ensuring group $(RADIO_GROUP) exists"
	@if ! getent group $(RADIO_GROUP) >/dev/null; then \
		echo "Creating group $(RADIO_GROUP)"; \
		addgroup $(RADIO_GROUP); \
	else \
		echo "Group $(RADIO_GROUP) already exists"; \
	fi

	@echo "Installing $(APP)"
	install -d $(BINDIR)
	install -m 755 bin/$(APP)-sync-current-and-playlist.sh $(BINDIR)/

	# logs
	install -d $(LOGDIR)
	chgrp $(RADIO_GROUP) $(LOGDIR)
	chmod 775 $(LOGDIR)

	mkdir -p $(DESTINATION)
	chgrp $(RADIO_GROUP) $(DESTINATION)
	chmod 775 $(DESTINATION)

	@echo "Install complete"


uninstall:
	rm -f $(BINDIR)/$(APP)-sync-current-and-playlist
	@echo "Uninstalled $(APP)"

user-init-config:
	@if [ -z "$(USER)" ]; then \
		echo "USER is required"; exit 1; \
	fi

	@echo "Initializing config for user $(USER)"

	@echo "Ensuring user $(USER) is in group $(RADIO_GROUP)"
	@if ! id $(USER) | grep -qw $(RADIO_GROUP); then \
		echo "Adding $(USER) to $(RADIO_GROUP) group"; \
		adduser $(USER) $(RADIO_GROUP); \
	else \
		echo "User $(USER) already in $(RADIO_GROUP)"; \
	fi

	@su - $(USER) -c 'mkdir -p $$HOME/.config/$(APP)'
	@su - $(USER) -c 'test -f $$HOME/.config/$(APP)/config || \
		cp config/defaults.config $$HOME/.config/$(APP)/config'

user-uninit-config:
	@if [ -z "$(USER)" ]; then \
		echo "USER is required"; exit 1; \
	fi
	@echo "Removing config for user $(USER)"
	@su - $(USER) -c 'rm -rf $$HOME/.config/$(APP)'



user-cron-install:
	@if [ -z "$(USER)" ]; then \
		echo "USER is required"; exit 1; \
	fi
	@su - $(USER) -c '(crontab -l 2>/dev/null; \
		echo "*/5 * * * * $(BINDIR)/$(APP)-sync-current-and-playlist.sh") | crontab -'

user-cron-uninstall:
	@if [ -z "$(USER)" ]; then \
		echo "USER is required"; exit 1; \
	fi
	@echo "Removing cron job for $(USER)"
	@su - $(USER) -c 'crontab -l 2>/dev/null | \
		grep -v "$(APP)-sync-current-and-playlist" | crontab -'

