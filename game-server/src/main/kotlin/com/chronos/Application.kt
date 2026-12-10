package com.chronos

import com.chronos.domain.*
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
import kotlinx.serialization.Serializable
import kotlinx.serialization.encodeToString
import kotlinx.serialization.json.Json
import java.time.Duration
import java.util.UUID
import java.util.concurrent.ConcurrentHashMap

@Serializable
data class HealthResponse(val status: String, val env: String, val service: String, val onlinePlayers: Int)

@Serializable
data class PortalNews(val id: String, val title: String, val category: String, val publishedAt: String, val summary: String)

@Serializable
data class PortalEvent(val id: String, val name: String, val schedule: String, val zoneId: String, val rewardHint: String)

@Serializable
data class ClassOverview(val code: String, val name: String, val role: String, val baseHp: Int, val baseMp: Int, val weapon: String)

@Serializable
data class PortalSummaryResponse(
    val gameTitle: String,
    val env: String,
    val classes: List<ClassOverview>,
    val zones: List<ZoneInfo>,
    val news: List<PortalNews>,
    val events: List<PortalEvent>
)

@Serializable
data class AuthRequest(val email: String, val password: String)

@Serializable
data class AuthResponse(val success: Boolean, val token: String? = null, val email: String? = null, val message: String)

@Serializable
data class CreateCharacterRequest(val name: String, val classCode: CharacterClass)

@Serializable
data class CharacterState(
    val id: String,
    val accountEmail: String,
    val name: String,
    val classCode: CharacterClass,
    var level: Int = 1,
    var masteryPoints: Int = 1,
    var unspentSkillPoints: Int = 3,
    var unspentAttrPoints: Int = 3,
    var currentZoneId: String = "Z1",
    var x: Int = 120,
    var y: Int = 340,
    val inventory: MutableList<EquipmentItem> = mutableListOf()
)

@Serializable
data class TravelRequest(val zoneId: String)

@Serializable
data class TravelResponse(
    val success: Boolean,
    val zone: ZoneInfo? = null,
    val suppression: ZoneSuppression? = null,
    val message: String
)

@Serializable
data class EquipRequest(val itemInstanceId: String)

@Serializable
data class WsEnvelope(
    val type: String,
    val sender: String = "SYSTEM",
    val zoneId: String = "Z1",
    val x: Int = 0,
    val y: Int = 0,
    val classCode: String = "",
    val text: String = ""
)

val ZONES_CATALOG = listOf(
    ZoneInfo("Z1", "Rừng Nguyên Sinh", 1, 12, "Mộc Tinh Cổ Thụ", 30),
    ZoneInfo("Z2", "Đầm Lầy Độc Tố", 13, 25, "Xà Vương Đầm Lầy", 45),
    ZoneInfo("Z3", "Hẻm Núi Dung Nham", 26, 38, "Hỏa Long Thiết Giáp", 60),
    ZoneInfo("Z4", "Phế Tích Băng Giá", 39, 50, "Nữ Hoàng Băng Giá", 90),
    ZoneInfo("Z5", "Vực Thẳm Hắc Ám", 51, 60, "Chúa Tể Hư Không", 120)
)

fun main() {
    val port = System.getenv("SERVER_PORT")?.toIntOrNull() ?: 8081
    val appEnv = System.getenv("APP_ENV") ?: "UAT"
    println("Starting Chronos Realm 2D Game Server [$appEnv] on port $port...")
    embeddedServer(Netty, port = port, host = "0.0.0.0") {
        configureChronosServer(appEnv)
    }.start(wait = true)
}

fun Application.configureChronosServer(appEnv: String) {
    val jsonCodec = Json { ignoreUnknownKeys = true; encodeDefaults = true }

    install(ContentNegotiation) {
        json(jsonCodec)
    }
    install(CORS) {
        anyHost()
        allowHeader(HttpHeaders.ContentType)
        allowHeader(HttpHeaders.Authorization)
        allowMethod(HttpMethod.Get)
        allowMethod(HttpMethod.Post)
        allowMethod(HttpMethod.Options)
    }
    install(WebSockets) {
        pingPeriod = Duration.ofSeconds(15)
        timeout = Duration.ofSeconds(30)
    }

    // In-memory UAT/MVP state store (ready to swap to PostgreSQL + Redis repository)
    val accounts = ConcurrentHashMap<String, String>()
    val tokens = ConcurrentHashMap<String, String>() // token -> email
    val characters = ConcurrentHashMap<String, CharacterState>()
    val wsSessions = ConcurrentHashMap<String, DefaultWebSocketServerSession>()

    // Seed default demo account for instant UAT testing
    accounts["demo@chronos.gg"] = "123456"
    val demoCharId = "char-demo-assassin"
    characters[demoCharId] = CharacterState(
        id = demoCharId,
        accountEmail = "demo@chronos.gg",
        name = "ShadowSon",
        classCode = CharacterClass.ASSASSIN,
        level = 10,
        masteryPoints = 10,
        unspentSkillPoints = 6,
        unspentAttrPoints = 6,
        currentZoneId = "Z1",
        inventory = mutableListOf(
            EquipmentItem("itm-1", "ITM-COM-Z1-ASN", "Song Chủy Thủ Tân Thủ", "WEAPON", ItemRarity.COMMON, CharacterClass.ASSASSIN, 1, true),
            EquipmentItem("itm-2", "ITM-LEG-Z2-ASN", "Nanh Xà Vương", "WEAPON", ItemRarity.LEGENDARY, CharacterClass.ASSASSIN, 10, false),
            EquipmentItem("itm-3", "ITM-MYT-Z1-KNT", "Tâm Mộc Bất Diệt (Khiên)", "OFFHAND", ItemRarity.MYTHIC, CharacterClass.KNIGHT, 10, false)
        )
    )

    fun resolveEmail(call: ApplicationCall): String? {
        val raw = call.request.header(HttpHeaders.Authorization) ?: return null
        val token = raw.removePrefix("Bearer ").trim()
        return tokens[token]
    }

    routing {
        get("/health") {
            call.respond(HealthResponse("UP", appEnv, "chronos-game-server", wsSessions.size))
        }

        get("/api/portal/summary") {
            call.respond(
                PortalSummaryResponse(
                    gameTitle = "Chronos Realm 2D",
                    env = appEnv,
                    classes = CharacterClass.entries.map {
                        ClassOverview(it.name, it.displayName, it.role, it.baseHp, it.baseMp, it.primaryWeapon)
                    },
                    zones = ZONES_CATALOG,
                    news = listOf(
                        PortalNews("N1", "Khai mở máy chủ UAT — Trải nghiệm 5 Hệ phái & Cây Kỹ năng Grim Dawn", "THÔNG BÁO", "2026-12-10", "Thử nghiệm Đấu Sĩ, Pháp Sư, Hiệp Sĩ, Healer, Sát Thủ ngay trên trình duyệt."),
                        PortalNews("N2", "Cập nhật Hệ thống Suy Yếu Vượt Cấp & Đồ Mythic Độc Quyền Trùm Vùng", "CẬP NHẬT", "2026-12-09", "Trang bị Legendary & Mythic chỉ rơi từ 5 Trùm Vùng và khóa chặt theo từng Class.")
                    ),
                    events = listOf(
                        PortalEvent("E1", "Săn Mộc Tinh Cổ Thụ (Khu 1)", "Mỗi 30 phút", "Z1", "Cơ hội rơi Khiên Mythic Tâm Mộc Bất Diệt (0.15%)"),
                        PortalEvent("E2", "Đại Chiến Chúa Tể Hư Không", "20:00 Hàng ngày", "Z5", "Rơi Bộ Vũ Khí Mythic Tối Thượng cho cả 5 Class")
                    )
                )
            )
        }

        post("/api/auth/register") {
            val req = call.receive<AuthRequest>()
            val email = req.email.trim().lowercase()
            if (email.isBlank() || req.password.length < 4) {
                return@post call.respond(HttpStatusCode.BadRequest, AuthResponse(false, message = "Email không hợp lệ hoặc mật khẩu < 4 ký tự."))
            }
            if (accounts.containsKey(email)) {
                return@post call.respond(HttpStatusCode.Conflict, AuthResponse(false, message = "Email đã tồn tại."))
            }
            accounts[email] = req.password
            val token = "tok-${UUID.randomUUID()}"
            tokens[token] = email
            call.respond(AuthResponse(true, token, email, "Đăng ký thành công!"))
        }

        post("/api/auth/login") {
            val req = call.receive<AuthRequest>()
            val email = req.email.trim().lowercase()
            val stored = accounts[email]
            if (stored == null || stored != req.password) {
                return@post call.respond(HttpStatusCode.Unauthorized, AuthResponse(false, message = "Sai email hoặc mật khẩu (tài khoản test: demo@chronos.gg / 123456)."))
            }
            val token = "tok-${UUID.randomUUID()}"
            tokens[token] = email
            call.respond(AuthResponse(true, token, email, "Đăng nhập thành công!"))
        }

        get("/api/characters") {
            val email = resolveEmail(call)
                ?: return@get call.respond(HttpStatusCode.Unauthorized, mapOf("error" to "UNAUTHORIZED"))
            val list = characters.values.filter { it.accountEmail == email }
            call.respond(list)
        }

        post("/api/characters") {
            val email = resolveEmail(call)
                ?: return@post call.respond(HttpStatusCode.Unauthorized, mapOf("error" to "UNAUTHORIZED"))
            val existing = characters.values.filter { it.accountEmail == email }
            if (existing.size >= 5) {
                return@post call.respond(HttpStatusCode.BadRequest, mapOf("error" to "MAX_CHARACTERS_REACHED", "message" to "Đã đạt tối đa 5 nhân vật/tài khoản."))
            }
            val req = call.receive<CreateCharacterRequest>()
            val newId = "char-${UUID.randomUUID().toString().take(8)}"
            val created = CharacterState(
                id = newId,
                accountEmail = email,
                name = req.name.trim(),
                classCode = req.classCode,
                level = 1,
                inventory = mutableListOf(
                    EquipmentItem("itm-${UUID.randomUUID().toString().take(6)}", "ITM-STARTER-${req.classCode.name}", "Vũ Khí Tân Thủ (${req.classCode.displayName})", "WEAPON", ItemRarity.COMMON, req.classCode, 1, true)
                )
            )
            characters[newId] = created
            call.respond(HttpStatusCode.Created, created)
        }

        post("/api/characters/{id}/travel") {
            val email = resolveEmail(call)
                ?: return@post call.respond(HttpStatusCode.Unauthorized, TravelResponse(false, message = "Chưa đăng nhập."))
            val charId = call.parameters["id"]
            val ch = characters[charId]
            if (ch == null || ch.accountEmail != email) {
                return@post call.respond(HttpStatusCode.NotFound, TravelResponse(false, message = "Không tìm thấy nhân vật."))
            }
            val req = call.receive<TravelRequest>()
            val zone = ZONES_CATALOG.find { it.id == req.zoneId }
                ?: return@post call.respond(HttpStatusCode.BadRequest, TravelResponse(false, message = "Vùng đất không tồn tại."))

            ch.currentZoneId = zone.id
            val suppression = ZoneSuppressionCalculator.calculate(ch.level, zone.minLevel)
            val msg = if (suppression.active) {
                "Đã vào ${zone.name} — CẢNH BÁO ÁP LỰC VÙNG ĐẤT (${suppression.tier}): -${suppression.damageReductionPct}% Sát thương, +${suppression.damageTakenIncreasePct}% Sát thương nhận vào!"
            } else {
                "Đã di chuyển an toàn vào ${zone.name} (Không có hiệu ứng suy yếu)."
            }
            call.respond(TravelResponse(true, zone, suppression, msg))
        }

        post("/api/characters/{id}/equip") {
            val email = resolveEmail(call)
                ?: return@post call.respond(HttpStatusCode.Unauthorized, EquipResult(false, "UNAUTHORIZED", "Chưa đăng nhập."))
            val charId = call.parameters["id"]
            val ch = characters[charId]
            if (ch == null || ch.accountEmail != email) {
                return@post call.respond(HttpStatusCode.NotFound, EquipResult(false, "NOT_FOUND", "Không tìm thấy nhân vật."))
            }
            val req = call.receive<EquipRequest>()
            val item = ch.inventory.find { it.instanceId == req.itemInstanceId }
                ?: return@post call.respond(HttpStatusCode.NotFound, EquipResult(false, "ITEM_NOT_FOUND", "Vật phẩm không tồn tại trong túi đồ."))

            val result = EquipmentValidator.validateEquip(ch.classCode, ch.level, item)
            if (result.success) {
                ch.inventory.filter { it.slot == item.slot }.forEach { it.equipped = false }
                item.equipped = true
            }
            val status = if (result.success) HttpStatusCode.OK else HttpStatusCode.BadRequest
            call.respond(status, result)
        }

        webSocket("/ws/game") {
            val sessionId = UUID.randomUUID().toString().take(8)
            wsSessions[sessionId] = this
            try {
                send(Frame.Text(jsonCodec.encodeToString(WsEnvelope(type = "CONNECTED", text = "Chào mừng tới Chronos Realm 2D [$appEnv]!"))))
                for (frame in incoming) {
                    if (frame is Frame.Text) {
                        val raw = frame.readText()
                        // Broadcast movement / skill / chat to all connected clients in MVP Zone
                        wsSessions.values.forEach { peer ->
                            try {
                                peer.send(Frame.Text(raw))
                            } catch (_: Exception) {}
                        }
                    }
                }
            } finally {
                wsSessions.remove(sessionId)
            }
        }
    }
}
