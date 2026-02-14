
FROM python:3.10-slim

WORKDIR /app

# Install system dependencies (e.g., for DuckDB or specific Python libs)
RUN apt-get update && apt-get install -y \
    build-essential \
    git \
    && rm -rf /var/lib/apt/lists/*

# Copy requirements
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Copy project files
COPY . .

# Install dbt dependencies and compile manifest
WORKDIR /app/rataid_dbt
RUN dbt deps --profiles-dir . && dbt compile --profiles-dir .

WORKDIR /app

# Set environment variables
ENV DAGSTER_HOME=/app/dagster_home
RUN mkdir -p $DAGSTER_HOME

# Expose ports for Streamlit (8501) and Dagster (3000)
EXPOSE 8501 3000

# Default command (can be overridden in docker-compose)
CMD ["dagster", "dev", "-h", "0.0.0.0", "-p", "3000", "-m", "src.definitions"]
