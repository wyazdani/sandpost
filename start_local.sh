#!/bin/sh

# Install exactly what package-lock.json pins; never upgrade npm or bump
# dependencies on container start (that made every start non-reproducible and
# rewrote package.json / the lockfile).
npm install --no-audit --no-fund

npm run docker
