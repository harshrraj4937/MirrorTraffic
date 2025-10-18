FROM ubuntu:22.04

ENV DEBIAN_FRONTEND=noninteractive

# Install dependencies
RUN apt-get update && apt-get install -y \
    autoconf \
    automake \
    build-essential \
    git \
    libcurl4-openssl-dev \
    libev-dev \
    libpthread-stubs0-dev \
    pkg-config \
    haproxy \
    curl \
    && rm -rf /var/lib/apt/lists/*

# Clone and build spoa-mirror
WORKDIR /tmp
RUN git clone https://github.com/haproxytech/spoa-mirror.git && \
    cd spoa-mirror && \
    ./scripts/bootstrap && \
    ./configure && \
    make all && \
    cp ./src/spoa-mirror /usr/local/bin/ && \
    chmod +x /usr/local/bin/spoa-mirror && \
    cd / && rm -rf /tmp/spoa-mirror

# Create directories for HAProxy configs
RUN mkdir -p /usr/local/etc/haproxy

# Copy HAProxy configuration files
COPY haproxy-template.cfg /usr/local/etc/haproxy/haproxy-template.cfg
COPY mirror.conf /usr/local/etc/haproxy/mirror.conf

# Copy startup script
COPY start-haproxy.sh /start-haproxy.sh
RUN chmod +x /start-haproxy.sh

# Environment variables for configuration
ENV PROD_SERVER_HOST=host.docker.internal
ENV PROD_SERVER_PORT=8080
ENV MIRROR_SERVER_URL=http://host.docker.internal:8081

# Expose ports
# 8080 - HAProxy frontend (receives traffic)
# 8404 - Stats page
EXPOSE 8080 8404

CMD ["/start-haproxy.sh"]

