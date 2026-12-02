# 🚨 RETO 1 DOCKER (Nivel Fácil): El contenedor que se apaga solo al instante 🚨
# Síntoma: Haces 'docker build -t reto-docker-01 .' y la imagen compila bien.
#          Sin embargo, al hacer 'docker run -d -p 8080:80 reto-docker-01' y luego 'docker ps',
#          ¡el contenedor NO aparece corriendo!
# Pista: Ejecuta 'docker ps -a' para ver su código de salida.
#        ¿Por qué el proceso de Nginx en CMD se envía a segundo plano y mata al contenedor?
#        Recuerda: en Docker, el proceso principal (PID 1) debe correr en PRIMER PLANO (foreground).

FROM nginx:alpine

COPY index.html /usr/share/nginx/html/index.html

EXPOSE 80

# - Docker monitorea el proceso en primer plano con PID1 en el contenedor.
# - Si el proceso se cierra, el contenedor se detiene.
# - NGINX inicia en segundo plano por defecto.
# - Esto envía una señal errada a Docker indicando que el contenedor se detuvo.
# - Se añade el parámetro "-g" para hacer override de nginx.conf
# - Se añade el parámetro "daemon off;" para ejecutarlo en primer plano

CMD ["nginx", "-g", "daemon off;"]
