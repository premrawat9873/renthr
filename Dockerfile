# Multi-stage Dockerfile for Next.js (app directory) — production
# Uses Debian-slim images to improve native module compatibility (sharp, prisma, etc.)

FROM node:20-bullseye-slim AS base
WORKDIR /app
ENV NODE_ENV=production

FROM base AS deps
# Install small set of build tools needed for native modules during install
RUN apt-get update && apt-get install -y python3 make g++ --no-install-recommends \
    && rm -rf /var/lib/apt/lists/*
COPY package*.json ./
RUN npm ci

FROM base AS builder
WORKDIR /app
COPY --from=deps /app/node_modules ./node_modules
COPY . .
# Build the Next.js app (includes `prisma generate` as defined in package.json)
RUN npm run build

FROM base AS runner
WORKDIR /app
ENV NODE_ENV=production
# Copy only what's needed to run the built app
COPY --from=builder /app/.next ./.next
COPY --from=builder /app/public ./public
COPY --from=builder /app/package.json ./package.json
COPY --from=builder /app/node_modules ./node_modules
EXPOSE 3000
CMD ["npm", "run", "start"]
