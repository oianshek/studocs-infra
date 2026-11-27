#!/bin/sh
# Create missing env files from the templates and generate random secrets.
# Existing files are never overwritten. Mail credentials stay empty on purpose.
set -eu

root="$(cd "$(dirname "$0")/../.." && pwd)"

random() { openssl rand -hex "$1"; }

fill() { # file key value  — only fills a value that is still empty
    awk -v key="$2" -v value="$3" '$0 == key "=" { print key "=" value; next } { print }' "$1" > "$1.tmp"
    mv "$1.tmp" "$1"
}

create() { # template target
    if [ -e "$2" ]; then
        echo "keep    $2"
        return 1
    fi
    (umask 077 && cp "$1" "$2")
    chmod 600 "$2"
    echo "create  $2"
}

for name in dev prod; do
    template="$root/studocs-backend/.env.template"
    [ "$name" = prod ] && template="$root/studocs-backend/.env.prod.template"
    target="$root/studocs-backend/.env.$name"
    if create "$template" "$target"; then
        umask 077
        fill "$target" POSTGRES_PASSWORD "$(random 24)"
        fill "$target" JWT_SECRET "$(random 32)"
        fill "$target" SEED_DEAN_PASSWORD "$(random 8)"
        fill "$target" SEED_STUDENT_PASSWORD "$(random 6)"
        chmod 600 "$target"
    fi
done

create "$root/studocs-frontend/.env.template" "$root/studocs-frontend/.env.dev" || true

echo
echo "Passwords of the seeded accounts: SEED_DEAN_PASSWORD and SEED_STUDENT_PASSWORD in studocs-backend/.env.*"
echo "Mail is not configured yet: see studocs-backend/MAIL_SETUP.md"
