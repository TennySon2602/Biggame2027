package com.chronos.shared

import kotlinx.serialization.Serializable

@Serializable
enum class CharacterClass(val displayName: String) {
    FIGHTER("Đấu Sĩ"),
    MAGE("Pháp Sư"),
    KNIGHT("Hiệp Sĩ"),
    HEALER("Healer"),
    ASSASSIN("Sát Thủ")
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
data class ZoneSuppression(
    val delta: Int,
    val tier: String,
    val damageReductionPct: Int,
    val damageTakenIncreasePct: Int,
    val missChanceIncreasePct: Int,
    val active: Boolean
)

@Serializable
data class EquipValidationResult(
    val success: Boolean,
    val errorCode: String? = null,
    val message: String
)

object ZoneSuppressionCalculator {
    fun calculate(playerLevel: Int, zoneMinLevel: Int): ZoneSuppression {
        val delta = (zoneMinLevel - playerLevel).coerceAtLeast(0)
        return when {
            delta == 0 -> ZoneSuppression(0, "NONE", 0, 0, 0, false)
            delta in 1..3 -> ZoneSuppression(delta, "LIGHT", 10 * delta, 15 * delta, 5 * delta, true)
            delta in 4..7 -> ZoneSuppression(delta, "HEAVY", 30 + 10 * (delta - 3), 45 + 20 * (delta - 3), 15 + 7 * (delta - 3), true)
            else -> ZoneSuppression(delta, "CRUSHING", 85, 200, 60, true)
        }
    }
}

object EquipmentValidator {
    fun validateEquip(
        characterClass: CharacterClass,
        characterLevel: Int,
        itemName: String,
        requiredClass: CharacterClass?,
        requiredLevel: Int
    ): EquipValidationResult {
        if (requiredClass != null && requiredClass != characterClass) {
            return EquipValidationResult(
                success = false,
                errorCode = "ERR_CLASS_RESTRICTED",
                message = "Vật phẩm '$itemName' chỉ dành cho hệ phái ${requiredClass.displayName}!"
            )
        }
        if (characterLevel < requiredLevel) {
            return EquipValidationResult(
                success = false,
                errorCode = "ERR_LEVEL_TOO_LOW",
                message = "Cần đạt cấp $requiredLevel để trang bị '$itemName'."
            )
        }
        return EquipValidationResult(success = true, message = "Trang bị '$itemName' thành công!")
    }
}

object LootRuleValidator {
    fun canMonsterDrop(monsterTier: MonsterTier, rarity: ItemRarity): Boolean {
        return !(rarity.bossOnly && monsterTier != MonsterTier.ZONE_BOSS)
    }
}
