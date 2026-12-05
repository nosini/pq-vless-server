# The patched sing-box (build.sh) on an empty image with the CA bundle and
# time zone data of upstream's image: no shell, no package manager, no
# upstream binary in a lower layer. Only FROM and COPY, so the arm64 image
# builds on any host without emulation. upstream is v1.14.6's arm64 image;
# v1.14.7 has no upstream image (2026-12-04).
FROM ghcr.io/sagernet/sing-box:v1.14.6@sha256:d26bc5b99175f59f2346eb2247dd58f39c3100c943952bab95c083bbdf0f50c0 AS upstream

FROM scratch
LABEL org.opencontainers.image.licenses=GPL-3.0-or-later
COPY --from=upstream /etc/ssl/certs/ca-certificates.crt /etc/ssl/certs/ca-certificates.crt
COPY --from=upstream /usr/share/zoneinfo /usr/share/zoneinfo
COPY sing-box /usr/local/bin/sing-box
ENTRYPOINT ["/usr/local/bin/sing-box"]
