# Production image of the API (docs/DEPLOY.md). Build context: backend/.
#   docker build -t gym-api backend
# Runtime: `node dist/main` on $PORT. Migrations run separately, as Railway's
# pre-deploy command: `npx prisma migrate deploy` (prisma is a production dependency).
# First admin, from a shell in the running service (`railway ssh`): `npm run seed:prod`.

# ---- build: all dependencies, compile TypeScript ----
FROM node:22-bookworm-slim AS build
RUN apt-get update && apt-get install -y --no-install-recommends openssl \
  && rm -rf /var/lib/apt/lists/*
WORKDIR /app
COPY package.json package-lock.json ./
COPY prisma ./prisma
RUN npm ci
COPY tsconfig.json tsconfig.build.json tsconfig.seed.json nest-cli.json ./
COPY src ./src
RUN npx prisma generate && npm run build && npm run build:seed

# ---- runtime: production dependencies + compiled code ----
FROM node:22-bookworm-slim
RUN apt-get update && apt-get install -y --no-install-recommends openssl \
  && rm -rf /var/lib/apt/lists/*
ENV NODE_ENV=production
WORKDIR /app
COPY package.json package-lock.json ./
COPY prisma ./prisma
RUN npm ci --omit=dev && npx prisma generate && npm cache clean --force
COPY --from=build /app/dist ./dist
COPY --from=build /app/dist-seed ./dist-seed
USER node
EXPOSE 3000
CMD ["node", "dist/main"]
