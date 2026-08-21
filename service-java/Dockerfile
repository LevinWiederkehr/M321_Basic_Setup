# Optional: der REST-Service als Container.
# Der Quellcode wird direkt vom JDK ausgefuehrt (Single-File Source-Code Programm),
# deshalb braucht es kein Build-Tool und kein Artefakt.
FROM eclipse-temurin:21-jdk-alpine

WORKDIR /app
COPY HelloServer.java .

ENV PORT=8080
EXPOSE 8080

CMD ["sh", "-c", "java HelloServer.java $PORT"]
