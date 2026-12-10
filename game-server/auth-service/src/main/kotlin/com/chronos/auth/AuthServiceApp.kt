package com.chronos.auth

import com.chronos.shared.DatabaseFactory
import com.chronos.shared.TokenManager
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
import kotlinx.serialization.Serializable
import kotlinx.serialization.json.Json
import java.util.UUID

@Serializable
data class ServiceHealth(val status: String, val service: String, val port: Int, val env: String)

@Serializable
data class AuthRequest(val email: String, val password: String)

@Serializable
data class AuthResponse(
    val success: Boolean,
    val token: String? = null,
    val accountId: String? = null,
    val email: String? = null,
    val role: String? = null,
    val message: String
)

fun main() {
    val port = System.getenv("SERVER_PORT")?.toIntOrNull() ?: 8082
    val env = System.getenv("APP_ENV") ?: "UAT"
    DatabaseFactory.initSchema()
    println("[auth-service] Started on port $port ($env) connected to SQL DB.")
    embeddedServer(Netty, port = port, host = "0.0.0.0") {
        install(ContentNegotiation) { json(Json { ignoreUnknownKeys = true; encodeDefaults = true }) }
        install(CORS) { anyHost(); allowHeader(HttpHeaders.ContentType); allowHeader(HttpHeaders.Authorization) }

        routing {
            get("/health") {
                call.respond(ServiceHealth("UP", "auth-service", port, env))
            }

            post("/api/auth/register") {
                val req = call.receive<AuthRequest>()
                val email = req.email.trim().lowercase()
                if (email.isBlank() || req.password.length < 4) {
                    return@post call.respond(HttpStatusCode.BadRequest, AuthResponse(false, message = "Email không hợp lệ hoặc mật khẩu < 4 ký tự."))
                }

                val existing = DatabaseFactory.withConnection { conn ->
                    conn.prepareStatement("SELECT id FROM accounts WHERE email = ?").use { ps ->
                        ps.setString(1, email)
                        ps.executeQuery().next()
                    }
                }
                if (existing) {
                    return@post call.respond(HttpStatusCode.Conflict, AuthResponse(false, message = "Email đã tồn tại trong cơ sở dữ liệu."))
                }

                val newId = "acc-${UUID.randomUUID().toString().take(8)}"
                DatabaseFactory.withConnection { conn ->
                    conn.prepareStatement("INSERT INTO accounts (id, email, password_hash, role, status) VALUES (?, ?, ?, 'PLAYER', 'ACTIVE')").use { ps ->
                        ps.setString(1, newId)
                        ps.setString(2, email)
                        ps.setString(3, req.password)
                        ps.executeUpdate()
                    }
                }
                val token = TokenManager.issue(newId, email, "PLAYER")
                call.respond(HttpStatusCode.Created, AuthResponse(true, token, newId, email, "PLAYER", "Đăng ký tài khoản thành công!"))
            }

            post("/api/auth/login") {
                val req = call.receive<AuthRequest>()
                val email = req.email.trim().lowercase()

                val found = DatabaseFactory.withConnection { conn ->
                    conn.prepareStatement("SELECT id, email, password_hash, role, status FROM accounts WHERE email = ?").use { ps ->
                        ps.setString(1, email)
                        val rs = ps.executeQuery()
                        if (rs.next()) {
                            mapOf(
                                "id" to rs.getString("id"),
                                "email" to rs.getString("email"),
                                "password_hash" to rs.getString("password_hash"),
                                "role" to rs.getString("role"),
                                "status" to rs.getString("status")
                            )
                        } else null
                    }
                }

                if (found == null || found["password_hash"] != req.password) {
                    return@post call.respond(HttpStatusCode.Unauthorized, AuthResponse(false, message = "Sai email hoặc mật khẩu (test: demo@chronos.gg / 123456)."))
                }
                if (found["status"] == "BANNED") {
                    return@post call.respond(HttpStatusCode.Forbidden, AuthResponse(false, message = "Tài khoản đã bị khóa bởi Quản trị viên."))
                }

                val token = TokenManager.issue(found["id"]!!, found["email"]!!, found["role"]!!)
                call.respond(AuthResponse(true, token, found["id"], found["email"], found["role"], "Đăng nhập thành công!"))
            }

            get("/api/auth/me") {
                val claims = TokenManager.verify(call.request.header(HttpHeaders.Authorization))
                    ?: return@get call.respond(HttpStatusCode.Unauthorized, AuthResponse(false, message = "Token không hợp lệ hoặc đã hết hạn."))
                call.respond(AuthResponse(true, accountId = claims.accountId, email = claims.email, role = claims.role, message = "OK"))
            }
        }
    }.start(wait = true)
}
