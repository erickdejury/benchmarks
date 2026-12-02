# Artifacts (dist/ + prod-only node_modules) are produced by build.sh in a capped container.
FROM node:22-alpine
ENV NODE_ENV=production PORT=8080 WORKERS=2 POOL_SIZE=10
WORKDIR /app
COPY package.json ./
COPY node_modules ./node_modules
COPY dist ./dist
USER node
EXPOSE 8080
CMD ["node", "dist/main.js"]
