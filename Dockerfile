FROM gradle:8.14-jdk21 AS build

LABEL maintainer="StarForge Squad"
LABEL version="1.0"
LABEL description="StarForge API - Java Spring Boot"

ARG APP_NAME=starforge

WORKDIR /app

COPY build.gradle settings.gradle ./
COPY gradlew ./
COPY gradle ./gradle

RUN gradle dependencies --no-daemon || true

COPY src ./src

RUN gradle clean bootJar -x test --no-daemon


FROM eclipse-temurin:21-jre-jammy

LABEL application="starforge"

ARG APP_NAME=starforge

WORKDIR /app

ENV APP_NAME=${APP_NAME}
ENV APP_PORT=8080

COPY --from=build /app/build/libs/*.jar app.jar

RUN useradd -m -s /bin/bash starforgeuser

RUN mkdir -p /app/logs && \
    chown -R starforgeuser:starforgeuser /app

VOLUME ["/app/logs"]

USER starforgeuser

EXPOSE 8080

ENTRYPOINT ["java", "-jar", "app.jar"]