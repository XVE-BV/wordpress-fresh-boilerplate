#!/bin/sh
# Usage: generate <domain>...
# Writes cert.pem, key.pem and the CA's rootCA.pem to /certs. The CA is created
# in $CAROOT on first use and reused after that.
set -e
mkcert -cert-file /certs/cert.pem -key-file /certs/key.pem "$@"
cp "$CAROOT/rootCA.pem" /certs/rootCA.pem
chown "${HOST_UID:-1000}:${HOST_GID:-1000}" /certs/cert.pem /certs/key.pem /certs/rootCA.pem
