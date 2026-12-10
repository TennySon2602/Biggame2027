package com.chronos.gateway

import com.chronos.shared.DatabaseFactory
import io.ktor.client.*
import io.ktor.client.engine.cio.*
import io.ktor.client.plugins.websocket.*
import io.ktor.client.request.*
import io.ktor.client.statement.*
import io.ktor.http.*
import io.ktor.serialization.kotlinx.json.*
import io.ktor.server.application.*
import io.ktor.server.engine.*
import io.ktor.server.netty.*
import io.ktor.server.plugins.contentnegotiation.*
import io.ktor.server.plugins.cors.routing.*
import io.ktor.server.request.*
import io.ktor.server.response.*
import io.ktor.server.routing.*
import io.ktor.server.websocket.*
import io.ktor.websocket.*
import kotlinx.coroutines.cancelAndJoin
import kotlinx.coroutines.launch
import kotlinx.serialization.Serializable
import kotlinx.serialization.json.Json
import org.h2.tools.Server
import java.time.Duration

@Serializable
data class GatewayHealth(
    val status: String,
    val env: String,
    val service: String,
    val dbMode: String,
    val microservices: Map<String, String>
)

fun main() {
    val port = System.getenv("SERVER_PORT")?.toIntOrNull() ?: 8081
    val env = System.getenv("APP_ENV") ?: "UAT"
    val dbUrl = System.getenv("DB_URL") ?: ""

    val authUrl = System.getenv("AUTH_SERVICE_URL") ?: "http://127.0.0.1:8082"
    val charUrl = System.getenv("CHARACTER_SERVICE_URL") ?: "http://127.0.0.1:8083"
    val worldUrl = System.getenv("WORLD_SERVICE_URL") ?: "http://127.0.0.1:8084"
    val realtimeHttpUrl = System.getenv("REALTIME_HTTP_URL") ?: "http://127.0.0.1:8085"
    val realtimeWsUrl = System.getenv("REALTIME_WS_URL") ?: "ws://127.0.0.1:8085/ws/game"

    // Local mode (no Postgres): host shared H2 TCP server (PostgreSQL compatibility mode) on port 9092
    val dbMode = if (dbUrl.startsWith("jdbc:postgresql:")) {
        "POSTGRESQL"
    } else {
        try {
            Server.createTcpServer("-tcp", "-tcpAllowOthers", "-tcpPort", "9092", "-ifNotExists").start()
            println("[api-gateway] Started Local Shared H2 TCP SQL Server (MODE=PostgreSQL) on port 9092.")
        } catch (e: Exception) {
            println("[api-gateway] H2 TCP Server already listening or skipped: ${e.message}")
        }
        DatabaseFactory.initSchema()
        "H2_POSTGRES_MODE_TCP"
    }

    val httpClient = HttpClient(CIO) {
        install(io.ktor.client.plugins.websocket.WebSockets)
    }

    suspend fun proxyHttp(call: ApplicationCall, targetBase: String) {
        val targetUri = "$targetBase${call.request.uri}"
        val bodyBytes = if (call.request.httpMethod in listOf(HttpMethod.Post, HttpMethod.Put, HttpMethod.Patch)) {
            call.receive<ByteArray>()
        } else null

        val upstream = httpClient.request(targetUri) {
            method = call.request.httpMethod
            call.request.header(HttpHeaders.Authorization)?.let { header(HttpHeaders.Authorization, it) }
            call.request.header(HttpHeaders.ContentType)?.let { header(HttpHeaders.ContentType, it) }
            if (bodyBytes != null && bodyBytes.isNotEmpty()) {
                setBody(bodyBytes)
            }
        }
        val respBytes = upstream.readBytes()
        val ct = upstream.contentType() ?: ContentType.Application.Json
        call.respondBytes(respBytes, contentType = ct, status = upstream.status)
    }

    suspend fun checkHealth(url: String): String = try {
        val r = httpClient.get("$url/health")
        if (r.status == HttpStatusCode.OK) "UP" else "HTTP_${r.status.value}"
    } catch (_: Exception) {
        "DOWN"
    }

    println("[api-gateway] Started on port $port ($env) -> Auth:$authUrl | Char:$charUrl | World:$worldUrl | WS:$realtimeWsUrl")
    embeddedServer(Netty, port = port, host = "0.0.0.0") {
        install(ContentNegotiation) { json(Json { ignoreUnknownKeys = true; encodeDefaults = true }) }
        install(CORS) {
            anyHost()
            allowHeader(HttpHeaders.ContentType)
            allowHeader(HttpHeaders.Authorization)
            allowMethod(HttpMethod.Get)
            allowMethod(HttpMethod.Post)
            allowMethod(HttpMethod.Put)
            allowMethod(HttpMethod.Delete)
            allowMethod(HttpMethod.Options)
        }
        install(io.ktor.server.websocket.WebSockets) {
            pingPeriod = Duration.ofSeconds(15)
            timeout = Duration.ofSeconds(30)
        }

        routing {
            get("/health") {
                val statuses = mapOf(
                    "auth-service" to checkHealth(authUrl),
                    "character-item-service" to checkHealth(charUrl),
                    "world-admin-service" to checkHealth(worldUrl),
                    "realtime-game-service" to checkHealth(realtimeHttpUrl)
                )
                val allUp = statuses.values.all { it == "UP" }
                call.respond(GatewayHealth(if (allUp) "UP" else "DEGRADED", env, "api-gateway", dbMode, statuses))
            }

            route("/api/auth/{...}") {
                handle { proxyHttp(call, authUrl) }
            }
            route("/api/characters") {
                handle { proxyHttp(call, charUrl) }
            }
            route("/api/characters/{...}") {
                handle { proxyHttp(call, charUrl) }
            }
            route("/api/portal/{...}") {
                handle { proxyHttp(call, worldUrl) }
            }
            route("/api/admin/{...}") {
                handle { proxyHttp(call, worldUrl) }
            }

            // Bidirectional WebSocket Relay -> realtime-game-service (:8085)
            webSocket("/ws/game") {
                val clientSession = this
                httpClient.webSocket(realtimeWsUrl) {
                    val upstream = this
                    val c2u = launch {
                        for (frame in clientSession.incoming) {
                            if (frame is Frame.Text) upstream.send(Frame.Text(frame.readText()))
                        }
                    }
                    val u2c = launch {
                        for (frame in upstream.incoming) {
                            if (frame is Frame.Text) clientSession.send(Frame.Text(frame.readText()))
                        }
                    }
                    c2u.join()
                    u2c.cancelAndJoin()
                }
            }
        }
    }.start(wait = true)
}
