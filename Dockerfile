
FROM python:3.9-slim

LABEL maintainer="DevOps Engineer"
LABEL app="easydispatch"
LABEL description="Real-Time Field Service Dispatching on AWS ECS"

ENV PYTHONDONTWRITEBYTECODE=1
ENV PYTHONUNBUFFERED=1

ENV ENV=production

WORKDIR /app


RUN apt-get update && apt-get install -y --no-install-recommends \
    gcc \
    libpq-dev \
    python3-dev \
    curl \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*

COPY requirements-base-py39.txt .

# ---- Install all Python dependencies ----
RUN pip install --no-cache-dir "pip<24.1" "setuptools<60" "Cython<3" wheel \
    && pip install --no-cache-dir --no-build-isolation -r requirements-base-py39.txt
    
RUN echo "Bust cache 2"
COPY . .


ENV DISPATCH_LIGHT_BUILD=1
RUN pip install --no-cache-dir -e .

# ---- Expose the app port ----
EXPOSE 8000

HEALTHCHECK --interval=30s --timeout=10s --start-period=90s --retries=3 \
    CMD curl -f http://localhost:8000/ || exit 1

COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

CMD ["/bin/bash", "/entrypoint.sh"]
