FROM wordpress:7-php8.5-fpm-alpine
ARG WORDPRESS_VERSION="7.1.5"
ARG WP_LOCALE="en_US"
# Minimum PHP patch level: 8.5.14 fixes the PHP security release of 2026-12-17 (NCSC-2026-0588).
ARG PHP_MIN_VERSION="8.5.14"
ENV WP_PATH="/var/www/html"
RUN php -r 'if (version_compare(PHP_VERSION, getenv("PHP_MIN_VERSION"), "<")) { fwrite(STDERR, "PHP ".PHP_VERSION." < ".getenv("PHP_MIN_VERSION").PHP_EOL); exit(1); }' \
	&& apk update && apk add --no-cache mariadb-client autoconf automake build-base pkgconfig libmemcached-dev zlib-dev \
	&& yes '' | pecl install -f memcached \
	&& docker-php-ext-enable memcached \
	&& apk del autoconf automake build-base pkgconfig \
	&& apk upgrade --no-cache --available \
	&& apk cache clean \
	&& rm -rf /var/cache/apk/* \
	&& rm -rf /etc/apache2 \
	&& unset APACHE_CONFDIR \
	&& unset APACHE_ENVVARS
LABEL org.opencontainers.image.title="wordpress-alpine" \
      org.opencontainers.image.description="Custom wordpress 7.1.5 image with php 8.5, nginx,  memcached"
USER 82:82
