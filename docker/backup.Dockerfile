FROM debian:13-slim

RUN apt-get update && \
    apt-get install -y --no-install-recommends \
    openssh-server \
    rsync && \
    mkdir -p /var/run/sshd /backups && \
    (id backup >/dev/null 2>&1 || useradd -m -s /bin/bash backup) && \
    chown -R backup:backup /backups && \
    apt-get clean && \
    rm -rf /var/lib/apt/lists/*

EXPOSE 22

CMD ["/usr/sbin/sshd", "-D"]
