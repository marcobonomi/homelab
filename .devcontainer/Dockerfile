FROM mcr.microsoft.com/devcontainers/base:debian-13@sha256:2e826a6ae92e5744cc0a471a03b4411e64f6b7cc6af3adaecddad697f0018f10

COPY scripts/install-gitleaks.sh /tmp/scripts/
RUN bash /tmp/scripts/install-gitleaks.sh && rm -rf /tmp/scripts

COPY scripts/install-sops.sh /tmp/scripts/
RUN bash /tmp/scripts/install-sops.sh && rm -rf /tmp/scripts

COPY scripts/install-age.sh /tmp/scripts/
RUN bash /tmp/scripts/install-age.sh && rm -rf /tmp/scripts

COPY scripts/install-tofu.sh /tmp/scripts/
RUN bash /tmp/scripts/install-tofu.sh && rm -rf /tmp/scripts
