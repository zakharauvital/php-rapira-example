ARG PHP_IMAGE=php:8.5.13-cli-alpine3.24
ARG RUST_IMAGE=rust:1.100.0-alpine3.24
ARG COMPOSER_IMAGE=composer:2.11.3


FROM ${RUST_IMAGE} AS rust
FROM ${COMPOSER_IMAGE} AS composer


### php-embed-builder
FROM ${PHP_IMAGE} AS php-embed-builder

RUN apk add --no-cache ${PHPIZE_DEPS} \
    argon2-dev \
    coreutils \
    curl-dev \
    gnu-libiconv-dev \
    libsodium-dev \
    libxml2-dev \
    linux-headers \
    oniguruma-dev \
    openssl-dev \
    readline-dev \
    sqlite-dev

WORKDIR /usr/src/php

RUN docker-php-source extract \
    && CFLAGS="$PHP_CFLAGS" CPPFLAGS="$PHP_CPPFLAGS" LDFLAGS="$PHP_LDFLAGS" ./configure \
        --build="$(gcc -dumpmachine)" \
        --sysconfdir=/usr/local/etc \
        --with-config-file-path=/usr/local/etc/php \
        --with-config-file-scan-dir=/usr/local/etc/php/conf.d \
        --enable-option-checking=fatal \
        --with-mhash \
        --with-pic \
        --enable-mbstring \
        --enable-mysqlnd \
        --with-password-argon2 \
        --with-sodium=shared \
        --with-pdo-sqlite=/usr \
        --with-sqlite3=/usr \
        --with-curl \
        --with-iconv=/usr \
        --with-openssl \
        --with-readline \
        --with-zlib \
        --enable-embed=shared \
        --disable-cgi \
        --disable-phpdbg \
    && make -j"$(nproc)" \
    && install -m 0755 libs/libphp.so /usr/local/lib/libphp.so
### php-embed-builder end


### rapira-builder
FROM php-embed-builder AS rapira-builder

ARG RAPIRA_VERSION=0.9.2

COPY --from=rust /usr/local/rustup /usr/local/rustup
COPY --from=rust /usr/local/cargo /usr/local/cargo

ENV RUSTUP_HOME=/usr/local/rustup \
    CARGO_HOME=/usr/local/cargo \
    RUSTUP_TOOLCHAIN=1.100.0 \
    PATH=/usr/local/cargo/bin:$PATH \
    RUSTFLAGS="--cfg tokio_unstable -C target-feature=-crt-static -C link-arg=-Wl,-rpath,/usr/local/lib"

RUN apk add --no-cache clang-dev musl-dev gcc

ADD --checksum=sha256:cc5b32fbe0edd11f899bbed18d3980b3a184033469bb0cdfbdce94f6c0ed7cce \
    https://github.com/rapira-rs/rapira/archive/refs/tags/v${RAPIRA_VERSION}.tar.gz /tmp/rapira.tar.gz

WORKDIR /src

RUN tar -xzf /tmp/rapira.tar.gz --strip-components=1

RUN --mount=type=cache,target=/usr/local/cargo/registry,sharing=locked \
    --mount=type=cache,target=/src/target,sharing=locked \
    cargo build --release --locked --bin rapira \
    && cp target/release/rapira /usr/local/bin/rapira \
    && ldd /usr/local/bin/rapira | grep -q '/usr/local/lib/libphp.so'
### rapira-builder end


### base
FROM ${PHP_IMAGE} AS base

ENV TZ=Europe/Minsk

RUN apk add --no-cache tzdata libgcc \
    && echo "date.timezone=${TZ}" > "${PHP_INI_DIR}/conf.d/date-time-zone.ini" \
    && mv "${PHP_INI_DIR}/php.ini-production" "${PHP_INI_DIR}/php.ini"

COPY --from=php-embed-builder /usr/local/lib/libphp.so /usr/local/lib/libphp.so
COPY --from=rapira-builder /usr/local/bin/rapira /usr/local/bin/rapira
COPY --from=composer /usr/bin/composer /usr/local/bin/composer

ENV COMPOSER_ALLOW_SUPERUSER=1

WORKDIR /var/www/html/app

COPY docker/rapira/config/rapira.toml /var/www/html/rapira.toml

EXPOSE 8000
### base end


### prod
FROM base AS prod

ENV APP_ENV=prod

COPY --chown=www-data:www-data app /var/www/html/app/

RUN composer install --no-cache --no-dev --optimize-autoloader --classmap-authoritative

USER www-data

CMD ["rapira", "serve", "/var/www/html/rapira.toml"]
### prod end


### dev
FROM base AS dev

ENV APP_ENV=dev

ARG UID=1000
ARG GID=1000

RUN apk add --no-cache shadow su-exec \
    && usermod -o -u ${UID} www-data \
    && groupmod -o -g ${GID} www-data \
    && apk del shadow

COPY docker/rapira/entrypoint.dev.sh /entrypoint.dev.sh

RUN chmod +x /entrypoint.dev.sh

ENTRYPOINT ["/entrypoint.dev.sh"]
CMD ["rapira", "serve", "/var/www/html/rapira.toml"]
### dev end
