
FROM debian:13-slim

RUN apt-get update && \
    apt-get install -y --no-install-recommends \
    ansible \
    docker-cli \
    openssh-client \
    rsync \
    python3 \
    python3-requests \
    python3-pip \
    ca-certificates && \
    apt-get clean && \
    rm -rf /var/lib/apt/lists/*

WORKDIR /workspace

CMD ["sh", "-c", "tail -f /dev/null"]

