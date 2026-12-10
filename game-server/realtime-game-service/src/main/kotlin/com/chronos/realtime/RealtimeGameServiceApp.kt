package com.chronos.realtime

import io.ktor.http.*
import io.ktor.serialization.kotlinx.json.*
import io.ktor.server.application.*
import io.ktor.server.engine.*
import io.ktor.server.netty.*
import io.ktor.server.plugins.contentnegotiation.*
import io.ktor.server.plugins.cors.routing.*
import io.ktor.server.response.*
import io.ktor.server.routing.*
import io.ktor.server.websocket.*
import io.ktor.websocket.*
import kotlinx.serialization.Serializable
import kotlinx.serialization.encodeToString
import kotlinx.serialization.json.Json
import java.time.Duration
import java.util.UUID
import java.util.concurrent.ConcurrentHashMap

@Serializable
data class RealtimeHealth(val status: String, val service: String, val port: Int, val env: String, val connectedPeers: Int)

@Serializable
data class WsEvent(val type: String, val sender: String = "SYSTEM", val zoneId: String = "Z1", val x: Int = 0, val y: Int = 0, val classCode: String = "", val text: String = "")

fun main() {
    val port = System.getenv("SERVER_PORT")?.toIntOrNull() ?: 8085
    val env = System.getenv("APP_ENV") ?: "UAT"
    val jsonCodec = Json { ignoreUnknownKeys = true; encodeDefaults = true }
    val sessions = ConcurrentHashMap<String, DefaultWebSocketServerSession>()

    println("[realtime-game-service] Started WebSocket Engine on port $port ($env).")
    embeddedServer(Netty, port = port, host = "0.0.0.0") {
        install(ContentNegotiation) { json(jsonCodec) }
        install(CORS) { anyHost() }
        install(WebSockets) {
            pingPeriod = Duration.ofSeconds(15)
            timeout = Duration.ofSeconds(30)
        }

        routing {
            get("/health") {
                call.respond(RealtimeHealth("UP", "realtime-game-service", port, env, sessions.size))
            }

            webSocket("/ws/game") {
                val sid = UUID.randomUUID().toString().take(8)
                sessions[sid] = this
                try {
                    send(Frame.Text(jsonCodec.encodeToString(WsEvent("CONNECTED", text = "Đã kết nối Realtime Game Microservice (:8085)!"))))
                    for (frame in incoming) {
                        if (frame is Frame.Text) {
                            val raw = frame.readText()
                            sessions.values.forEach { peer ->
                                try { peer.send(Frame.Text(raw)) } catch (_: Exception) {}
                            }
                        }
                    }
                } finally {
                    sessions.remove(sid)
                }
            }
        }
    }.start(wait = true)
}
