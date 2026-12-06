FROM nginx:1.27-alpine

LABEL org.opencontainers.image.title="diplom-app" \
      org.opencontainers.image.description="Тестовое приложение дипломного проекта: nginx со статической страницей"

# Конфигурация сервера
COPY nginx.conf /etc/nginx/conf.d/default.conf

# Шаблон страницы и скрипт подстановки версии на старте контейнера
COPY html/ /usr/share/nginx/html/
COPY 40-app-version.sh /docker-entrypoint.d/40-app-version.sh
RUN chmod +x /docker-entrypoint.d/40-app-version.sh

EXPOSE 80

HEALTHCHECK --interval=30s --timeout=3s --retries=3 \
  CMD wget -q -O /dev/null http://127.0.0.1/healthz || exit 1
