#!/bin/bash
set -e

# ------------------------------
# Wait for Postgres to be ready
# ------------------------------
echo "Waiting for Postgres..."
until pg_isready -h "$DB_HOST" -p "$DB_PORT" > /dev/null 2>&1; do
  echo "Postgres not ready, sleeping 2 seconds..."
  sleep 2
done
echo "Postgres is ready!"

# ------------------------------
# Apply database migrations
# ------------------------------
echo "Applying database migrations..."
python manage.py migrate

# ------------------------------
# Collect static files
# ------------------------------
echo "Collecting static files..."
python manage.py collectstatic --noinput

# ------------------------------
# Create superuser if not exists
# ------------------------------
echo "Creating superuser if not exists..."
python manage.py shell <<EOF
from django.contrib.auth import get_user_model
import os

User = get_user_model()
username = os.environ.get("DJANGO_SUPERUSER_USERNAME")
email = os.environ.get("DJANGO_SUPERUSER_EMAIL")
password = os.environ.get("DJANGO_SUPERUSER_PASSWORD")

if username and email and password:
    user, created = User.objects.get_or_create(
        username=username,
        defaults={"email": email}
    )
    if created:
        user.set_password(password)
        user.is_superuser = True
        user.is_staff = True
        user.save()
        print("Superuser created.")
    else:
        print("Superuser already exists.")
else:
    print("Superuser environment variables not set. Skipping.")
EOF

# ------------------------------
# Start Gunicorn server
# ------------------------------
echo "Starting Gunicorn server..."
exec gunicorn mc_backend.wsgi:application \
    --bind 0.0.0.0:8000 \
    --workers 3 \
    --timeout 300 \
    --preload