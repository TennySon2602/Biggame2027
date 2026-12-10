package com.chronos.shared

import org.junit.jupiter.api.Assertions.*
import org.junit.jupiter.api.Test
import java.io.File
import java.sql.SQLException

class CoreDatabaseAndRulesTest {

    @Test
    fun `should initialize all 14 ERD tables and seed data in PostgreSQL compatibility mode`() {
        val ds = DatabaseFactory.createDataSource(
            jdbcUrl = "jdbc:h2:mem:chronos_erd_test;MODE=PostgreSQL;DATABASE_TO_LOWER=TRUE;DB_CLOSE_DELAY=-1",
            username = "sa",
            password = ""
        )
        DatabaseFactory.initSchema(ds, File("../db/schema.sql"))

        ds.connection.use { conn ->
            // Verify 5 classes seeded
            conn.createStatement().use { st ->
                val rsClasses = st.executeQuery("SELECT COUNT(*) FROM classes")
                rsClasses.next()
                assertEquals(5, rsClasses.getInt(1), "Must seed exactly 5 character classes")

                val rsZones = st.executeQuery("SELECT COUNT(*) FROM zones")
                rsZones.next()
                assertEquals(5, rsZones.getInt(1), "Must seed 5 zones Z1..Z5")

                val rsBosses = st.executeQuery("SELECT COUNT(*) FROM monsters WHERE tier = 'ZONE_BOSS'")
                rsBosses.next()
                assertEquals(5, rsBosses.getInt(1), "Must seed 5 zone bosses")

                val rsSets = st.executeQuery("SELECT COUNT(*) FROM item_sets")
                rsSets.next()
                assertEquals(5, rsSets.getInt(1), "Must seed 5 endgame class sets")

                val rsDemo = st.executeQuery("SELECT class_code, level FROM characters WHERE id = 'char-demo-assassin'")
                assertTrue(rsDemo.next())
                assertEquals("ASSASSIN", rsDemo.getString("class_code"))
                assertEquals(10, rsDemo.getInt("level"))
            }

            // Verify DB CHECK constraint chk_class_locked_equipment blocks WEAPON without required_class
            assertThrows(SQLException::class.java) {
                conn.createStatement().use { st ->
                    st.execute(
                        "INSERT INTO item_templates (id, name, slot, rarity, required_class, required_level, base_stats, affix_pool) " +
                        "VALUES ('ITM-BAD', 'Invalid Sword', 'WEAPON', 'COMMON', NULL, 1, '{}', '[]')"
                    )
                }
            }
        }
        ds.close()
    }

    @Test
    fun `should verify stateless HMAC microservice token roundtrip`() {
        val token = TokenManager.issue("acc-1", "demo@chronos.gg", "PLAYER")
        val claims = TokenManager.verify("Bearer $token")
        assertNotNull(claims)
        assertEquals("acc-1", claims!!.accountId)
        assertEquals("demo@chronos.gg", claims.email)
        assertEquals("PLAYER", claims.role)
        assertNull(TokenManager.verify("Bearer $token.tampered"))
    }

    @Test
    fun `should enforce over-level suppression, class-lock, and boss-only loot rules`() {
        val heavy = ZoneSuppressionCalculator.calculate(playerLevel = 21, zoneMinLevel = 26)
        assertEquals("HEAVY", heavy.tier)
        assertEquals(50, heavy.damageReductionPct)

        val crushing = ZoneSuppressionCalculator.calculate(playerLevel = 10, zoneMinLevel = 51)
        assertEquals("CRUSHING", crushing.tier)
        assertEquals(85, crushing.damageReductionPct)
        assertEquals(200, crushing.damageTakenIncreasePct)

        val eqFail = EquipmentValidator.validateEquip(CharacterClass.ASSASSIN, 15, "Tâm Mộc Bất Diệt", CharacterClass.KNIGHT, 10)
        assertFalse(eqFail.success)
        assertEquals("ERR_CLASS_RESTRICTED", eqFail.errorCode)

        assertFalse(LootRuleValidator.canMonsterDrop(MonsterTier.ELITE, ItemRarity.MYTHIC))
        assertTrue(LootRuleValidator.canMonsterDrop(MonsterTier.ZONE_BOSS, ItemRarity.MYTHIC))
    }
}
