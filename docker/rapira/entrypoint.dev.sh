#!/bin/sh

set -e

su-exec www-data:www-data composer install --no-interaction

exec su-exec www-data:www-data "$@"
