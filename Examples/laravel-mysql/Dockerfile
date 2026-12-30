FROM php:8.4-cli-alpine
RUN apk add --no-cache unzip && docker-php-ext-install pdo_mysql
COPY --from=composer:2 /usr/bin/composer /usr/bin/composer
RUN composer create-project --no-dev --no-interaction laravel/laravel /app "^13.0"
WORKDIR /app
COPY routes/web.php routes/web.php
COPY database/migrations/ database/migrations/
CMD ["sh", "-c", "php artisan migrate --force && exec php artisan serve --host=0.0.0.0 --port=8000 --no-reload"]
