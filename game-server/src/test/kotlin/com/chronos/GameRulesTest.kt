package com.chronos

import com.chronos.domain.*
import org.junit.jupiter.api.Assertions.*
import org.junit.jupiter.api.Test

class GameRulesTest {

    @Test
    fun `should define exactly 5 core character classes`() {
        val codes = CharacterClass.entries.map { it.name }.toSet()
        assertEquals(setOf("FIGHTER", "MAGE", "KNIGHT", "HEALER", "ASSASSIN"), codes)
    }

    @Test
    fun `should calculate zero suppression when player level meets zone min level`() {
        val res = ZoneSuppressionCalculator.calculate(playerLevel = 26, zoneMinLevel = 26)
        assertFalse(res.active)
        assertEquals("NONE", res.tier)
        assertEquals(0, res.damageReductionPct)
        assertEquals(0, res.damageTakenIncreasePct)
    }

    @Test
    fun `should calculate light, heavy, and crushing over-level suppression accurately`() {
        val light = ZoneSuppressionCalculator.calculate(playerLevel = 11, zoneMinLevel = 13) // delta = 2
        assertTrue(light.active)
        assertEquals("LIGHT", light.tier)
        assertEquals(20, light.damageReductionPct)
        assertEquals(30, light.damageTakenIncreasePct)
        assertEquals(10, light.missChanceIncreasePct)

        val heavy = ZoneSuppressionCalculator.calculate(playerLevel = 21, zoneMinLevel = 26) // delta = 5
        assertEquals("HEAVY", heavy.tier)
        assertEquals(50, heavy.damageReductionPct)
        assertEquals(85, heavy.damageTakenIncreasePct)

        val crushing = ZoneSuppressionCalculator.calculate(playerLevel = 10, zoneMinLevel = 51) // delta = 41 -> capped
        assertEquals("CRUSHING", crushing.tier)
        assertEquals(85, crushing.damageReductionPct)
        assertEquals(200, crushing.damageTakenIncreasePct)
        assertEquals(60, crushing.missChanceIncreasePct)
    }

    @Test
    fun `should enforce class-locked equipment rule BR-ITEM-01`() {
        val knightShield = EquipmentItem(
            instanceId = "itm-shield",
            templateId = "ITM-MYT-Z1-KNT",
            name = "Tâm Mộc Bất Diệt",
            slot = "OFFHAND",
            rarity = ItemRarity.MYTHIC,
            requiredClass = CharacterClass.KNIGHT,
            requiredLevel = 10
        )

        val rejected = EquipmentValidator.validateEquip(CharacterClass.ASSASSIN, 15, knightShield)
        assertFalse(rejected.success)
        assertEquals("ERR_CLASS_RESTRICTED", rejected.errorCode)

        val accepted = EquipmentValidator.validateEquip(CharacterClass.KNIGHT, 12, knightShield)
        assertTrue(accepted.success)
    }

    @Test
    fun `should restrict Legendary and Mythic drops exclusively to Zone Bosses BR-LOOT-01`() {
        assertFalse(LootRuleValidator.canMonsterDrop(MonsterTier.NORMAL, ItemRarity.LEGENDARY))
        assertFalse(LootRuleValidator.canMonsterDrop(MonsterTier.NORMAL, ItemRarity.MYTHIC))
        assertFalse(LootRuleValidator.canMonsterDrop(MonsterTier.ELITE, ItemRarity.LEGENDARY))
        assertFalse(LootRuleValidator.canMonsterDrop(MonsterTier.ELITE, ItemRarity.MYTHIC))
        assertTrue(LootRuleValidator.canMonsterDrop(MonsterTier.ELITE, ItemRarity.EPIC))
        assertTrue(LootRuleValidator.canMonsterDrop(MonsterTier.ZONE_BOSS, ItemRarity.LEGENDARY))
        assertTrue(LootRuleValidator.canMonsterDrop(MonsterTier.ZONE_BOSS, ItemRarity.MYTHIC))
    }
}
