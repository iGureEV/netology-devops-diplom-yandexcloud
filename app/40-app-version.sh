#!/bin/sh
# Подставляет версию приложения (передаётся через -e APP_VERSION или из тега)
# в статическую страницу при старте контейнера.
set -e

: "${APP_VERSION:=dev}"

template="/usr/share/nginx/html/index.html.template"
target="/usr/share/nginx/html/index.html"

if [ -f "$template" ]; then
    envsubst '${APP_VERSION}' < "$template" > "$target"
    rm -f "$template"
fi
