# syntax=docker/dockerfile:1
#
# Imagen endurecida de WebGoat + WebWolf (Fase 5, IaC)
# Responsable: Christian Sosa
#
# Se construye desde la raiz del repositorio, despues de empaquetar el JAR:
#   ./mvnw -DskipTests package
#   docker build -f infra/Dockerfile -t webgoat:hardened .
#
# Cambios frente al Dockerfile original (detalle en security/iac/README.md):
#   - Base Alpine fijada por digest (antes: etiqueta movil Ubuntu noble, 242 CVEs de SO).
#     No se usa "apk upgrade": el build es reproducible y Dependabot (ecosistema docker,
#     directorio /infra) propone el nuevo digest cuando Temurin publica parches.
#   - Usuario no root con UID/GID numerico 10001 (Kubernetes runAsNonRoot lo puede verificar).
#   - Sin gestor de paquetes, sin wget/nc, sin binutils/openssl CLI y sin bits setuid/setgid.
#   - HEALTHCHECK sin curl: el original llamaba a curl, que no existe en la imagen base,
#     asi que el contenedor quedaba siempre "unhealthy".
#   - ENTRYPOINT sin --add-opens duplicados y con limites de memoria relativos al contenedor.
#
# Por que se mantiene el JDK y no un JRE: la leccion SQL Injection (mitigation, 10b) compila
# codigo Java en tiempo de ejecucion con javax.tools.ToolProvider, que solo existe en el JDK.
# Por que se mantiene /bin/sh (busybox): la leccion Command Injection ejecuta comandos con
# /bin/sh -c (ping, cat, whoami). Quitarlo romperia el ejercicio (AGENTS.md).



# --- Etapa 1: compila el healthcheck (no llega a la imagen final mas que el .class) ---
FROM docker.io/library/eclipse-temurin:25-jdk-alpine@sha256:22edbb1021420ae6e248519d1af07577742314d67d4c60fcbb2e285b7e47fa78 AS healthcheck
COPY infra/healthcheck/HealthCheck.java /src/HealthCheck.java
RUN javac --release 25 -d /out /src/HealthCheck.java

# --- Etapa 2: imagen de ejecucion ---
FROM docker.io/library/eclipse-temurin:25-jdk-alpine@sha256:22edbb1021420ae6e248519d1af07577742314d67d4c60fcbb2e285b7e47fa78

LABEL org.opencontainers.image.title="WebGoat (imagen endurecida)" \
      org.opencontainers.image.description="Aplicacion intencionalmente vulnerable para formacion. Solo en entornos aislados." \
      org.opencontainers.image.licenses="GPL-2.0-or-later" \
      org.opencontainers.image.source="https://github.com/Ciberseguridad-Proyecto-2026/WebGoat-VulnerableLessonApp-Forked"

# Usuario sin privilegios con UID/GID numerico, sin shell de login.
# Se quitan paquetes que la aplicacion no usa, las herramientas de descarga de busybox,
# el binario apk (la base de datos /lib/apk/db se conserva para que los escaneres
# sigan viendo el inventario real de paquetes) y los bits setuid/setgid.
RUN set -eux; \
    apk del --no-cache --purge binutils openssl; \
    addgroup -g 10001 -S webgoat; \
    adduser -u 10001 -G webgoat -S -D -h /home/webgoat -s /sbin/nologin webgoat; \
    rm -f /usr/bin/wget /usr/bin/nc /sbin/apk; \
    rm -rf /var/cache/apk/* /etc/apk/cache; \
    find / -xdev -type f -perm /6000 -exec chmod a-s {} + ; \
    mkdir -p /opt/healthcheck /home/webgoat/.webgoat /home/webgoat/work; \
    chown 10001:10001 /home/webgoat/.webgoat /home/webgoat/work; \
    chmod 0700 /home/webgoat/.webgoat /home/webgoat/work

COPY --from=healthcheck /out/HealthCheck.class /opt/healthcheck/HealthCheck.class
# El JAR queda como propiedad de root y de solo lectura: el proceso (UID 10001) no puede modificarlo.
COPY --chmod=0444 target/webgoat-*.jar /home/webgoat/webgoat.jar

# Datos de HSQLDB y progreso en un directorio fijo (en compose se monta como volumen).
ENV TZ=Europe/Amsterdam \
    WEBGOAT_SERVER_DIRECTORY=/home/webgoat/.webgoat/ \
    WEBGOAT_USER_DIRECTORY=/home/webgoat/.webgoat/ \
    JAVA_TOOL_OPTIONS="-XX:MaxRAMPercentage=75 -XX:+ExitOnOutOfMemoryError -Djava.io.tmpdir=/tmp"

USER 10001:10001
# Directorio de trabajo escribible y separado del JAR: la leccion SQL Injection 10b compila
# con javax.tools y deja TestClass.class en el directorio actual. En compose es un tmpfs.
WORKDIR /home/webgoat/work

# 8080: WebGoat, 9090: WebWolf (los dos contextos corren en el mismo JAR)
EXPOSE 8080 9090

HEALTHCHECK --interval=30s --timeout=10s --start-period=120s --retries=3 \
  CMD ["java", "-Xmx16m", "-XX:TieredStopAtLevel=1", "-cp", "/opt/healthcheck", "HealthCheck"]

ENTRYPOINT [ "java", \
   "-Duser.home=/home/webgoat", \
   "-Dfile.encoding=UTF-8", \
   "--add-opens", "java.base/java.lang=ALL-UNNAMED", \
   "--add-opens", "java.base/java.util=ALL-UNNAMED", \
   "--add-opens", "java.base/java.lang.reflect=ALL-UNNAMED", \
   "--add-opens", "java.base/java.text=ALL-UNNAMED", \
   "--add-opens", "java.desktop/java.beans=ALL-UNNAMED", \
   "--add-opens", "java.desktop/java.awt.font=ALL-UNNAMED", \
   "--add-opens", "java.base/sun.nio.ch=ALL-UNNAMED", \
   "--add-opens", "java.base/java.io=ALL-UNNAMED", \
   "-Drunning.in.docker=true", \
   "-jar", "/home/webgoat/webgoat.jar", "--server.address=0.0.0.0" ]
