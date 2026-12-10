FROM maven:3.9-eclipse-temurin-17 AS builder
WORKDIR /app
COPY . .
RUN mvn -B -pl realtime-game-service -am package -DskipTests

FROM eclipse-temurin:17-jre-alpine
WORKDIR /app
COPY db/schema.sql ./db/schema.sql
COPY --from=builder /app/realtime-game-service/target/realtime-game-service-all.jar app.jar
EXPOSE 8085
ENTRYPOINT ["java", "-Xmx256m", "-jar", "app.jar"]
