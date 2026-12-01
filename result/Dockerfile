FROM node:24-slim

# Mode production pour Express et les autres bibliothèques
ENV NODE_ENV=production

WORKDIR /app

# Dépendances d'abord : couche en cache tant que package*.json ne change pas
COPY package.json package-lock.json ./
RUN npm ci --omit=dev && npm cache clean --force

# Code source ensuite (filtré par .dockerignore)
COPY . .

# Utilisateur non-root fourni par l'image officielle node
USER node

EXPOSE 80
CMD ["node", "server.js"]