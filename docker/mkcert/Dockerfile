FROM alpine:3.22

ARG TARGETARCH
ARG MKCERT_VERSION=v1.4.4
ADD --chmod=755 https://github.com/FiloSottile/mkcert/releases/download/${MKCERT_VERSION}/mkcert-${MKCERT_VERSION}-linux-${TARGETARCH} /usr/local/bin/mkcert
COPY --chmod=755 generate.sh /usr/local/bin/generate

ENV CAROOT=/ca
ENTRYPOINT ["generate"]
