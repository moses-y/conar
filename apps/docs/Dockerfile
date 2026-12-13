# syntax=docker/dockerfile:1
# WARN(contract): Build with the repo root as the context.

FROM node:24-slim AS build
COPY --from=oven/bun:1.4.4 /usr/local/bin/bun /usr/local/bin/bun
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates git && rm -rf /var/lib/apt/lists/*
RUN corepack enable
WORKDIR /app

COPY --parents package.json pnpm-lock.yaml pnpm-workspace.yaml patches apps/*/package.json packages/*/package.json ./
# WARN(engine): The root's install scripts need the full sources, so the install skips scripts and the rebuild runs only the dependencies' own.
RUN pnpm install --frozen-lockfile --ignore-scripts --filter @tamery/docs... --filter .
RUN pnpm rebuild --filter @tamery/docs... --filter .

COPY . .
# WARN(engine): fumadocs-mdx dates pages from `git log` and the context has no .git, so fetch history without blobs and keep renames off, or git fetches each blob.
# WARN(security): The repo is private, so the fetch signs in with the GITHUB_TOKEN secret mount, never an ARG.
ARG GIT_COMMIT_SHA
RUN --mount=type=secret,id=GITHUB_TOKEN,env=GITHUB_TOKEN \
  if [ -n "${GITHUB_TOKEN:-}" ]; then \
    export GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=http.extraHeader \
      GIT_CONFIG_VALUE_0="Authorization: Basic $(printf 'x-access-token:%s' "$GITHUB_TOKEN" | base64 -w0)"; \
  fi \
  && git init -q && git config diff.renames false \
  && git fetch -q --filter=blob:none https://github.com/wannabespace/tamery "${GIT_COMMIT_SHA:-HEAD}" \
  && git update-ref HEAD FETCH_HEAD
WORKDIR /app/apps/docs
RUN pnpm run build

FROM oven/bun:1.4.4-slim
WORKDIR /app
COPY --from=build /app/apps/docs/.output ./.output
CMD ["bun", ".output/server/index.mjs"]
