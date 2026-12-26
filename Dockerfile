# jwgrootjen.com booking image.
# The published Easy!Appointments (GPLv3) release with the jwgrootjen.com theme
# and form customizations layered on top. Source: this repository.
#
# Built on the official PHP image rather than alextselegidis/easyappointments,
# whose release image trails PHP security releases (1.6.1 still ships PHP 8.2.30,
# without the fix for CVE-2026-109618 and CVE-2026-109619) and enables xdebug.
# Upstream develops against PHP 8.5. To take a PHP security release:
#   docker pull php:8.5-apache
#   docker build -t jwg-easyappointments:local .
#   docker compose -f ../docker-compose.yml up -d app
FROM php:8.5-apache

# Raising EA_VERSION needs the matching release zip checksum, and the customized
# files below re-merged against that release.
ARG EA_VERSION=1.6.1
ARG EA_SHA256=1671014c371519fa26e0a0a0dbdaa31047f5dda3156329faaea0662f095042f2
ARG PHP_EXTENSION_INSTALLER=2.12.3

# Defaults the entrypoint writes into config.php and email.php; app.env overrides
# them. The Google values must stay set, since the entrypoint writes them unquoted.
ENV BASE_URL=http://localhost \
    LANGUAGE=english \
    DEBUG_MODE=FALSE \
    DB_HOST=db \
    DB_NAME=easyappointments \
    DB_USERNAME=root \
    DB_PASSWORD=secret \
    GOOGLE_SYNC_FEATURE=FALSE \
    GOOGLE_CLIENT_ID= \
    GOOGLE_CLIENT_SECRET= \
    MAIL_PROTOCOL=mail \
    MAIL_SMTP_DEBUG=0 \
    MAIL_SMTP_AUTH=0 \
    MAIL_SMTP_HOST= \
    MAIL_SMTP_USER= \
    MAIL_SMTP_PASS= \
    MAIL_SMTP_CRYPTO=tls \
    MAIL_SMTP_PORT=587 \
    MAIL_FROM_ADDRESS= \
    MAIL_FROM_NAME= \
    MAIL_REPLY_TO_ADDRESS=

WORKDIR /var/www/html

# The extensions the application and its libraries use: gd for the captcha image,
# intl, ldap for the LDAP sign-in settings, mysqli as the database driver, and the
# rest as upstream ships them. Upstream's xdebug, odbc, imap, mcrypt, redis,
# event, inotify and csv are left out: nothing here uses them.
RUN curl -fsSL -o /usr/local/bin/install-php-extensions \
        https://github.com/mlocati/docker-php-extension-installer/releases/download/${PHP_EXTENSION_INSTALLER}/install-php-extensions \
    && chmod +x /usr/local/bin/install-php-extensions \
    && install-php-extensions gd intl ldap mysqli pdo_mysql zip exif gettext bcmath \
    && apt-get update \
    && apt-get install -y --no-install-recommends unzip \
    && curl -fsSL -o /tmp/ea.zip \
        https://github.com/alextselegidis/easyappointments/releases/download/${EA_VERSION}/easyappointments-${EA_VERSION}.zip \
    && echo "${EA_SHA256}  /tmp/ea.zip" | sha256sum -c - \
    && unzip -q /tmp/ea.zip -d /var/www/html \
    && apt-get purge -y unzip \
    && apt-get autoremove -y \
    && rm -rf /var/lib/apt/lists/* /tmp/* /usr/local/bin/install-php-extensions \
    && chown -R www-data:www-data /var/www/html

COPY deploy/image/php.ini /usr/local/etc/php/conf.d/99-jwg.ini
COPY deploy/image/docker-entrypoint.sh /usr/local/bin/docker-entrypoint.sh
ENTRYPOINT ["docker-entrypoint.sh"]

# Theme + behaviour. asset_url() resolves to the .min variants in production.
COPY assets/fonts/inter-latin-var.woff2 /var/www/html/assets/fonts/inter-latin-var.woff2
COPY assets/img/jwg-favicon-32.png   /var/www/html/assets/img/jwg-favicon-32.png
COPY assets/img/jwg-favicon-180.png  /var/www/html/assets/img/jwg-favicon-180.png
COPY assets/img/jwg-favicon-512.png  /var/www/html/assets/img/jwg-favicon-512.png
COPY assets/img/jwg-social-card.jpg  /var/www/html/assets/img/jwg-social-card.jpg
COPY assets/img/jwg-booking-logo.svg /var/www/html/assets/img/jwg-booking-logo.svg
COPY assets/css/jwg-booking.css      /var/www/html/assets/css/jwg-booking.css
COPY assets/css/jwg-booking.min.css  /var/www/html/assets/css/jwg-booking.min.css
COPY assets/js/jwg-booking.js        /var/www/html/assets/js/jwg-booking.js
COPY assets/js/jwg-booking.min.js    /var/www/html/assets/js/jwg-booking.min.js

# Customized views (theme include, footer, labels).
COPY application/views/layouts/booking_layout.php       /var/www/html/application/views/layouts/booking_layout.php
COPY application/views/components/booking_footer.php    /var/www/html/application/views/components/booking_footer.php
COPY application/views/components/booking_info_step.php /var/www/html/application/views/components/booking_info_step.php
COPY application/controllers/Captcha.php                 /var/www/html/application/controllers/Captcha.php
COPY application/views/components/booking_final_step.php /var/www/html/application/views/components/booking_final_step.php

# Service-aware blocked periods: a blocked period named "online only ..." blocks
# only the in-person services; online services stay bookable during it.
COPY application/libraries/Availability.php       /var/www/html/application/libraries/Availability.php
COPY application/models/Blocked_periods_model.php /var/www/html/application/models/Blocked_periods_model.php

# The mirror sync writes unavailability rows for the secondary calendars, tagged
# with an id that only exists locally. The stock sync loop fetches every tagged
# row and deletes it when the remote lookup fails, so those rows are skipped.
COPY application/controllers/Caldav.php /var/www/html/application/controllers/Caldav.php

# Error-log traces leave out call arguments. The stock log_message() dumps them,
# which wrote the database password into the log when the database was briefly
# unreachable. Re-merge against the release when raising EA_VERSION.
COPY system/core/Common.php /var/www/html/system/core/Common.php

# The passkey sign-in in front of the backend (/opt/jwg-login on the VPS): backend
# controllers refuse requests that did not pass it, and Login uses its answer
# instead of a password. Active when app.env sets GATE_SECRET.
COPY application/core/EA_Controller.php     /var/www/html/application/core/EA_Controller.php
COPY application/controllers/Login.php      /var/www/html/application/controllers/Login.php
COPY application/controllers/Logout.php     /var/www/html/application/controllers/Logout.php
COPY application/libraries/Accounts.php     /var/www/html/application/libraries/Accounts.php
# A cancelled appointment leads back to the booking page, not to the backend.
COPY application/controllers/Booking_confirmation.php /var/www/html/application/controllers/Booking_confirmation.php
