FROM wordpress:php8.4-fpm AS php

# Run PHP as the host user so files WordPress writes (uploads, plugins) stay
# editable on the host. -o: macOS hands us gid 20, which Debian already uses.
ARG HOST_UID=1000
ARG HOST_GID=1000
RUN groupmod -o -g "${HOST_GID}" www-data \
 && usermod -o -u "${HOST_UID}" -g "${HOST_GID}" www-data

RUN apt-get update \
 && apt-get install -y --no-install-recommends mariadb-client less \
 && rm -rf /var/lib/apt/lists/*

ARG WP_CLI_VERSION=2.12.0
ADD --chmod=755 https://github.com/wp-cli/wp-cli/releases/download/v${WP_CLI_VERSION}/wp-cli-${WP_CLI_VERSION}.phar /usr/local/bin/wp
ENV WP_CLI_CACHE_DIR=/tmp/wp-cli-cache

COPY php.ini /usr/local/etc/php/conf.d/zz-local.ini

# The stock entrypoint copies WordPress into /var/www/html on start. We mount
# the repo there and keep WordPress in public/, managed by WP-CLI instead.
ENTRYPOINT ["docker-php-entrypoint"]
CMD ["php-fpm"]


FROM php AS php-xdebug

RUN pecl install xdebug \
 && docker-php-ext-enable xdebug
COPY xdebug.ini /usr/local/etc/php/conf.d/zz-xdebug.ini
