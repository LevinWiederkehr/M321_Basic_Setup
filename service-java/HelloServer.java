import com.sun.net.httpserver.HttpExchange;
import com.sun.net.httpserver.HttpServer;

import java.io.IOException;
import java.io.OutputStream;
import java.net.InetSocketAddress;
import java.net.URLDecoder;
import java.nio.charset.StandardCharsets;
import java.time.OffsetDateTime;
import java.time.format.DateTimeFormatter;
import java.util.HashMap;
import java.util.Map;
import java.util.concurrent.Executors;

/**
 * Minimaler REST-Service fuer das Hello-World-Setup (Modul M321, verteilte Systeme).
 *
 * Bewusst ohne Framework und ohne externe Abhaengigkeiten: der Service nutzt nur
 * den HTTP-Server, der im JDK enthalten ist, und laeuft damit direkt per
 * "java HelloServer.java" (Single-File Source-Code Programm, JEP 330).
 *
 * Endpoints:
 *   GET /hello         -> {"message":"Hello, World!", ...}
 *   GET /hello?name=X  -> {"message":"Hello, X!", ...}
 *   GET /health        -> {"status":"UP"}
 */
public class HelloServer {

    private static final int DEFAULT_PORT = 8080;
    private static final String SERVICE_NAME = "hello-service-java";

    public static void main(String[] args) throws IOException {
        int port = resolvePort(args);

        HttpServer server = HttpServer.create(new InetSocketAddress(port), 0);
        server.createContext("/hello", HelloServer::handleHello);
        server.createContext("/health", HelloServer::handleHealth);
        server.setExecutor(Executors.newFixedThreadPool(4));
        server.start();

        log("Service '" + SERVICE_NAME + "' laeuft auf http://localhost:" + port);
        log("  GET /hello[?name=<Name>]  GET /health   (Beenden mit Ctrl+C)");

        Runtime.getRuntime().addShutdownHook(new Thread(() -> {
            log("Service wird beendet ...");
            server.stop(0);
        }));
    }

    private static void handleHello(HttpExchange exchange) throws IOException {
        if (!"GET".equals(exchange.getRequestMethod())) {
            sendJson(exchange, 405, "{\"error\":\"Nur GET wird unterstuetzt\"}");
            return;
        }

        String name = queryParam(exchange, "name", "World");
        String body = """
                {"message":"Hello, %s!","service":"%s","timestamp":"%s"}"""
                .formatted(escapeJson(name), SERVICE_NAME, timestamp());

        log(exchange.getRemoteAddress() + " GET " + exchange.getRequestURI() + " -> 200");
        sendJson(exchange, 200, body);
    }

    private static void handleHealth(HttpExchange exchange) throws IOException {
        sendJson(exchange, 200, "{\"status\":\"UP\",\"service\":\"" + SERVICE_NAME + "\"}");
    }

    private static void sendJson(HttpExchange exchange, int status, String body) throws IOException {
        byte[] payload = body.getBytes(StandardCharsets.UTF_8);
        exchange.getResponseHeaders().set("Content-Type", "application/json; charset=utf-8");
        exchange.sendResponseHeaders(status, payload.length);
        try (OutputStream out = exchange.getResponseBody()) {
            out.write(payload);
        }
    }

    private static String queryParam(HttpExchange exchange, String key, String fallback) {
        String value = parseQuery(exchange.getRequestURI().getRawQuery()).get(key);
        return (value == null || value.isBlank()) ? fallback : value;
    }

    private static Map<String, String> parseQuery(String rawQuery) {
        Map<String, String> params = new HashMap<>();
        if (rawQuery == null || rawQuery.isEmpty()) {
            return params;
        }
        for (String pair : rawQuery.split("&")) {
            int separator = pair.indexOf('=');
            if (separator > 0) {
                params.put(decode(pair.substring(0, separator)), decode(pair.substring(separator + 1)));
            }
        }
        return params;
    }

    private static String decode(String value) {
        return URLDecoder.decode(value, StandardCharsets.UTF_8);
    }

    /** Reicht fuer dieses Setup: schuetzt die Antwort vor kaputtem JSON bei Sonderzeichen im Namen. */
    private static String escapeJson(String value) {
        return value.replace("\\", "\\\\").replace("\"", "\\\"")
                .replace("\n", " ").replace("\r", " ").replace("\t", " ");
    }

    private static int resolvePort(String[] args) {
        String candidate = args.length > 0 ? args[0] : System.getenv("PORT");
        if (candidate == null || candidate.isBlank()) {
            return DEFAULT_PORT;
        }
        try {
            return Integer.parseInt(candidate.trim());
        } catch (NumberFormatException e) {
            log("Port '" + candidate + "' ist ungueltig, nutze " + DEFAULT_PORT);
            return DEFAULT_PORT;
        }
    }

    private static String timestamp() {
        return OffsetDateTime.now().format(DateTimeFormatter.ISO_OFFSET_DATE_TIME);
    }

    private static void log(String message) {
        System.out.println("[" + timestamp() + "] " + message);
    }
}
