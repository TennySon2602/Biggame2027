package com.chronos.character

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
import java.sql.Connection
import java.util.UUID

@Serializable
data class ServiceHealth(val status: String, val service: String, val port: Int, val env: String)

@Serializable
data class ItemDto(
    val instanceId: String,
    val templateId: String,
    val name: String,
    val slot: String,
    val rarity: String,
    val requiredClass: String?,
    val requiredLevel: Int,
    val setId: String?,
    val enhanceLevel: Int,
    val equipped: Boolean
)

@Serializable
data class ActiveSetBonusDto(val setId: String, val setName: String, val equippedPieces: Int, val activeMilestones: List<Int>)

@Serializable
data class CharacterSkillDto(val skillId: String, val name: String, val nodeType: String, val allocatedRank: Int, val maxRank: Int, val isActiveExclusive: Boolean)

@Serializable
data class CharacterDto(
    val id: String,
    val name: String,
    val classCode: String,
    val level: Int,
    val masteryPoints: Int,
    val unspentAttrPoints: Int,
    val unspentSkillPoints: Int,
    val currentZoneId: String,
    val gold: Long,
    val inventory: List<ItemDto>,
    val skills: List<CharacterSkillDto>,
    val activeSets: List<ActiveSetBonusDto>
)

@Serializable
data class CreateCharacterRequest(val name: String, val classCode: CharacterClass)

@Serializable
data class TravelRequest(val zoneId: String)

@Serializable
data class TravelResponse(val success: Boolean, val zoneName: String? = null, val suppression: ZoneSuppression? = null, val message: String)

@Serializable
data class EquipRequest(val itemInstanceId: String)

@Serializable
data class EquipResponse(val success: Boolean, val errorCode: String? = null, val message: String, val activeSets: List<ActiveSetBonusDto> = emptyList())

@Serializable
data class AllocateSkillRequest(val skillId: String? = null, val addMasteryPoints: Int = 0)

@Serializable
data class SimpleResult(val success: Boolean, val errorCode: String? = null, val message: String)

fun loadCharacterDto(conn: Connection, charId: String): CharacterDto? {
    val base = conn.prepareStatement(
        "SELECT id, name, class_code, level, mastery_points, unspent_attr_points, unspent_skill_points, current_zone_id, gold FROM characters WHERE id = ?"
    ).use { ps ->
        ps.setString(1, charId)
        val rs = ps.executeQuery()
        if (!rs.next()) return null
        mapOf(
            "id" to rs.getString("id"),
            "name" to rs.getString("name"),
            "class_code" to rs.getString("class_code"),
            "level" to rs.getInt("level"),
            "mastery_points" to rs.getInt("mastery_points"),
            "unspent_attr_points" to rs.getInt("unspent_attr_points"),
            "unspent_skill_points" to rs.getInt("unspent_skill_points"),
            "current_zone_id" to rs.getString("current_zone_id"),
            "gold" to rs.getLong("gold")
        )
    }

    val items = mutableListOf<ItemDto>()
    conn.prepareStatement(
        """
        SELECT ii.id, ii.item_template_id, it.name, it.slot, it.rarity, it.required_class, it.required_level, it.set_id, ii.enhance_level, ii.location
        FROM item_instances ii
        JOIN item_templates it ON it.id = ii.item_template_id
        WHERE ii.owner_character_id = ?
        ORDER BY CASE WHEN ii.location = 'EQUIPPED' THEN 0 ELSE 1 END, it.required_level DESC
        """.trimIndent()
    ).use { ps ->
        ps.setString(1, charId)
        val rs = ps.executeQuery()
        while (rs.next()) {
            items.add(
                ItemDto(
                    instanceId = rs.getString("id"),
                    templateId = rs.getString("item_template_id"),
                    name = rs.getString("name"),
                    slot = rs.getString("slot"),
                    rarity = rs.getString("rarity"),
                    requiredClass = rs.getString("required_class"),
                    requiredLevel = rs.getInt("required_level"),
                    setId = rs.getString("set_id"),
                    enhanceLevel = rs.getInt("enhance_level"),
                    equipped = rs.getString("location") == "EQUIPPED"
                )
            )
        }
    }

    val skills = mutableListOf<CharacterSkillDto>()
    conn.prepareStatement(
        """
        SELECT cs.skill_id, sd.name, sd.node_type, cs.allocated_rank, sd.max_rank, cs.is_active_exclusive
        FROM character_skills cs
        JOIN skill_definitions sd ON sd.id = cs.skill_id
        WHERE cs.character_id = ?
        """.trimIndent()
    ).use { ps ->
        ps.setString(1, charId)
        val rs = ps.executeQuery()
        while (rs.next()) {
            skills.add(
                CharacterSkillDto(
                    rs.getString("skill_id"),
                    rs.getString("name"),
                    rs.getString("node_type"),
                    rs.getInt("allocated_rank"),
                    rs.getInt("max_rank"),
                    rs.getBoolean("is_active_exclusive")
                )
            )
        }
    }

    val activeSets = computeActiveSets(conn, items)

    return CharacterDto(
        id = base["id"] as String,
        name = base["name"] as String,
        classCode = base["class_code"] as String,
        level = base["level"] as Int,
        masteryPoints = base["mastery_points"] as Int,
        unspentAttrPoints = base["unspent_attr_points"] as Int,
        unspentSkillPoints = base["unspent_skill_points"] as Int,
        currentZoneId = base["current_zone_id"] as String,
        gold = base["gold"] as Long,
        inventory = items,
        skills = skills,
        activeSets = activeSets
    )
}

fun computeActiveSets(conn: Connection, items: List<ItemDto>): List<ActiveSetBonusDto> {
    val equippedCounts = items.filter { it.equipped && it.setId != null }.groupingBy { it.setId!! }.eachCount()
    val result = mutableListOf<ActiveSetBonusDto>()
    for ((setId, count) in equippedCounts) {
        val setName = conn.prepareStatement("SELECT name FROM item_sets WHERE id = ?").use { ps ->
            ps.setString(1, setId)
            val rs = ps.executeQuery()
            if (rs.next()) rs.getString("name") else setId
        }
        val milestones = mutableListOf<Int>()
        conn.prepareStatement("SELECT required_pieces FROM item_set_bonuses WHERE set_id = ? AND required_pieces <= ? ORDER BY required_pieces").use { ps ->
            ps.setString(1, setId)
            ps.setInt(2, count)
            val rs = ps.executeQuery()
            while (rs.next()) milestones.add(rs.getInt("required_pieces"))
        }
        result.add(ActiveSetBonusDto(setId, setName, count, milestones))
    }
    return result
}

fun main() {
    val port = System.getenv("SERVER_PORT")?.toIntOrNull() ?: 8083
    val env = System.getenv("APP_ENV") ?: "UAT"
    DatabaseFactory.initSchema()
    println("[character-item-service] Started on port $port ($env) connected to SQL DB.")
    embeddedServer(Netty, port = port, host = "0.0.0.0") {
        install(ContentNegotiation) { json(Json { ignoreUnknownKeys = true; encodeDefaults = true }) }
        install(CORS) { anyHost(); allowHeader(HttpHeaders.ContentType); allowHeader(HttpHeaders.Authorization) }

        routing {
            get("/health") {
                call.respond(ServiceHealth("UP", "character-item-service", port, env))
            }

            get("/api/characters") {
                val claims = TokenManager.verify(call.request.header(HttpHeaders.Authorization))
                    ?: return@get call.respond(HttpStatusCode.Unauthorized, SimpleResult(false, "UNAUTHORIZED", "Chưa đăng nhập."))

                val list = DatabaseFactory.withConnection { conn ->
                    val ids = mutableListOf<String>()
                    conn.prepareStatement("SELECT id FROM characters WHERE account_id = ? ORDER BY created_at").use { ps ->
                        ps.setString(1, claims.accountId)
                        val rs = ps.executeQuery()
                        while (rs.next()) ids.add(rs.getString("id"))
                    }
                    ids.mapNotNull { loadCharacterDto(conn, it) }
                }
                call.respond(list)
            }

            post("/api/characters") {
                val claims = TokenManager.verify(call.request.header(HttpHeaders.Authorization))
                    ?: return@post call.respond(HttpStatusCode.Unauthorized, SimpleResult(false, "UNAUTHORIZED", "Chưa đăng nhập."))
                val req = call.receive<CreateCharacterRequest>()
                val charName = req.name.trim()
                if (charName.length !in 3..16) {
                    return@post call.respond(HttpStatusCode.BadRequest, SimpleResult(false, "INVALID_NAME", "Tên nhân vật phải từ 3–16 ký tự."))
                }

                val created = DatabaseFactory.withConnection { conn ->
                    conn.autoCommit = false
                    try {
                        val count = conn.prepareStatement("SELECT COUNT(*) FROM characters WHERE account_id = ?").use { ps ->
                            ps.setString(1, claims.accountId)
                            val rs = ps.executeQuery(); rs.next(); rs.getInt(1)
                        }
                        if (count >= 5) {
                            conn.rollback()
                            return@withConnection null
                        }
                        val charId = "char-${UUID.randomUUID().toString().take(8)}"
                        conn.prepareStatement(
                            "INSERT INTO characters (id, account_id, class_code, name, level, current_zone_id) VALUES (?, ?, ?, ?, 1, 'Z1')"
                        ).use { ps ->
                            ps.setString(1, charId)
                            ps.setString(2, claims.accountId)
                            ps.setString(3, req.classCode.name)
                            ps.setString(4, charName)
                            ps.executeUpdate()
                        }
                        val starterMap = mapOf(
                            CharacterClass.FIGHTER to "ITM-COM-Z1-FGT",
                            CharacterClass.MAGE to "ITM-COM-Z1-MGE",
                            CharacterClass.KNIGHT to "ITM-COM-Z1-KNT",
                            CharacterClass.HEALER to "ITM-COM-Z1-HLR",
                            CharacterClass.ASSASSIN to "ITM-COM-Z1-ASN"
                        )
                        conn.prepareStatement(
                            "INSERT INTO item_instances (id, item_template_id, owner_character_id, owner_account_id, location, equipped_slot) VALUES (?, ?, ?, ?, 'EQUIPPED', 'WEAPON')"
                        ).use { ps ->
                            ps.setString(1, "itm-${UUID.randomUUID().toString().take(8)}")
                            ps.setString(2, starterMap[req.classCode]!!)
                            ps.setString(3, charId)
                            ps.setString(4, claims.accountId)
                            ps.executeUpdate()
                        }
                        conn.commit()
                        loadCharacterDto(conn, charId)
                    } catch (e: Exception) {
                        conn.rollback()
                        throw e
                    }
                }
                if (created == null) {
                    return@post call.respond(HttpStatusCode.BadRequest, SimpleResult(false, "MAX_CHARACTERS_REACHED", "Đã đạt tối đa 5 nhân vật/tài khoản."))
                }
                call.respond(HttpStatusCode.Created, created)
            }

            post("/api/characters/{id}/travel") {
                val claims = TokenManager.verify(call.request.header(HttpHeaders.Authorization))
                    ?: return@post call.respond(HttpStatusCode.Unauthorized, TravelResponse(false, message = "Chưa đăng nhập."))
                val charId = call.parameters["id"]!!
                val req = call.receive<TravelRequest>()

                val response = DatabaseFactory.withConnection { conn ->
                    val charLevel = conn.prepareStatement("SELECT level FROM characters WHERE id = ? AND account_id = ?").use { ps ->
                        ps.setString(1, charId); ps.setString(2, claims.accountId)
                        val rs = ps.executeQuery()
                        if (rs.next()) rs.getInt("level") else null
                    } ?: return@withConnection TravelResponse(false, message = "Không tìm thấy nhân vật.")

                    val zoneRow = conn.prepareStatement("SELECT name, min_level FROM zones WHERE id = ?").use { ps ->
                        ps.setString(1, req.zoneId)
                        val rs = ps.executeQuery()
                        if (rs.next()) Pair(rs.getString("name"), rs.getInt("min_level")) else null
                    } ?: return@withConnection TravelResponse(false, message = "Vùng đất không tồn tại.")

                    conn.prepareStatement("UPDATE characters SET current_zone_id = ? WHERE id = ?").use { ps ->
                        ps.setString(1, req.zoneId); ps.setString(2, charId)
                        ps.executeUpdate()
                    }
                    val supp = ZoneSuppressionCalculator.calculate(charLevel, zoneRow.second)
                    val msg = if (supp.active) {
                        "Đã vào ${zoneRow.first} — ÁP LỰC VÙNG ĐẤT (${supp.tier}): -${supp.damageReductionPct}% DMG, +${supp.damageTakenIncreasePct}% DMG Nhận!"
                    } else {
                        "Đã di chuyển an toàn vào ${zoneRow.first} (Không suy yếu)."
                    }
                    TravelResponse(true, zoneRow.first, supp, msg)
                }
                call.respond(if (response.success) HttpStatusCode.OK else HttpStatusCode.BadRequest, response)
            }

            post("/api/characters/{id}/equip") {
                val claims = TokenManager.verify(call.request.header(HttpHeaders.Authorization))
                    ?: return@post call.respond(HttpStatusCode.Unauthorized, EquipResponse(false, "UNAUTHORIZED", "Chưa đăng nhập."))
                val charId = call.parameters["id"]!!
                val req = call.receive<EquipRequest>()

                val response = DatabaseFactory.withConnection { conn ->
                    conn.autoCommit = false
                    try {
                        val ch = conn.prepareStatement("SELECT class_code, level FROM characters WHERE id = ? AND account_id = ?").use { ps ->
                            ps.setString(1, charId); ps.setString(2, claims.accountId)
                            val rs = ps.executeQuery()
                            if (rs.next()) Pair(CharacterClass.valueOf(rs.getString("class_code")), rs.getInt("level")) else null
                        } ?: run { conn.rollback(); return@withConnection EquipResponse(false, "NOT_FOUND", "Không tìm thấy nhân vật.") }

                        val itm = conn.prepareStatement(
                            """
                            SELECT it.name, it.slot, it.required_class, it.required_level
                            FROM item_instances ii
                            JOIN item_templates it ON it.id = ii.item_template_id
                            WHERE ii.id = ? AND ii.owner_character_id = ?
                            """.trimIndent()
                        ).use { ps ->
                            ps.setString(1, req.itemInstanceId); ps.setString(2, charId)
                            val rs = ps.executeQuery()
                            if (rs.next()) {
                                val rc = rs.getString("required_class")?.let { CharacterClass.valueOf(it) }
                                Triple(rs.getString("name"), rs.getString("slot"), Pair(rc, rs.getInt("required_level")))
                            } else null
                        } ?: run { conn.rollback(); return@withConnection EquipResponse(false, "ITEM_NOT_FOUND", "Vật phẩm không có trong túi đồ.") }

                        val validation = EquipmentValidator.validateEquip(ch.first, ch.second, itm.first, itm.third.first, itm.third.second)
                        if (!validation.success) {
                            conn.rollback()
                            return@withConnection EquipResponse(false, validation.errorCode, validation.message)
                        }

                        // Unequip existing item in same slot, equip new item (ACID)
                        conn.prepareStatement("UPDATE item_instances SET location = 'INVENTORY', equipped_slot = NULL WHERE owner_character_id = ? AND equipped_slot = ?").use { ps ->
                            ps.setString(1, charId); ps.setString(2, itm.second); ps.executeUpdate()
                        }
                        conn.prepareStatement("UPDATE item_instances SET location = 'EQUIPPED', equipped_slot = ? WHERE id = ?").use { ps ->
                            ps.setString(1, itm.second); ps.setString(2, req.itemInstanceId); ps.executeUpdate()
                        }
                        conn.commit()
                        val updatedChar = loadCharacterDto(conn, charId)
                        EquipResponse(true, message = validation.message, activeSets = updatedChar?.activeSets ?: emptyList())
                    } catch (e: Exception) {
                        conn.rollback()
                        throw e
                    }
                }
                call.respond(if (response.success) HttpStatusCode.OK else HttpStatusCode.BadRequest, response)
            }

            // Grim Dawn Skill / Mastery Allocation API
            post("/api/characters/{id}/skills") {
                val claims = TokenManager.verify(call.request.header(HttpHeaders.Authorization))
                    ?: return@post call.respond(HttpStatusCode.Unauthorized, SimpleResult(false, "UNAUTHORIZED", "Chưa đăng nhập."))
                val charId = call.parameters["id"]!!
                val req = call.receive<AllocateSkillRequest>()

                val res = DatabaseFactory.withConnection { conn ->
                    conn.autoCommit = false
                    try {
                        val row = conn.prepareStatement("SELECT class_code, mastery_points, unspent_skill_points FROM characters WHERE id = ? AND account_id = ?").use { ps ->
                            ps.setString(1, charId); ps.setString(2, claims.accountId)
                            val rs = ps.executeQuery()
                            if (rs.next()) Triple(rs.getString("class_code"), rs.getInt("mastery_points"), rs.getInt("unspent_skill_points")) else null
                        } ?: run { conn.rollback(); return@withConnection SimpleResult(false, "NOT_FOUND", "Không tìm thấy nhân vật.") }

                        var mastery = row.second
                        var unspent = row.third

                        if (req.addMasteryPoints > 0) {
                            if (req.addMasteryPoints > unspent || mastery + req.addMasteryPoints > 50) {
                                conn.rollback()
                                return@withConnection SimpleResult(false, "ERR_INVALID_MASTERY", "Không đủ điểm kỹ năng hoặc vượt mức Mastery tối đa 50.")
                            }
                            mastery += req.addMasteryPoints
                            unspent -= req.addMasteryPoints
                            conn.prepareStatement("UPDATE characters SET mastery_points = ?, unspent_skill_points = ? WHERE id = ?").use { ps ->
                                ps.setInt(1, mastery); ps.setInt(2, unspent); ps.setString(3, charId); ps.executeUpdate()
                            }
                        }

                        if (!req.skillId.isNullOrBlank()) {
                            if (unspent < 1) {
                                conn.rollback()
                                return@withConnection SimpleResult(false, "ERR_NO_SKILL_POINTS", "Không đủ điểm kỹ năng.")
                            }
                            val skillDef = conn.prepareStatement("SELECT class_code, parent_skill_id, node_type, required_mastery, max_rank FROM skill_definitions WHERE id = ?").use { ps ->
                                ps.setString(1, req.skillId)
                                val rs = ps.executeQuery()
                                if (rs.next()) mapOf(
                                    "class_code" to rs.getString("class_code"),
                                    "parent_skill_id" to rs.getString("parent_skill_id"),
                                    "node_type" to rs.getString("node_type"),
                                    "required_mastery" to rs.getInt("required_mastery"),
                                    "max_rank" to rs.getInt("max_rank")
                                ) else null
                            } ?: run { conn.rollback(); return@withConnection SimpleResult(false, "ERR_SKILL_NOT_FOUND", "Không tìm thấy kỹ năng.") }

                            if (skillDef["class_code"] != row.first) {
                                conn.rollback()
                                return@withConnection SimpleResult(false, "ERR_SKILL_CLASS_MISMATCH", "Kỹ năng không thuộc Class nhân vật!")
                            }
                            if (mastery < (skillDef["required_mastery"] as Int)) {
                                conn.rollback()
                                return@withConnection SimpleResult(false, "ERR_MASTERY_TOO_LOW", "Cần tối thiểu ${skillDef["required_mastery"]} điểm Mastery!")
                            }

                            val currentRank = conn.prepareStatement("SELECT allocated_rank FROM character_skills WHERE character_id = ? AND skill_id = ?").use { ps ->
                                ps.setString(1, charId); ps.setString(2, req.skillId)
                                val rs = ps.executeQuery()
                                if (rs.next()) rs.getInt("allocated_rank") else 0
                            }
                            if (currentRank >= (skillDef["max_rank"] as Int)) {
                                conn.rollback()
                                return@withConnection SimpleResult(false, "ERR_SKILL_MAXED", "Kỹ năng đã đạt cấp tối đa.")
                            }
                            if (currentRank == 0) {
                                conn.prepareStatement("INSERT INTO character_skills (character_id, skill_id, allocated_rank, is_active_exclusive) VALUES (?, ?, 1, ?)").use { ps ->
                                    ps.setString(1, charId); ps.setString(2, req.skillId); ps.setBoolean(3, skillDef["node_type"] == "EXCLUSIVE"); ps.executeUpdate()
                                }
                            } else {
                                conn.prepareStatement("UPDATE character_skills SET allocated_rank = ? WHERE character_id = ? AND skill_id = ?").use { ps ->
                                    ps.setInt(1, currentRank + 1); ps.setString(2, charId); ps.setString(3, req.skillId); ps.executeUpdate()
                                }
                            }
                            unspent -= 1
                            conn.prepareStatement("UPDATE characters SET unspent_skill_points = ? WHERE id = ?").use { ps ->
                                ps.setInt(1, unspent); ps.setString(2, charId); ps.executeUpdate()
                            }
                        }

                        conn.commit()
                        SimpleResult(true, message = "Cập nhật Mastery ($mastery/50) & Kỹ năng thành công! Còn lại $unspent điểm.")
                    } catch (e: Exception) {
                        conn.rollback()
                        throw e
                    }
                }
                call.respond(if (res.success) HttpStatusCode.OK else HttpStatusCode.BadRequest, res)
            }
        }
    }.start(wait = true)
}
