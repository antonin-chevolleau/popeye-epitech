FROM node:24-slim

# Mode production pour Express et les autres bibliothèques
ENV NODE_ENV=production

COPY --chmod=755 secrets-entrypoint.sh /usr/local/bin/secrets-entrypoint.sh 

WORKDIR /app

# Dépendances d'abord : couche en cache tant que package*.json ne change pas
COPY package.json package-lock.json ./
RUN npm ci --omit=dev && npm cache clean --force

# Code source ensuite (filtré par .dockerignore)
COPY . .

# Utilisateur non-root fourni par l'image officielle node
USER node

EXPOSE 80
ENTRYPOINT ["/usr/local/bin/secrets-entrypoint.sh"]  
CMD ["node", "server.js"]