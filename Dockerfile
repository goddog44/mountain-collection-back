FROM python:3.12-slim

# Set environment variables
ENV PYTHONDONTWRITEBYTECODE=1
ENV PYTHONUNBUFFERED=1

# Create and set working directory
WORKDIR /code

# Install system dependencies
RUN apt-get update && apt-get install -y --no-install-recommends \
    postgresql-client \
    libpq-dev \
    gcc \
    && rm -rf /var/lib/apt/lists/*

# Install python dependencies
COPY requirements.txt .
RUN pip install --upgrade pip && \
    pip install -r requirements.txt

# Copy project
COPY . .

# Ensure entrypoint is executable and convert Windows line endings to Unix
RUN chmod +x /code/entrypoint.sh && \
    sed -i 's/\r$//' /code/entrypoint.sh

# Run entrypoint
ENTRYPOINT ["/code/entrypoint.sh"]

# Default command
CMD ["gunicorn", "mc_backend.wsgi:application", "--bind", "0.0.0.0:8000"]