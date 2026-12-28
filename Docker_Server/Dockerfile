FROM python:3.13-slim
ENV PYTHONUNBUFFERED=1 PYTHONDONTWRITEBYTECODE=1
WORKDIR /jeu
COPY lignes.py partie.py serveur.py ./
USER 10001:10001
EXPOSE 6464
HEALTHCHECK --interval=30s --timeout=5s --start-period=5s \
    CMD ["python", "-c", "import socket; s = socket.create_connection(('127.0.0.1', 6464), 3); s.sendall(b'<00H1TEST198E\\r'); s.settimeout(3); assert s.recv(16).startswith(b'>00H1')"]
CMD ["python", "serveur.py"]
