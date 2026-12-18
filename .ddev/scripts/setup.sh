#!/usr/bin/env bash
# Runs in the web container after every `ddev start`: writes a DDEV-ready .env on
# first run, installs Composer dependencies if they're missing, and generates the
# app ID and security key while they're still placeholders.
set -euo pipefail
cd /var/www/html

# DDEV supplies these as container env vars (.ddev/.env.web). bootstrap.php lets
# .env override real env vars, so they must not appear in .env.
ddev_keys='CRAFT_DB_(DRIVER|SERVER|PORT|DATABASE|USER|PASSWORD)|PRIMARY_SITE_URL'

if [ ! -f .env ]; then
	# Keep the site's own settings from .env.example; drop its comments, which are written for MAMP.
	grep -E '^[A-Z0-9_]+=' .env.example \
		| grep -vE "^(${ddev_keys}|VITE_[A-Z_]+|SMTP_LOCAL_(HOST|PORT))=" > .env
	cat >> .env <<EOF

# Database credentials and PRIMARY_SITE_URL come from DDEV itself, so they're not set here.

# Vite runs plain http in the container; DDEV's router serves it over https.
VITE_HOST=${DDEV_HOSTNAME%%,*}
VITE_HOST_INTERNAL=localhost
VITE_PORT=3000
VITE_SCHEME=https

# Outgoing mail is caught by Mailpit: run \`ddev mailpit\` to read it.
SMTP_LOCAL_HOST=${MAILPIT_SMTP_HOSTNAME}
SMTP_LOCAL_PORT=${MAILPIT_SMTP_PORT}
EOF
	echo "Created .env for DDEV."
else
	clashes=$(grep -oE "^(${ddev_keys})=" .env | tr -d '=' | xargs || true)
	if [ -n "$clashes" ]; then
		echo "Warning: .env sets ${clashes}, overriding DDEV's own values. Delete those lines unless you mean it." >&2
	fi
fi

if [ ! -f vendor/autoload.php ]; then
	composer install --no-interaction
fi

if grep -qE '^CRAFT_APP_ID=(changeme)?$' .env; then
	php craft setup/app-id --interactive=0
fi
if grep -qE '^CRAFT_SECURITY_KEY=(changeme)?$' .env; then
	php craft setup/security-key --interactive=0
fi
