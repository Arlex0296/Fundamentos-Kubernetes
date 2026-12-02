# 🚨 RETO 3 DOCKER: El contenedor que corre como root (Falla en Kubernetes Seguro) 🚨
#
# Síntoma:
# 1. Al correr 'docker run --rm reto-root whoami', verás que responde 'root' (UID 0).
# 2. Al aplicar este Pod en Kubernetes con políticas de seguridad estrictas (pod-seguro.yaml),
#    el Pod falla con error:
#    'CreateContainerConfigError: container has runAsNonRoot and image will run as root'
#
# Pista:
# Para cumplir con las mejores prácticas de seguridad de contenedores (Least Privilege),
# debes:
# 1. Crear un grupo y un usuario no privilegiado (ej. 'appuser' con UID 10001).
# 2. Asignar los archivos al usuario usando '--chown' en la instrucción COPY.
# 3. Declarar la instrucción 'USER' antes de ejecutar el comando CMD.

FROM python:3.12-alpine

WORKDIR /app

# - Crear usuario y grupo no privilegiado
# - Usar ID 10001 para evitar colisiones con los existentes
RUN addgroup -g 10001 -S appgroup && \
    adduser -u 10001 -S appuser -G labgroup

# Asignar la propiedad del archivo copiado al nuevo usuario:grupo 
COPY --chown=appuser:appgroup app.py .

EXPOSE 8080

# Ejecutar CMD con el usuario creado
USER appuser

CMD ["python", "app.py"]
