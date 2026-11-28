# The development image: Ruby, Node (for Vite) and SQLite.
# Everything runs in here, so nothing needs installing on your machine.
ARG RUBY_VERSION=4.0.10
FROM ruby:${RUBY_VERSION}

# Node comes from the official image, so we get a current version.
COPY --from=node:24-slim /usr/local/bin/node /usr/local/bin/node
COPY --from=node:24-slim /usr/local/lib/node_modules /usr/local/lib/node_modules
RUN ln -s ../lib/node_modules/npm/bin/npm-cli.js /usr/local/bin/npm \
 && ln -s ../lib/node_modules/npm/bin/npx-cli.js /usr/local/bin/npx

RUN apt-get update -qq \
 && apt-get install --no-install-recommends -y sqlite3 libvips \
 && rm -rf /var/lib/apt/lists/*

WORKDIR /rails
ENV BINDING=0.0.0.0
