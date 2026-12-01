FROM python:3.14-slim

# Logs envoyés immédiatement à docker logs (pas de mise en tampon)
ENV PYTHONUNBUFFERED=1

# Utilisateur système sans privilèges, sans dossier personnel ni shell
RUN useradd --system --no-create-home --shell /usr/sbin/nologin poll

WORKDIR /app

# Dépendances d'abord : cette couche reste en cache tant que requirements.txt ne change pas
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Code source ensuite (filtré par .dockerignore)
COPY . .

# À partir d'ici, tout s'exécute sans privilèges
USER poll

EXPOSE 80
CMD ["gunicorn", "--bind", "0.0.0.0:80", "--no-control-socket", "wsgi:app"]