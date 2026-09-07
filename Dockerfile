# jwgrootjen.com booking image.
# The published Easy!Appointments (GPLv3) release with the jwgrootjen.com theme
# and form customizations layered on top. Source: this repository.
FROM alextselegidis/easyappointments:1.6.0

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
