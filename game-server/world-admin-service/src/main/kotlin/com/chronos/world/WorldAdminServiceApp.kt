package com.chronos.world

import com.chronos.shared.*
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
data class ClassDto(val code: String, val name: String, val role: String, val baseHp: Int, val baseMp: Int, val weapon: String)

@Serializable
data class ZoneDto(val id: String, val name: String, val minLevel: Int, val maxLevel: Int, val bossName: String, val respawnMinutes: Int)

@Serializable
data class PortalNewsDto(val id: String, val title: String, val category: String, val publishedAt: String, val summary: String)

@Serializable
data class PortalEventDto(val id: String, val name: String, val schedule: String, val zoneId: String, val rewardHint: String)

@Serializable
data class PortalSummaryDto(
    val gameTitle: String,
    val env: String,
    val architecture: String,
    val classes: List<ClassDto>,
    val zones: List<ZoneDto>,
    val news: List<PortalNewsDto>,
    val events: List<PortalEventDto>
)

@Serializable
data class AddDropTableRequest(val monsterId: String, val itemTemplateId: String, val dropRate: Double, val reason: String = "Admin balance update")

@Serializable
data class AdminResultDto(val success: Boolean, val errorCode: String? = null, val message: String)

@Serializable
data class BanUserRequest(val accountId: String, val reason: String)

fun main() {
    val port = System.getenv("SERVER_PORT")?.toIntOrNull() ?: 8084
    val env = System.getenv("APP_ENV") ?: "UAT"
    DatabaseFactory.initSchema()
    println("[world-admin-service] Started on port $port ($env) connected to SQL DB.")
    embeddedServer(Netty, port = port, host = "0.0.0.0") {
        install(ContentNegotiation) { json(Json { ignoreUnknownKeys = true; encodeDefaults = true }) }
        install(CORS) { anyHost(); allowHeader(HttpHeaders.ContentType); allowHeader(HttpHeaders.Authorization) }

        routing {
            get("/health") {
                call.respond(ServiceHealth("UP", "world-admin-service", port, env))
            }

            // Đọc dữ liệu thật từ các bảng SQL: classes, zones, monsters
            get("/api/portal/summary") {
                val classes = DatabaseFactory.withConnection { conn ->
                    val list = mutableListOf<ClassDto>()
                    conn.createStatement().use { st ->
                        val rs = st.executeQuery("SELECT code, name, role, base_hp, base_mp, primary_weapon FROM classes ORDER BY code")
                        while (rs.next()) {
                            list.add(ClassDto(rs.getString("code"), rs.getString("name"), rs.getString("role"), rs.getInt("base_hp"), rs.getInt("base_mp"), rs.getString("primary_weapon")))
                        }
                    }
                    list
                }

                val zones = DatabaseFactory.withConnection { conn ->
                    val list = mutableListOf<ZoneDto>()
                    val sql = """
                        SELECT z.id, z.name, z.min_level, z.max_level,
                               COALESCE(m.name, 'Chưa cấu hình') AS boss_name,
                               COALESCE(m.respawn_seconds / 60, 60) AS respawn_min
                        FROM zones z
                        LEFT JOIN monsters m ON m.zone_id = z.id AND m.tier = 'ZONE_BOSS'
                        ORDER BY z.min_level
                    """.trimIndent()
                    conn.createStatement().use { st ->
                        val rs = st.executeQuery(sql)
                        while (rs.next()) {
                            list.add(ZoneDto(rs.getString("id"), rs.getString("name"), rs.getInt("min_level"), rs.getInt("max_level"), rs.getString("boss_name"), rs.getInt("respawn_min")))
                        }
                    }
                    list
                }

                call.respond(
                    PortalSummaryDto(
                        gameTitle = "Chronos Realm 2D",
                        env = env,
                        architecture = "Microservices (Gateway + Auth + Character/Item + World/Admin + Realtime WS + 14-Table SQL ERD)",
                        classes = classes,
                        zones = zones,
                        news = listOf(
                            PortalNewsDto("N1", "Khai mở hệ thống Microservices & 14 bảng Database ERD", "HỆ THỐNG", "2026-12-10", "Toàn bộ 5 Class, 5 Vùng đất, Trùm Vùng, Bộ Trang Bị và Cây Kỹ Năng Grim Dawn đã kết nối SQL thực tế."),
                            PortalNewsDto("N2", "Độc quyền rơi Đồ Legendary & Mythic từ Trùm Vùng", "LUẬT GAME", "2026-12-09", "Hệ thống tự động kiểm toán mọi vật phẩm hiếm rơi ra và khóa trang bị theo đúng Class.")
                        ),
                        events = listOf(
                            PortalEventDto("E1", "Săn Mộc Tinh Cổ Thụ (Khu 1)", "Mỗi 30 phút", "Z1", "Khiên Mythic Tâm Mộc Bất Diệt (0.15%)"),
                            PortalEventDto("E2", "Đại Chiến Chúa Tể Hư Không", "20:00 Hàng ngày", "Z5", "Vũ Khí Mythic Tối Thượng cho 5 Class (0.15%)")
                        )
                    )
                )
            }

            // Admin API: Cấu hình Drop Table có ràng buộc BR-LOOT-01 (Cấm gán Legendary/Mythic cho quái thường)
            post("/api/admin/drop-tables") {
                val claims = TokenManager.verify(call.request.header(HttpHeaders.Authorization))
                if (claims == null || (claims.role != "ADMIN" && claims.role != "GM")) {
                    return@post call.respond(HttpStatusCode.Forbidden, AdminResultDto(false, "FORBIDDEN", "Chỉ Admin/GM mới có quyền cấu hình Drop Table."))
                }
                val req = call.receive<AddDropTableRequest>()

                val check = DatabaseFactory.withConnection { conn ->
                    val monsterTier = conn.prepareStatement("SELECT tier FROM monsters WHERE id = ?").use { ps ->
                        ps.setString(1, req.monsterId)
                        val rs = ps.executeQuery()
                        if (rs.next()) rs.getString("tier") else null
                    }
                    val itemRarity = conn.prepareStatement("SELECT rarity FROM item_templates WHERE id = ?").use { ps ->
                        ps.setString(1, req.itemTemplateId)
                        val rs = ps.executeQuery()
                        if (rs.next()) rs.getString("rarity") else null
                    }
                    Pair(monsterTier, itemRarity)
                }

                if (check.first == null || check.second == null) {
                    return@post call.respond(HttpStatusCode.NotFound, AdminResultDto(false, "NOT_FOUND", "Không tìm thấy quái vật hoặc mẫu vật phẩm."))
                }

                val tier = MonsterTier.valueOf(check.first!!)
                val rarity = ItemRarity.valueOf(check.second!!)
                if (!LootRuleValidator.canMonsterDrop(tier, rarity)) {
                    return@post call.respond(HttpStatusCode.BadRequest, AdminResultDto(false, "ERR_BOSS_ONLY_LOOT", "Vật phẩm Legendary/Mythic chỉ được phép cấu hình cho Trùm Vùng (ZONE_BOSS)!"))
                }

                val dtId = "DT-${UUID.randomUUID().toString().take(8)}"
                DatabaseFactory.withConnection { conn ->
                    conn.prepareStatement("INSERT INTO drop_tables (id, monster_id, item_template_id, drop_rate, boss_only_validated) VALUES (?, ?, ?, ?, TRUE)").use { ps ->
                        ps.setString(1, dtId)
                        ps.setString(2, req.monsterId)
                        ps.setString(3, req.itemTemplateId)
                        ps.setDouble(4, req.dropRate)
                        ps.executeUpdate()
                    }
                    conn.prepareStatement("INSERT INTO admin_audit_logs (id, admin_account_id, action, target_entity, after_value, reason) VALUES (?, ?, 'ADD_DROP_TABLE', ?, ?, ?)").use { ps ->
                        ps.setString(1, "AUD-${UUID.randomUUID().toString().take(8)}")
                        ps.setString(2, claims.accountId)
                        ps.setString(3, "${req.monsterId}:${req.itemTemplateId}")
                        ps.setString(4, "{\"drop_rate\":${req.dropRate}}")
                        ps.setString(5, req.reason)
                        ps.executeUpdate()
                    }
                }
                call.respond(HttpStatusCode.Created, AdminResultDto(true, message = "Đã cập nhật Drop Table ($dtId) và ghi Audit Log."))
            }

            post("/api/admin/ban") {
                val claims = TokenManager.verify(call.request.header(HttpHeaders.Authorization))
                if (claims == null || (claims.role != "ADMIN" && claims.role != "GM")) {
                    return@post call.respond(HttpStatusCode.Forbidden, AdminResultDto(false, "FORBIDDEN", "Chỉ Admin/GM mới có quyền khóa tài khoản."))
                }
                val req = call.receive<BanUserRequest>()
                DatabaseFactory.withConnection { conn ->
                    conn.prepareStatement("UPDATE accounts SET status = 'BANNED' WHERE id = ?").use { ps ->
                        ps.setString(1, req.accountId)
                        ps.executeUpdate()
                    }
                    conn.prepareStatement("INSERT INTO admin_audit_logs (id, admin_account_id, action, target_entity, after_value, reason) VALUES (?, ?, 'BAN_USER', ?, '{\"status\":\"BANNED\"}', ?)").use { ps ->
                        ps.setString(1, "AUD-${UUID.randomUUID().toString().take(8)}")
                        ps.setString(2, claims.accountId)
                        ps.setString(3, req.accountId)
                        ps.setString(4, req.reason)
                        ps.executeUpdate()
                    }
                }
                call.respond(AdminResultDto(true, message = "Đã khóa tài khoản ${req.accountId} và ghi Audit Log."))
            }
        }
    }.start(wait = true)
}
