# The patched sing-box (build.sh) on an empty image with the CA bundle and
# time zone data of upstream's image: no shell, no package manager, no
# upstream binary in a lower layer. Only FROM and COPY, so the arm64 image
# builds on any host without emulation.
FROM ghcr.io/sagernet/sing-box:v1.15.0-beta.1@sha256:221657f1733aeff3606013c2dd75edd65f78514d864f0167f344c0649949d79e AS upstream

FROM scratch
LABEL org.opencontainers.image.licenses=GPL-3.0-or-later
COPY --from=upstream /etc/ssl/certs/ca-certificates.crt /etc/ssl/certs/ca-certificates.crt
COPY --from=upstream /usr/share/zoneinfo /usr/share/zoneinfo
COPY sing-box /usr/local/bin/sing-box
ENTRYPOINT ["/usr/local/bin/sing-box"]
