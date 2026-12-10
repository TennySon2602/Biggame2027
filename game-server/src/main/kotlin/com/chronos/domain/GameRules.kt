package com.chronos.domain

import kotlinx.serialization.Serializable

@Serializable
enum class CharacterClass(
    val displayName: String,
    val role: String,
    val baseHp: Int,
    val baseMp: Int,
    val primaryWeapon: String
) {
    FIGHTER("Đấu Sĩ", "Melee Bruiser / DPS", 140, 60, "Găng Tay Chiến / Đại Đao"),
    MAGE("Pháp Sư", "Ranged Elemental AoE", 95, 140, "Trượng Phép"),
    KNIGHT("Hiệp Sĩ", "Tank / Taunt / Retaliation", 180, 70, "Kiếm & Khiên"),
    HEALER("Healer", "Support / Heal / Cleanse", 110, 130, "Quyền Trượng Thánh"),
    ASSASSIN("Sát Thủ", "Burst DPS / Stealth / Poison", 105, 85, "Song Chủy Thủ / Phi Tiêu")
}

@Serializable
enum class ItemRarity(val multiplier: Double, val bossOnly: Boolean) {
    COMMON(1.00, false),
    UNCOMMON(1.18, false),
    RARE(1.40, false),
    EPIC(1.68, false),
    LEGENDARY(2.05, true),
    MYTHIC(2.50, true)
}

@Serializable
enum class MonsterTier {
    NORMAL,
    ELITE,
    ZONE_BOSS
}

@Serializable
data class ZoneInfo(
    val id: String,
    val name: String,
    val minLevel: Int,
    val maxLevel: Int,
    val bossName: String,
    val respawnMinutes: Int
)

@Serializable
data class ZoneSuppression(
    val delta: Int,
    val tier: String,
    val damageReductionPct: Int,
    val damageTakenIncreasePct: Int,
    val missChanceIncreasePct: Int,
    val active: Boolean
)

@Serializable
data class EquipmentItem(
    val instanceId: String,
    val templateId: String,
    val name: String,
    val slot: String,
    val rarity: ItemRarity,
    val requiredClass: CharacterClass?,
    val requiredLevel: Int,
    var equipped: Boolean = false
)

@Serializable
data class EquipResult(
    val success: Boolean,
    val errorCode: String? = null,
    val message: String
)

/**
 * Luật nghiệp vụ BR-ZONE-01: Tính Hiệu ứng Suy Yếu Vượt Cấp (Áp Lực Vùng Đất).
 */
object ZoneSuppressionCalculator {
    fun calculate(playerLevel: Int, zoneMinLevel: Int): ZoneSuppression {
        val delta = (zoneMinLevel - playerLevel).coerceAtLeast(0)
        return when {
            delta == 0 -> ZoneSuppression(0, "NONE", 0, 0, 0, false)
            delta in 1..3 -> ZoneSuppression(
                delta = delta,
                tier = "LIGHT",
                damageReductionPct = 10 * delta,
                damageTakenIncreasePct = 15 * delta,
                missChanceIncreasePct = 5 * delta,
                active = true
            )
            delta in 4..7 -> ZoneSuppression(
                delta = delta,
                tier = "HEAVY",
                damageReductionPct = 30 + 10 * (delta - 3),
                damageTakenIncreasePct = 45 + 20 * (delta - 3),
                missChanceIncreasePct = 15 + 7 * (delta - 3),
                active = true
            )
            else -> ZoneSuppression(
                delta = delta,
                tier = "CRUSHING",
                damageReductionPct = 85,
                damageTakenIncreasePct = 200,
                missChanceIncreasePct = 60,
                active = true
            )
        }
    }
}

/**
 * Luật nghiệp vụ BR-ITEM-01: Trang bị thuộc Class nào chỉ Class đó được mặc.
 */
object EquipmentValidator {
    fun validateEquip(
        characterClass: CharacterClass,
        characterLevel: Int,
        item: EquipmentItem
    ): EquipResult {
        if (item.requiredClass != null && item.requiredClass != characterClass) {
            return EquipResult(
                success = false,
                errorCode = "ERR_CLASS_RESTRICTED",
                message = "Vật phẩm '${item.name}' chỉ dành cho hệ phái ${item.requiredClass.displayName}!"
            )
        }
        if (characterLevel < item.requiredLevel) {
            return EquipResult(
                success = false,
                errorCode = "ERR_LEVEL_TOO_LOW",
                message = "Cần đạt cấp ${item.requiredLevel} để trang bị '${item.name}'."
            )
        }
        return EquipResult(success = true, message = "Trang bị '${item.name}' thành công!")
    }
}

/**
 * Luật nghiệp vụ BR-LOOT-01: Legendary & Mythic chỉ được phép rơi từ Trùm Vùng (ZONE_BOSS).
 */
object LootRuleValidator {
    fun canMonsterDrop(monsterTier: MonsterTier, rarity: ItemRarity): Boolean {
        if (rarity.bossOnly && monsterTier != MonsterTier.ZONE_BOSS) {
            return false
        }
        return true
    }
}
