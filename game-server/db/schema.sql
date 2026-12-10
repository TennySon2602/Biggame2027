-- =============================================================================
-- CHRONOS REALM 2D — FULL ERD DATABASE SCHEMA (14 TABLES + SEED DATA)
-- Aligned 100% with docs/05_Data_Model_ERD.md & docs/07_Item_Sets_And_Visual_Models.md
-- Compatible with PostgreSQL 16 AND H2 (MODE=PostgreSQL) for local UAT
-- =============================================================================

CREATE TABLE IF NOT EXISTS accounts (
    id              VARCHAR(64) PRIMARY KEY,
    email           VARCHAR(160) NOT NULL UNIQUE,
    password_hash   VARCHAR(255) NOT NULL,
    role            VARCHAR(20) NOT NULL DEFAULT 'PLAYER', -- PLAYER | GM | ADMIN
    status          VARCHAR(20) NOT NULL DEFAULT 'ACTIVE', -- ACTIVE | BANNED
    banned_until    TIMESTAMP NULL,
    created_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS classes (
    code                    VARCHAR(20) PRIMARY KEY, -- FIGHTER | MAGE | KNIGHT | HEALER | ASSASSIN
    name                    VARCHAR(80) NOT NULL,
    role                    VARCHAR(120) NOT NULL,
    base_hp                 INT NOT NULL,
    base_mp                 INT NOT NULL,
    primary_weapon          VARCHAR(120) NOT NULL,
    mastery_stat_per_point  TEXT NOT NULL -- JSON config
);

CREATE TABLE IF NOT EXISTS zones (
    id                      VARCHAR(16) PRIMARY KEY, -- Z1..Z5
    name                    VARCHAR(120) NOT NULL,
    min_level               INT NOT NULL,
    max_level               INT NOT NULL,
    max_players_per_channel INT NOT NULL DEFAULT 25,
    tilemap_asset_url       VARCHAR(255) NOT NULL
);

CREATE TABLE IF NOT EXISTS monsters (
    id                  VARCHAR(64) PRIMARY KEY,
    zone_id             VARCHAR(16) NOT NULL REFERENCES zones(id),
    name                VARCHAR(120) NOT NULL,
    tier                VARCHAR(20) NOT NULL, -- NORMAL | ELITE | ZONE_BOSS
    level               INT NOT NULL,
    max_hp              BIGINT NOT NULL,
    attack_power        INT NOT NULL,
    respawn_seconds     INT NOT NULL,
    sprite_asset_url    VARCHAR(255) NOT NULL,
    behavior_config     TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS skill_definitions (
    id                  VARCHAR(64) PRIMARY KEY,
    class_code          VARCHAR(20) NOT NULL REFERENCES classes(code),
    parent_skill_id     VARCHAR(64) NULL REFERENCES skill_definitions(id),
    name                VARCHAR(120) NOT NULL,
    node_type           VARCHAR(20) NOT NULL, -- ACTIVE | PASSIVE | MODIFIER | TRANSMUTER | EXCLUSIVE
    required_mastery    INT NOT NULL,         -- 1 | 10 | 20 | 35 | 50
    max_rank            INT NOT NULL,
    hard_cap_bonus      INT NOT NULL DEFAULT 6,
    effect_config       TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS item_sets (
    id                  VARCHAR(64) PRIMARY KEY,
    name                VARCHAR(120) NOT NULL,
    required_class      VARCHAR(20) NOT NULL REFERENCES classes(code),
    min_level           INT NOT NULL,
    total_pieces        INT NOT NULL DEFAULT 6
);

CREATE TABLE IF NOT EXISTS item_set_bonuses (
    id                  VARCHAR(64) PRIMARY KEY,
    set_id              VARCHAR(64) NOT NULL REFERENCES item_sets(id),
    required_pieces     INT NOT NULL, -- 2 | 4 | 6
    bonus_stats         TEXT NOT NULL,
    special_passive     TEXT NULL
);

CREATE TABLE IF NOT EXISTS item_templates (
    id                  VARCHAR(64) PRIMARY KEY,
    name                VARCHAR(160) NOT NULL,
    slot                VARCHAR(24) NOT NULL, -- WEAPON | OFFHAND | ARMOR | HELM | BOOTS | ACCESSORY | CONSUMABLE | MATERIAL
    rarity              VARCHAR(20) NOT NULL, -- COMMON | UNCOMMON | RARE | EPIC | LEGENDARY | MYTHIC
    required_class      VARCHAR(20) NULL REFERENCES classes(code),
    required_level      INT NOT NULL DEFAULT 1,
    set_id              VARCHAR(64) NULL REFERENCES item_sets(id),
    base_stats          TEXT NOT NULL,
    affix_pool          TEXT NOT NULL,
    unique_passive      TEXT NULL,
    CONSTRAINT chk_class_locked_equipment CHECK (
        slot IN ('CONSUMABLE', 'MATERIAL') OR required_class IS NOT NULL
    )
);

CREATE TABLE IF NOT EXISTS drop_tables (
    id                  VARCHAR(64) PRIMARY KEY,
    monster_id          VARCHAR(64) NOT NULL REFERENCES monsters(id),
    item_template_id    VARCHAR(64) NOT NULL REFERENCES item_templates(id),
    drop_rate           DECIMAL(10, 6) NOT NULL,
    boss_only_validated BOOLEAN NOT NULL DEFAULT TRUE
);

CREATE TABLE IF NOT EXISTS characters (
    id                      VARCHAR(64) PRIMARY KEY,
    account_id              VARCHAR(64) NOT NULL REFERENCES accounts(id),
    class_code              VARCHAR(20) NOT NULL REFERENCES classes(code),
    name                    VARCHAR(64) NOT NULL UNIQUE,
    level                   INT NOT NULL DEFAULT 1,
    exp                     BIGINT NOT NULL DEFAULT 0,
    mastery_points          INT NOT NULL DEFAULT 1,
    unspent_attr_points     INT NOT NULL DEFAULT 3,
    unspent_skill_points    INT NOT NULL DEFAULT 3,
    stat_str                INT NOT NULL DEFAULT 10,
    stat_int                INT NOT NULL DEFAULT 10,
    stat_vit                INT NOT NULL DEFAULT 10,
    stat_agi                INT NOT NULL DEFAULT 10,
    gold                    BIGINT NOT NULL DEFAULT 500,
    current_zone_id         VARCHAR(16) NOT NULL REFERENCES zones(id),
    respec_count            INT NOT NULL DEFAULT 0,
    created_at              TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS character_skills (
    character_id            VARCHAR(64) NOT NULL REFERENCES characters(id),
    skill_id                VARCHAR(64) NOT NULL REFERENCES skill_definitions(id),
    allocated_rank          INT NOT NULL DEFAULT 1,
    is_active_exclusive     BOOLEAN NOT NULL DEFAULT FALSE,
    PRIMARY KEY (character_id, skill_id)
);

CREATE TABLE IF NOT EXISTS item_instances (
    id                      VARCHAR(64) PRIMARY KEY,
    item_template_id        VARCHAR(64) NOT NULL REFERENCES item_templates(id),
    owner_character_id      VARCHAR(64) NULL REFERENCES characters(id),
    owner_account_id        VARCHAR(64) NOT NULL REFERENCES accounts(id),
    location                VARCHAR(24) NOT NULL DEFAULT 'INVENTORY', -- INVENTORY | EQUIPPED | SHARED_STASH | MAILBOX
    equipped_slot           VARCHAR(24) NULL,
    enhance_level           INT NOT NULL DEFAULT 0,
    rolled_affixes          TEXT NOT NULL DEFAULT '[]',
    created_at              TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS loot_audit_logs (
    id                      VARCHAR(64) PRIMARY KEY,
    character_id            VARCHAR(64) NOT NULL REFERENCES characters(id),
    monster_id              VARCHAR(64) NOT NULL REFERENCES monsters(id),
    item_instance_id        VARCHAR(64) NOT NULL REFERENCES item_instances(id),
    rarity                  VARCHAR(20) NOT NULL, -- LEGENDARY | MYTHIC
    zone_id                 VARCHAR(16) NOT NULL REFERENCES zones(id),
    dropped_at              TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS admin_audit_logs (
    id                      VARCHAR(64) PRIMARY KEY,
    admin_account_id        VARCHAR(64) NOT NULL REFERENCES accounts(id),
    action                  VARCHAR(64) NOT NULL,
    target_entity           VARCHAR(120) NOT NULL,
    before_value            TEXT NULL,
    after_value             TEXT NULL,
    reason                  VARCHAR(255) NOT NULL,
    created_at              TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- =============================================================================
-- SEED DATA (IDEMPOTENT INSERTs)
-- =============================================================================

-- 1. 5 Core Classes
INSERT INTO classes (code, name, role, base_hp, base_mp, primary_weapon, mastery_stat_per_point)
SELECT 'FIGHTER', 'Đấu Sĩ', 'Melee Bruiser / DPS', 140, 60, 'Găng Tay Chiến / Đại Đao', '{"hp":14,"mp":4,"str":2,"vit":1}'
WHERE NOT EXISTS (SELECT 1 FROM classes WHERE code = 'FIGHTER');

INSERT INTO classes (code, name, role, base_hp, base_mp, primary_weapon, mastery_stat_per_point)
SELECT 'MAGE', 'Pháp Sư', 'Ranged Elemental AoE', 95, 140, 'Trượng Phép / Cầu Pha Lê', '{"hp":8,"mp":16,"int":2,"agi":1}'
WHERE NOT EXISTS (SELECT 1 FROM classes WHERE code = 'MAGE');

INSERT INTO classes (code, name, role, base_hp, base_mp, primary_weapon, mastery_stat_per_point)
SELECT 'KNIGHT', 'Hiệp Sĩ', 'Tank / Taunt / Retaliation', 180, 70, 'Kiếm & Khiên Nặng', '{"hp":20,"mp":5,"vit":2,"str":1}'
WHERE NOT EXISTS (SELECT 1 FROM classes WHERE code = 'KNIGHT');

INSERT INTO classes (code, name, role, base_hp, base_mp, primary_weapon, mastery_stat_per_point)
SELECT 'HEALER', 'Healer', 'Support / Heal / Cleanse', 110, 130, 'Quyền Trượng Thánh / Thánh Thư', '{"hp":10,"mp":15,"int":2,"vit":1}'
WHERE NOT EXISTS (SELECT 1 FROM classes WHERE code = 'HEALER');

INSERT INTO classes (code, name, role, base_hp, base_mp, primary_weapon, mastery_stat_per_point)
SELECT 'ASSASSIN', 'Sát Thủ', 'Burst DPS / Stealth / Poison', 105, 85, 'Song Chủy Thủ / Phi Tiêu', '{"hp":10,"mp":8,"agi":2,"str":1}'
WHERE NOT EXISTS (SELECT 1 FROM classes WHERE code = 'ASSASSIN');

-- 2. 5 Zones (Lv.1 -> Lv.60)
INSERT INTO zones (id, name, min_level, max_level, max_players_per_channel, tilemap_asset_url)
SELECT 'Z1', 'Rừng Nguyên Sinh', 1, 12, 25, 'r2://maps/z1_forest.json'
WHERE NOT EXISTS (SELECT 1 FROM zones WHERE id = 'Z1');

INSERT INTO zones (id, name, min_level, max_level, max_players_per_channel, tilemap_asset_url)
SELECT 'Z2', 'Đầm Lầy Độc Tố', 13, 25, 25, 'r2://maps/z2_swamp.json'
WHERE NOT EXISTS (SELECT 1 FROM zones WHERE id = 'Z2');

INSERT INTO zones (id, name, min_level, max_level, max_players_per_channel, tilemap_asset_url)
SELECT 'Z3', 'Hẻm Núi Dung Nham', 26, 38, 25, 'r2://maps/z3_volcano.json'
WHERE NOT EXISTS (SELECT 1 FROM zones WHERE id = 'Z3');

INSERT INTO zones (id, name, min_level, max_level, max_players_per_channel, tilemap_asset_url)
SELECT 'Z4', 'Phế Tích Băng Giá', 39, 50, 25, 'r2://maps/z4_glacier.json'
WHERE NOT EXISTS (SELECT 1 FROM zones WHERE id = 'Z4');

INSERT INTO zones (id, name, min_level, max_level, max_players_per_channel, tilemap_asset_url)
SELECT 'Z5', 'Vực Thẳm Hắc Ám', 51, 60, 25, 'r2://maps/z5_void.json'
WHERE NOT EXISTS (SELECT 1 FROM zones WHERE id = 'Z5');

-- 3. Monsters & 5 Zone Bosses
INSERT INTO monsters (id, zone_id, name, tier, level, max_hp, attack_power, respawn_seconds, sprite_asset_url, behavior_config)
SELECT 'MOB_Z1_WOLF', 'Z1', 'Sói Rừng Xám', 'NORMAL', 5, 450, 22, 15, 'r2://mobs/z1_wolf.png', '{"ai":"melee_patrol"}'
WHERE NOT EXISTS (SELECT 1 FROM monsters WHERE id = 'MOB_Z1_WOLF');

INSERT INTO monsters (id, zone_id, name, tier, level, max_hp, attack_power, respawn_seconds, sprite_asset_url, behavior_config)
SELECT 'ELITE_Z1_BEAR', 'Z1', 'Gấu Nâu Cuồng Nộ', 'ELITE', 10, 2200, 58, 120, 'r2://mobs/z1_bear.png', '{"ai":"charge_knockback"}'
WHERE NOT EXISTS (SELECT 1 FROM monsters WHERE id = 'ELITE_Z1_BEAR');

INSERT INTO monsters (id, zone_id, name, tier, level, max_hp, attack_power, respawn_seconds, sprite_asset_url, behavior_config)
SELECT 'BOSS_Z1_TREANT', 'Z1', 'Mộc Tinh Cổ Thụ', 'ZONE_BOSS', 12, 25000, 120, 1800, 'r2://bosses/z1_treant.png', '{"skills":["root_snare","branch_sweep"]}'
WHERE NOT EXISTS (SELECT 1 FROM monsters WHERE id = 'BOSS_Z1_TREANT');

INSERT INTO monsters (id, zone_id, name, tier, level, max_hp, attack_power, respawn_seconds, sprite_asset_url, behavior_config)
SELECT 'BOSS_Z2_HYDRA', 'Z2', 'Xà Vương Đầm Lầy', 'ZONE_BOSS', 25, 85000, 260, 2700, 'r2://bosses/z2_hydra.png', '{"skills":["venom_pool","triple_bite"]}'
WHERE NOT EXISTS (SELECT 1 FROM monsters WHERE id = 'BOSS_Z2_HYDRA');

INSERT INTO monsters (id, zone_id, name, tier, level, max_hp, attack_power, respawn_seconds, sprite_asset_url, behavior_config)
SELECT 'BOSS_Z3_IGNIS', 'Z3', 'Hỏa Long Thiết Giáp', 'ZONE_BOSS', 38, 220000, 480, 3600, 'r2://bosses/z3_ignis.png', '{"skills":["floor_magma_breath"]}'
WHERE NOT EXISTS (SELECT 1 FROM monsters WHERE id = 'BOSS_Z3_IGNIS');

INSERT INTO monsters (id, zone_id, name, tier, level, max_hp, attack_power, respawn_seconds, sprite_asset_url, behavior_config)
SELECT 'BOSS_Z4_EMPRESS', 'Z4', 'Nữ Hoàng Băng Giá', 'ZONE_BOSS', 50, 520000, 740, 5400, 'r2://bosses/z4_empress.png', '{"skills":["frostbite_stack","ice_nova"]}'
WHERE NOT EXISTS (SELECT 1 FROM monsters WHERE id = 'BOSS_Z4_EMPRESS');

INSERT INTO monsters (id, zone_id, name, tier, level, max_hp, attack_power, respawn_seconds, sprite_asset_url, behavior_config)
SELECT 'BOSS_Z5_OVERLORD', 'Z5', 'Chúa Tể Hư Không', 'ZONE_BOSS', 60, 1400000, 1250, 7200, 'r2://bosses/z5_overlord.png', '{"phases":2,"skills":["void_clone","dark_rift"]}'
WHERE NOT EXISTS (SELECT 1 FROM monsters WHERE id = 'BOSS_Z5_OVERLORD');

-- 4. Grim Dawn-style Skill Definitions (sample core trees + modifiers + transmuters + exclusives)
INSERT INTO skill_definitions (id, class_code, parent_skill_id, name, node_type, required_mastery, max_rank, hard_cap_bonus, effect_config)
SELECT 'SKL_ASN_STRIKE', 'ASSASSIN', NULL, 'Đoạt Mệnh Đâm', 'ACTIVE', 1, 12, 6, '{"dmg_pct":145,"cooldown":2.0}'
WHERE NOT EXISTS (SELECT 1 FROM skill_definitions WHERE id = 'SKL_ASN_STRIKE');

INSERT INTO skill_definitions (id, class_code, parent_skill_id, name, node_type, required_mastery, max_rank, hard_cap_bonus, effect_config)
SELECT 'SKL_ASN_POISON_TR', 'ASSASSIN', 'SKL_ASN_STRIKE', 'Lưỡi Dao Tẩm Độc (Transmuter)', 'TRANSMUTER', 10, 1, 0, '{"convert_dot_pct":60,"max_stacks":5,"armor_shred_pct":15}'
WHERE NOT EXISTS (SELECT 1 FROM skill_definitions WHERE id = 'SKL_ASN_POISON_TR');

INSERT INTO skill_definitions (id, class_code, parent_skill_id, name, node_type, required_mastery, max_rank, hard_cap_bonus, effect_config)
SELECT 'SKL_ASN_STEALTH', 'ASSASSIN', NULL, 'Bước Chân Bóng Đêm', 'ACTIVE', 10, 12, 6, '{"duration":4.0,"crit_bonus_pct":40}'
WHERE NOT EXISTS (SELECT 1 FROM skill_definitions WHERE id = 'SKL_ASN_STEALTH');

INSERT INTO skill_definitions (id, class_code, parent_skill_id, name, node_type, required_mastery, max_rank, hard_cap_bonus, effect_config)
SELECT 'SKL_ASN_EXEC_AURA', 'ASSASSIN', NULL, 'Ấn Ký Dạ Sát (Exclusive)', 'EXCLUSIVE', 50, 12, 6, '{"crit_dmg_pct":35,"evasion_pct":15}'
WHERE NOT EXISTS (SELECT 1 FROM skill_definitions WHERE id = 'SKL_ASN_EXEC_AURA');

INSERT INTO skill_definitions (id, class_code, parent_skill_id, name, node_type, required_mastery, max_rank, hard_cap_bonus, effect_config)
SELECT 'SKL_FGT_COMBO', 'FIGHTER', NULL, 'Liên Hoàn Quyền', 'ACTIVE', 1, 12, 6, '{"hits":3,"dmg_pct":70}'
WHERE NOT EXISTS (SELECT 1 FROM skill_definitions WHERE id = 'SKL_FGT_COMBO');

INSERT INTO skill_definitions (id, class_code, parent_skill_id, name, node_type, required_mastery, max_rank, hard_cap_bonus, effect_config)
SELECT 'SKL_FGT_HEAVY_TR', 'FIGHTER', 'SKL_FGT_COMBO', 'Trọng Quyền (Transmuter)', 'TRANSMUTER', 10, 1, 0, '{"cooldown":4.0,"dmg_mult":2.5,"aoe_stun":1.5}'
WHERE NOT EXISTS (SELECT 1 FROM skill_definitions WHERE id = 'SKL_FGT_HEAVY_TR');

INSERT INTO skill_definitions (id, class_code, parent_skill_id, name, node_type, required_mastery, max_rank, hard_cap_bonus, effect_config)
SELECT 'SKL_MGE_FIREBALL', 'MAGE', NULL, 'Cầu Lửa', 'ACTIVE', 1, 12, 6, '{"element":"FIRE","dmg_pct":160}'
WHERE NOT EXISTS (SELECT 1 FROM skill_definitions WHERE id = 'SKL_MGE_FIREBALL');

INSERT INTO skill_definitions (id, class_code, parent_skill_id, name, node_type, required_mastery, max_rank, hard_cap_bonus, effect_config)
SELECT 'SKL_MGE_FROST_TR', 'MAGE', 'SKL_MGE_FIREBALL', 'Chuyển Hóa Băng (Transmuter)', 'TRANSMUTER', 10, 1, 0, '{"element":"ICE","freeze_chance":0.35}'
WHERE NOT EXISTS (SELECT 1 FROM skill_definitions WHERE id = 'SKL_MGE_FROST_TR');

INSERT INTO skill_definitions (id, class_code, parent_skill_id, name, node_type, required_mastery, max_rank, hard_cap_bonus, effect_config)
SELECT 'SKL_KNT_SHIELD', 'KNIGHT', NULL, 'Khiên Chắn Thánh Kỵ', 'ACTIVE', 1, 12, 6, '{"block_pct":35,"taunt_radius":5}'
WHERE NOT EXISTS (SELECT 1 FROM skill_definitions WHERE id = 'SKL_KNT_SHIELD');

INSERT INTO skill_definitions (id, class_code, parent_skill_id, name, node_type, required_mastery, max_rank, hard_cap_bonus, effect_config)
SELECT 'SKL_HLR_CIRCLE', 'HEALER', NULL, 'Vòng Tròn Trị Liệu', 'ACTIVE', 1, 12, 6, '{"heal_pct":28,"radius":6}'
WHERE NOT EXISTS (SELECT 1 FROM skill_definitions WHERE id = 'SKL_HLR_CIRCLE');

-- 5. 5 Class Endgame Item Sets + Set Bonuses (2/4/6 pieces)
INSERT INTO item_sets (id, name, required_class, min_level, total_pieces)
SELECT 'SET_FGT_WARLORD', 'Huyết Chiến Liệt Hỏa', 'FIGHTER', 60, 6 WHERE NOT EXISTS (SELECT 1 FROM item_sets WHERE id = 'SET_FGT_WARLORD');
INSERT INTO item_sets (id, name, required_class, min_level, total_pieces)
SELECT 'SET_MGE_ASTRAL', 'Tinh Tú Nguyên Tố', 'MAGE', 60, 6 WHERE NOT EXISTS (SELECT 1 FROM item_sets WHERE id = 'SET_MGE_ASTRAL');
INSERT INTO item_sets (id, name, required_class, min_level, total_pieces)
SELECT 'SET_KNT_AEGIS', 'Pháo Đài Thánh Kỵ', 'KNIGHT', 60, 6 WHERE NOT EXISTS (SELECT 1 FROM item_sets WHERE id = 'SET_KNT_AEGIS');
INSERT INTO item_sets (id, name, required_class, min_level, total_pieces)
SELECT 'SET_HLR_SERAPH', 'Thánh Quang Cứu Rỗi', 'HEALER', 60, 6 WHERE NOT EXISTS (SELECT 1 FROM item_sets WHERE id = 'SET_HLR_SERAPH');
INSERT INTO item_sets (id, name, required_class, min_level, total_pieces)
SELECT 'SET_ASN_PHANTOM', 'Vô Ảnh Dạ Sát', 'ASSASSIN', 60, 6 WHERE NOT EXISTS (SELECT 1 FROM item_sets WHERE id = 'SET_ASN_PHANTOM');

INSERT INTO item_set_bonuses (id, set_id, required_pieces, bonus_stats, special_passive)
SELECT 'SB_ASN_2', 'SET_ASN_PHANTOM', 2, '{"crit_rate_pct":10,"move_speed_pct":12,"evasion_pct":12}', NULL
WHERE NOT EXISTS (SELECT 1 FROM item_set_bonuses WHERE id = 'SB_ASN_2');

INSERT INTO item_set_bonuses (id, set_id, required_pieces, bonus_stats, special_passive)
SELECT 'SB_ASN_4', 'SET_ASN_PHANTOM', 4, '{"crit_dmg_pct":25,"dot_dmg_pct":20,"skill_tree_bonus":1}', NULL
WHERE NOT EXISTS (SELECT 1 FROM item_set_bonuses WHERE id = 'SB_ASN_4');

INSERT INTO item_set_bonuses (id, set_id, required_pieces, bonus_stats, special_passive)
SELECT 'SB_ASN_6', 'SET_ASN_PHANTOM', 6, '{}', '{"name":"Ảnh Bộ Tuyệt Mệnh","clone_hits":2,"clone_dmg_ratio":0.45}'
WHERE NOT EXISTS (SELECT 1 FROM item_set_bonuses WHERE id = 'SB_ASN_6');

-- 6. Item Templates (Common -> Mythic, Class-locked)
INSERT INTO item_templates (id, name, slot, rarity, required_class, required_level, set_id, base_stats, affix_pool, unique_passive)
SELECT 'ITM-COM-Z1-ASN', 'Song Chủy Thủ Tân Thủ', 'WEAPON', 'COMMON', 'ASSASSIN', 1, NULL, '{"phys_atk":28}', '[]', NULL
WHERE NOT EXISTS (SELECT 1 FROM item_templates WHERE id = 'ITM-COM-Z1-ASN');

INSERT INTO item_templates (id, name, slot, rarity, required_class, required_level, set_id, base_stats, affix_pool, unique_passive)
SELECT 'ITM-COM-Z1-FGT', 'Găng Tay Tân Thủ', 'WEAPON', 'COMMON', 'FIGHTER', 1, NULL, '{"phys_atk":32}', '[]', NULL
WHERE NOT EXISTS (SELECT 1 FROM item_templates WHERE id = 'ITM-COM-Z1-FGT');

INSERT INTO item_templates (id, name, slot, rarity, required_class, required_level, set_id, base_stats, affix_pool, unique_passive)
SELECT 'ITM-COM-Z1-MGE', 'Trượng Gỗ Tân Thủ', 'WEAPON', 'COMMON', 'MAGE', 1, NULL, '{"magic_atk":34}', '[]', NULL
WHERE NOT EXISTS (SELECT 1 FROM item_templates WHERE id = 'ITM-COM-Z1-MGE');

INSERT INTO item_templates (id, name, slot, rarity, required_class, required_level, set_id, base_stats, affix_pool, unique_passive)
SELECT 'ITM-COM-Z1-KNT', 'Kiếm Sắt Tân Thủ', 'WEAPON', 'COMMON', 'KNIGHT', 1, NULL, '{"phys_atk":24,"armor":15}', '[]', NULL
WHERE NOT EXISTS (SELECT 1 FROM item_templates WHERE id = 'ITM-COM-Z1-KNT');

INSERT INTO item_templates (id, name, slot, rarity, required_class, required_level, set_id, base_stats, affix_pool, unique_passive)
SELECT 'ITM-COM-Z1-HLR', 'Quyền Trượng Gỗ Thánh', 'WEAPON', 'COMMON', 'HEALER', 1, NULL, '{"magic_atk":22,"heal_pwr":18}', '[]', NULL
WHERE NOT EXISTS (SELECT 1 FROM item_templates WHERE id = 'ITM-COM-Z1-HLR');

INSERT INTO item_templates (id, name, slot, rarity, required_class, required_level, set_id, base_stats, affix_pool, unique_passive)
SELECT 'ITM-LEG-Z2-ASN', 'Nanh Xà Vương', 'WEAPON', 'LEGENDARY', 'ASSASSIN', 10, 'SET_ASN_PHANTOM', '{"phys_atk":185,"crit_rate":12}', '["PFX_DOT_DMG","SFX_CRIT_DMG"]', '{"name":"Nọc Độc Ăn Mòn","detonate_pct":130}'
WHERE NOT EXISTS (SELECT 1 FROM item_templates WHERE id = 'ITM-LEG-Z2-ASN');

INSERT INTO item_templates (id, name, slot, rarity, required_class, required_level, set_id, base_stats, affix_pool, unique_passive)
SELECT 'ITM-MYT-Z2-ASN', 'Dạ Hành Y Da Xà Vương', 'ARMOR', 'MYTHIC', 'ASSASSIN', 10, 'SET_ASN_PHANTOM', '{"hp":420,"evasion":16}', '["PFX_FLAT_HP","SFX_EVASION"]', '{"name":"Lột Xác Ảnh Độc","clone_explode":true}'
WHERE NOT EXISTS (SELECT 1 FROM item_templates WHERE id = 'ITM-MYT-Z2-ASN');

INSERT INTO item_templates (id, name, slot, rarity, required_class, required_level, set_id, base_stats, affix_pool, unique_passive)
SELECT 'ITM-MYT-Z1-KNT', 'Tâm Mộc Bất Diệt', 'OFFHAND', 'MYTHIC', 'KNIGHT', 10, 'SET_KNT_AEGIS', '{"armor":280,"block_chance":18}', '["PFX_RETALIATION","SFX_BLOCK_CHANCE"]', '{"name":"Bám Rễ Bất Khuất","reflect_armor_pct":120}'
WHERE NOT EXISTS (SELECT 1 FROM item_templates WHERE id = 'ITM-MYT-Z1-KNT');

INSERT INTO item_templates (id, name, slot, rarity, required_class, required_level, set_id, base_stats, affix_pool, unique_passive)
SELECT 'ITM-MYT-Z5-ASN', 'Song Đao Vô Ảnh', 'WEAPON', 'MYTHIC', 'ASSASSIN', 60, 'SET_ASN_PHANTOM', '{"phys_atk":465,"attack_speed":1.45}', '["PFX_ARMOR_PEN","SFX_CRIT_RATE"]', '{"name":"Nhất Kích Đoạt Hồn","stealth_crit":1.0}'
WHERE NOT EXISTS (SELECT 1 FROM item_templates WHERE id = 'ITM-MYT-Z5-ASN');

-- 7. Boss Drop Tables (Legendary & Mythic strictly bound to ZONE_BOSS)
INSERT INTO drop_tables (id, monster_id, item_template_id, drop_rate, boss_only_validated)
SELECT 'DT_Z1_MYT_KNT', 'BOSS_Z1_TREANT', 'ITM-MYT-Z1-KNT', 0.001500, TRUE
WHERE NOT EXISTS (SELECT 1 FROM drop_tables WHERE id = 'DT_Z1_MYT_KNT');

INSERT INTO drop_tables (id, monster_id, item_template_id, drop_rate, boss_only_validated)
SELECT 'DT_Z2_LEG_ASN', 'BOSS_Z2_HYDRA', 'ITM-LEG-Z2-ASN', 0.010000, TRUE
WHERE NOT EXISTS (SELECT 1 FROM drop_tables WHERE id = 'DT_Z2_LEG_ASN');

INSERT INTO drop_tables (id, monster_id, item_template_id, drop_rate, boss_only_validated)
SELECT 'DT_Z2_MYT_ASN', 'BOSS_Z2_HYDRA', 'ITM-MYT-Z2-ASN', 0.001500, TRUE
WHERE NOT EXISTS (SELECT 1 FROM drop_tables WHERE id = 'DT_Z2_MYT_ASN');

INSERT INTO drop_tables (id, monster_id, item_template_id, drop_rate, boss_only_validated)
SELECT 'DT_Z5_MYT_ASN', 'BOSS_Z5_OVERLORD', 'ITM-MYT-Z5-ASN', 0.001500, TRUE
WHERE NOT EXISTS (SELECT 1 FROM drop_tables WHERE id = 'DT_Z5_MYT_ASN');

-- 8. Seed Accounts (Demo Player + Admin GM) & Starter Character + Items
INSERT INTO accounts (id, email, password_hash, role, status)
SELECT 'acc-demo-player', 'demo@chronos.gg', '123456', 'PLAYER', 'ACTIVE'
WHERE NOT EXISTS (SELECT 1 FROM accounts WHERE email = 'demo@chronos.gg');

INSERT INTO accounts (id, email, password_hash, role, status)
SELECT 'acc-admin-gm', 'admin@chronos.gg', 'admin123', 'ADMIN', 'ACTIVE'
WHERE NOT EXISTS (SELECT 1 FROM accounts WHERE email = 'admin@chronos.gg');

INSERT INTO characters (id, account_id, class_code, name, level, exp, mastery_points, unspent_attr_points, unspent_skill_points, stat_str, stat_int, stat_vit, stat_agi, gold, current_zone_id)
SELECT 'char-demo-assassin', 'acc-demo-player', 'ASSASSIN', 'ShadowSon', 10, 4500, 10, 6, 8, 18, 10, 14, 28, 2500, 'Z1'
WHERE NOT EXISTS (SELECT 1 FROM characters WHERE id = 'char-demo-assassin');

INSERT INTO character_skills (character_id, skill_id, allocated_rank, is_active_exclusive)
SELECT 'char-demo-assassin', 'SKL_ASN_STRIKE', 3, FALSE
WHERE NOT EXISTS (SELECT 1 FROM character_skills WHERE character_id = 'char-demo-assassin' AND skill_id = 'SKL_ASN_STRIKE');

INSERT INTO item_instances (id, item_template_id, owner_character_id, owner_account_id, location, equipped_slot, enhance_level, rolled_affixes)
SELECT 'itm-inst-1', 'ITM-COM-Z1-ASN', 'char-demo-assassin', 'acc-demo-player', 'EQUIPPED', 'WEAPON', 0, '[]'
WHERE NOT EXISTS (SELECT 1 FROM item_instances WHERE id = 'itm-inst-1');

INSERT INTO item_instances (id, item_template_id, owner_character_id, owner_account_id, location, equipped_slot, enhance_level, rolled_affixes)
SELECT 'itm-inst-2', 'ITM-LEG-Z2-ASN', 'char-demo-assassin', 'acc-demo-player', 'INVENTORY', NULL, 3, '[{"code":"PFX_DOT_DMG","value":18.5},{"code":"SFX_CRIT_DMG","value":22.0}]'
WHERE NOT EXISTS (SELECT 1 FROM item_instances WHERE id = 'itm-inst-2');

INSERT INTO item_instances (id, item_template_id, owner_character_id, owner_account_id, location, equipped_slot, enhance_level, rolled_affixes)
SELECT 'itm-inst-3', 'ITM-MYT-Z2-ASN', 'char-demo-assassin', 'acc-demo-player', 'INVENTORY', NULL, 5, '[{"code":"PFX_FLAT_HP","value":310},{"code":"SFX_EVASION","value":11.5}]'
WHERE NOT EXISTS (SELECT 1 FROM item_instances WHERE id = 'itm-inst-3');

INSERT INTO item_instances (id, item_template_id, owner_character_id, owner_account_id, location, equipped_slot, enhance_level, rolled_affixes)
SELECT 'itm-inst-4', 'ITM-MYT-Z1-KNT', 'char-demo-assassin', 'acc-demo-player', 'INVENTORY', NULL, 0, '[{"code":"PFX_RETALIATION","value":95}]'
WHERE NOT EXISTS (SELECT 1 FROM item_instances WHERE id = 'itm-inst-4');
