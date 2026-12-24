FROM mcr.microsoft.com/devcontainers/base:debian-13@sha256:2e826a6ae92e5744cc0a471a03b4411e64f6b7cc6af3adaecddad697f0018f10

COPY scripts/install-gitleaks.sh /tmp/scripts/
RUN bash /tmp/scripts/install-gitleaks.sh && rm -rf /tmp/scripts

COPY scripts/install-sops.sh /tmp/scripts/
RUN bash /tmp/scripts/install-sops.sh && rm -rf /tmp/scripts

COPY scripts/install-age.sh /tmp/scripts/
RUN bash /tmp/scripts/install-age.sh && rm -rf /tmp/scripts

COPY scripts/install-tofu.sh /tmp/scripts/
RUN bash /tmp/scripts/install-tofu.sh && rm -rf /tmp/scripts

RUN apt-get update \
  && apt-get install -y --no-install-recommends make python3-venv \
  && rm -rf /var/lib/apt/lists/*

COPY scripts/install-ansible.sh /tmp/scripts/
RUN bash /tmp/scripts/install-ansible.sh && rm -rf /tmp/scripts

ENV PATH="${PATH}:/opt/ansible/bin"
