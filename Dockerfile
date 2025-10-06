# Dockerfile para Eureka Server
# Etapa 1: Build
FROM maven:3.9.6-openjdk-21-slim AS build

# Establecer directorio de trabajo
WORKDIR /app

# Copiar archivos de configuración de Maven
COPY pom.xml .
COPY mvnw .
COPY mvnw.cmd .
COPY .mvn .mvn

# Descargar dependencias (cache layer)
RUN mvn dependency:go-offline -B

# Copiar código fuente
COPY src src

# Construir la aplicación
RUN mvn clean package -DskipTests

# Etapa 2: Runtime
FROM openjdk:21-jdk-slim

# Metadatos
LABEL maintainer="bancoxyz"
LABEL service="eureka-server"
LABEL version="1.0"

# Variables de entorno por defecto para Docker
ENV SPRING_APPLICATION_NAME=eureka-server
ENV SERVER_PORT=8761
ENV EUREKA_HOSTNAME=eureka-server
ENV EUREKA_PREFER_IP=false
ENV EUREKA_URL=http://eureka-server:8761/eureka

# Crear usuario no-root para seguridad
RUN groupadd -r appuser && useradd -r -g appuser appuser

# Crear directorio de aplicación
WORKDIR /app

# Copiar el JAR desde la etapa de build
COPY --from=build /app/target/*.jar app.jar

# Cambiar permisos
RUN chown -R appuser:appuser /app
USER appuser

# Exponer puerto
EXPOSE 8761

# Health check
HEALTHCHECK --interval=30s --timeout=10s --start-period=60s --retries=3 \
  CMD curl -f http://localhost:8761/actuator/health || exit 1

# Comando de inicio
ENTRYPOINT ["java", "-jar", "-Djava.security.egd=file:/dev/./urandom", "app.jar"]