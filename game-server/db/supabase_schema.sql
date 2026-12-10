-- =============================================================================
-- CHRONOS REALM 2D — SUPABASE (POSTGRESQL 15/16) PRODUCTION SCHEMA
-- Copy & Paste toàn bộ file này vào: Supabase Dashboard -> SQL Editor -> Run
--
-- Bao gồm:
--   1. 14 Bảng chuẩn ERD (JSONB, TIMESTAMPTZ, Foreign Keys, Indexes)
--   2. Ràng buộc nghiệp vụ ngay tại tầng Database (Triggers + Check + Partial Index):
--      - BR-CLS-01  : Tối đa 5 nhân vật / tài khoản
--      - BR-ITEM-01 : Khóa trang bị theo đúng Class & đúng cấp độ
--      - BR-LOOT-01 : Legendary & Mythic CHỈ được gán cho ZONE_BOSS
--      - BR-BUILD-03: Tối đa 1 Kỹ năng Độc tôn (Exclusive) đang bật / nhân vật
--   3. Row Level Security (RLS) chuẩn Supabase chống sửa dữ liệu từ trình duyệt
--   4. Seed Data đầy đủ (5 Class, 5 Vùng, 5 Trùm Vùng, Grim Dawn Skills, 5 Set Endgame)
-- =============================================================================

CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- =============================================================================
-- 1. TABLES (14 CORE ERD TABLES)
-- =============================================================================

CREATE TABLE IF NOT EXISTS public.accounts (
    id              VARCHAR(64) PRIMARY KEY DEFAULT gen_random_uuid()::text,
    email           VARCHAR(160) NOT NULL UNIQUE,
    password_hash   VARCHAR(255) NOT NULL,
    role            VARCHAR(20)  NOT NULL DEFAULT 'PLAYER' CHECK (role IN ('PLAYER', 'GM', 'ADMIN')),
    status          VARCHAR(20)  NOT NULL DEFAULT 'ACTIVE' CHECK (status IN ('ACTIVE', 'BANNED')),
    banned_until    TIMESTAMPTZ  NULL,
    created_at      TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.classes (
    code                    VARCHAR(20)  PRIMARY KEY CHECK (code IN ('FIGHTER', 'MAGE', 'KNIGHT', 'HEALER', 'ASSASSIN')),
    name                    VARCHAR(80)  NOT NULL,
    role                    VARCHAR(120) NOT NULL,
    base_hp                 INT          NOT NULL CHECK (base_hp > 0),
    base_mp                 INT          NOT NULL CHECK (base_mp >= 0),
    primary_weapon          VARCHAR(120) NOT NULL,
    mastery_stat_per_point  JSONB        NOT NULL DEFAULT '{}'::jsonb
);

CREATE TABLE IF NOT EXISTS public.zones (
    id                      VARCHAR(16)  PRIMARY KEY,
    name                    VARCHAR(120) NOT NULL,
    min_level               INT          NOT NULL CHECK (min_level >= 1),
    max_level               INT          NOT NULL CHECK (max_level >= min_level),
    max_players_per_channel INT          NOT NULL DEFAULT 25 CHECK (max_players_per_channel BETWEEN 1 AND 100),
    tilemap_asset_url       VARCHAR(255) NOT NULL
);

CREATE TABLE IF NOT EXISTS public.monsters (
    id                  VARCHAR(64)  PRIMARY KEY,
    zone_id             VARCHAR(16)  NOT NULL REFERENCES public.zones(id) ON DELETE RESTRICT,
    name                VARCHAR(120) NOT NULL,
    tier                VARCHAR(20)  NOT NULL CHECK (tier IN ('NORMAL', 'ELITE', 'ZONE_BOSS')),
    level               INT          NOT NULL CHECK (level >= 1),
    max_hp              BIGINT       NOT NULL CHECK (max_hp > 0),
    attack_power        INT          NOT NULL CHECK (attack_power >= 0),
    respawn_seconds     INT          NOT NULL CHECK (respawn_seconds > 0),
    sprite_asset_url    VARCHAR(255) NOT NULL,
    behavior_config     JSONB        NOT NULL DEFAULT '{}'::jsonb
);

CREATE TABLE IF NOT EXISTS public.skill_definitions (
    id                  VARCHAR(64)  PRIMARY KEY,
    class_code          VARCHAR(20)  NOT NULL REFERENCES public.classes(code) ON DELETE RESTRICT,
    parent_skill_id     VARCHAR(64)  NULL REFERENCES public.skill_definitions(id) ON DELETE SET NULL,
    name                VARCHAR(120) NOT NULL,
    node_type           VARCHAR(20)  NOT NULL CHECK (node_type IN ('ACTIVE', 'PASSIVE', 'MODIFIER', 'TRANSMUTER', 'EXCLUSIVE')),
    required_mastery    INT          NOT NULL CHECK (required_mastery BETWEEN 1 AND 50),
    max_rank            INT          NOT NULL CHECK (max_rank >= 1),
    hard_cap_bonus      INT          NOT NULL DEFAULT 6 CHECK (hard_cap_bonus >= 0),
    effect_config       JSONB        NOT NULL DEFAULT '{}'::jsonb
);

CREATE TABLE IF NOT EXISTS public.item_sets (
    id                  VARCHAR(64)  PRIMARY KEY,
    name                VARCHAR(120) NOT NULL,
    required_class      VARCHAR(20)  NOT NULL REFERENCES public.classes(code) ON DELETE RESTRICT,
    min_level           INT          NOT NULL CHECK (min_level >= 1),
    total_pieces        INT          NOT NULL DEFAULT 6 CHECK (total_pieces IN (4, 6))
);

CREATE TABLE IF NOT EXISTS public.item_set_bonuses (
    id                  VARCHAR(64) PRIMARY KEY DEFAULT gen_random_uuid()::text,
    set_id              VARCHAR(64) NOT NULL REFERENCES public.item_sets(id) ON DELETE CASCADE,
    required_pieces     INT         NOT NULL CHECK (required_pieces IN (2, 4, 6)),
    bonus_stats         JSONB       NOT NULL DEFAULT '{}'::jsonb,
    special_passive     JSONB       NULL,
    UNIQUE (set_id, required_pieces)
);

CREATE TABLE IF NOT EXISTS public.item_templates (
    id                  VARCHAR(64)  PRIMARY KEY,
    name                VARCHAR(160) NOT NULL,
    slot                VARCHAR(24)  NOT NULL CHECK (slot IN ('WEAPON', 'OFFHAND', 'ARMOR', 'HELM', 'BOOTS', 'ACCESSORY', 'CONSUMABLE', 'MATERIAL')),
    rarity              VARCHAR(20)  NOT NULL CHECK (rarity IN ('COMMON', 'UNCOMMON', 'RARE', 'EPIC', 'LEGENDARY', 'MYTHIC')),
    required_class      VARCHAR(20)  NULL REFERENCES public.classes(code) ON DELETE RESTRICT,
    required_level      INT          NOT NULL DEFAULT 1 CHECK (required_level BETWEEN 1 AND 60),
    set_id              VARCHAR(64)  NULL REFERENCES public.item_sets(id) ON DELETE SET NULL,
    base_stats          JSONB        NOT NULL DEFAULT '{}'::jsonb,
    affix_pool          JSONB        NOT NULL DEFAULT '[]'::jsonb,
    unique_passive      JSONB        NULL,
    CONSTRAINT chk_class_locked_equipment CHECK (
        slot IN ('CONSUMABLE', 'MATERIAL') OR required_class IS NOT NULL
    )
);

CREATE TABLE IF NOT EXISTS public.drop_tables (
    id                  VARCHAR(64)    PRIMARY KEY DEFAULT gen_random_uuid()::text,
    monster_id          VARCHAR(64)    NOT NULL REFERENCES public.monsters(id) ON DELETE CASCADE,
    item_template_id    VARCHAR(64)    NOT NULL REFERENCES public.item_templates(id) ON DELETE CASCADE,
    drop_rate           NUMERIC(10, 6) NOT NULL CHECK (drop_rate > 0 AND drop_rate <= 1),
    boss_only_validated BOOLEAN        NOT NULL DEFAULT TRUE,
    UNIQUE (monster_id, item_template_id)
);

CREATE TABLE IF NOT EXISTS public.characters (
    id                      VARCHAR(64) PRIMARY KEY DEFAULT gen_random_uuid()::text,
    account_id              VARCHAR(64) NOT NULL REFERENCES public.accounts(id) ON DELETE CASCADE,
    class_code              VARCHAR(20) NOT NULL REFERENCES public.classes(code) ON DELETE RESTRICT,
    name                    VARCHAR(64) NOT NULL UNIQUE,
    level                   INT         NOT NULL DEFAULT 1 CHECK (level BETWEEN 1 AND 60),
    exp                     BIGINT      NOT NULL DEFAULT 0 CHECK (exp >= 0),
    mastery_points          INT         NOT NULL DEFAULT 1 CHECK (mastery_points BETWEEN 0 AND 50),
    unspent_attr_points     INT         NOT NULL DEFAULT 3 CHECK (unspent_attr_points >= 0),
    unspent_skill_points    INT         NOT NULL DEFAULT 3 CHECK (unspent_skill_points >= 0),
    stat_str                INT         NOT NULL DEFAULT 10,
    stat_int                INT         NOT NULL DEFAULT 10,
    stat_vit                INT         NOT NULL DEFAULT 10,
    stat_agi                INT         NOT NULL DEFAULT 10,
    gold                    BIGINT      NOT NULL DEFAULT 500 CHECK (gold >= 0),
    current_zone_id         VARCHAR(16) NOT NULL REFERENCES public.zones(id) ON DELETE RESTRICT,
    respec_count            INT         NOT NULL DEFAULT 0 CHECK (respec_count >= 0),
    created_at              TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.character_skills (
    character_id            VARCHAR(64) NOT NULL REFERENCES public.characters(id) ON DELETE CASCADE,
    skill_id                VARCHAR(64) NOT NULL REFERENCES public.skill_definitions(id) ON DELETE RESTRICT,
    allocated_rank          INT         NOT NULL DEFAULT 1 CHECK (allocated_rank >= 1),
    is_active_exclusive     BOOLEAN     NOT NULL DEFAULT FALSE,
    PRIMARY KEY (character_id, skill_id)
);

CREATE TABLE IF NOT EXISTS public.item_instances (
    id                      VARCHAR(64) PRIMARY KEY DEFAULT gen_random_uuid()::text,
    item_template_id        VARCHAR(64) NOT NULL REFERENCES public.item_templates(id) ON DELETE RESTRICT,
    owner_character_id      VARCHAR(64) NULL REFERENCES public.characters(id) ON DELETE CASCADE,
    owner_account_id        VARCHAR(64) NOT NULL REFERENCES public.accounts(id) ON DELETE CASCADE,
    location                VARCHAR(24) NOT NULL DEFAULT 'INVENTORY' CHECK (location IN ('INVENTORY', 'EQUIPPED', 'SHARED_STASH', 'MAILBOX')),
    equipped_slot           VARCHAR(24) NULL CHECK (equipped_slot IS NULL OR equipped_slot IN ('WEAPON', 'OFFHAND', 'ARMOR', 'HELM', 'BOOTS', 'ACCESSORY')),
    enhance_level           INT         NOT NULL DEFAULT 0 CHECK (enhance_level BETWEEN 0 AND 10),
    rolled_affixes          JSONB       NOT NULL DEFAULT '[]'::jsonb,
    created_at              TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.loot_audit_logs (
    id                      VARCHAR(64) PRIMARY KEY DEFAULT gen_random_uuid()::text,
    character_id            VARCHAR(64) NOT NULL REFERENCES public.characters(id) ON DELETE CASCADE,
    monster_id              VARCHAR(64) NOT NULL REFERENCES public.monsters(id) ON DELETE RESTRICT,
    item_instance_id        VARCHAR(64) NOT NULL REFERENCES public.item_instances(id) ON DELETE CASCADE,
    rarity                  VARCHAR(20) NOT NULL CHECK (rarity IN ('LEGENDARY', 'MYTHIC')),
    zone_id                 VARCHAR(16) NOT NULL REFERENCES public.zones(id) ON DELETE RESTRICT,
    dropped_at              TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.admin_audit_logs (
    id                      VARCHAR(64)  PRIMARY KEY DEFAULT gen_random_uuid()::text,
    admin_account_id        VARCHAR(64)  NOT NULL REFERENCES public.accounts(id) ON DELETE RESTRICT,
    action                  VARCHAR(64)  NOT NULL,
    target_entity           VARCHAR(120) NOT NULL,
    before_value            JSONB        NULL,
    after_value             JSONB        NULL,
    reason                  VARCHAR(255) NOT NULL,
    created_at              TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);

-- =============================================================================
-- 2. INDEXES (TỐI ƯU HIỆU NĂNG CHỊU TẢI & RÀNG BUỘC PARTIAL UNIQUE)
-- =============================================================================

CREATE INDEX IF NOT EXISTS idx_characters_account      ON public.characters (account_id);
CREATE INDEX IF NOT EXISTS idx_characters_zone         ON public.characters (current_zone_id);
CREATE INDEX IF NOT EXISTS idx_monsters_zone_tier      ON public.monsters (zone_id, tier);
CREATE INDEX IF NOT EXISTS idx_skills_class            ON public.skill_definitions (class_code, required_mastery);
CREATE INDEX IF NOT EXISTS idx_items_owner_char_loc    ON public.item_instances (owner_character_id, location);
CREATE INDEX IF NOT EXISTS idx_items_owner_acc_stash   ON public.item_instances (owner_account_id) WHERE location = 'SHARED_STASH';
CREATE INDEX IF NOT EXISTS idx_loot_audit_dropped_at   ON public.loot_audit_logs (dropped_at DESC);
CREATE INDEX IF NOT EXISTS idx_admin_audit_created_at  ON public.admin_audit_logs (created_at DESC);

-- BR-BUILD-03: Mỗi nhân vật chỉ được kích hoạt tối đa 1 Kỹ năng Độc tôn (Exclusive)
CREATE UNIQUE INDEX IF NOT EXISTS idx_one_exclusive_skill_per_char
    ON public.character_skills (character_id)
    WHERE is_active_exclusive = TRUE;

-- Mỗi nhân vật chỉ được mặc tối đa 1 vật phẩm trên mỗi ô trang bị
CREATE UNIQUE INDEX IF NOT EXISTS idx_one_equipped_item_per_slot
    ON public.item_instances (owner_character_id, equipped_slot)
    WHERE location = 'EQUIPPED' AND equipped_slot IS NOT NULL;

-- =============================================================================
-- 3. DATABASE-LEVEL BUSINESS RULE TRIGGERS (DEFENSE IN DEPTH)
-- =============================================================================

-- Trigger 1 (BR-LOOT-01): Cấm gán đồ LEGENDARY / MYTHIC cho quái không phải ZONE_BOSS
CREATE OR REPLACE FUNCTION public.fn_validate_boss_only_drop()
RETURNS TRIGGER AS $$
DECLARE
    v_monster_tier VARCHAR(20);
    v_item_rarity  VARCHAR(20);
BEGIN
    SELECT tier INTO v_monster_tier FROM public.monsters WHERE id = NEW.monster_id;
    SELECT rarity INTO v_item_rarity FROM public.item_templates WHERE id = NEW.item_template_id;

    IF v_item_rarity IN ('LEGENDARY', 'MYTHIC') AND v_monster_tier <> 'ZONE_BOSS' THEN
        RAISE EXCEPTION 'BR-LOOT-01 VIOLATION: Vat pham % chi duoc phep roi tu ZONE_BOSS (monster_id=% la %)',
            v_item_rarity, NEW.monster_id, v_monster_tier;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_validate_boss_only_drop ON public.drop_tables;
CREATE TRIGGER trg_validate_boss_only_drop
    BEFORE INSERT OR UPDATE ON public.drop_tables
    FOR EACH ROW EXECUTE FUNCTION public.fn_validate_boss_only_drop();

-- Trigger 2 (BR-ITEM-01): Cấm trang bị vật phẩm sai Class hoặc chưa đủ cấp
CREATE OR REPLACE FUNCTION public.fn_validate_equip_class()
RETURNS TRIGGER AS $$
DECLARE
    v_char_class VARCHAR(20);
    v_char_level INT;
    v_req_class  VARCHAR(20);
    v_req_level  INT;
BEGIN
    IF NEW.location = 'EQUIPPED' THEN
        IF NEW.owner_character_id IS NULL THEN
            RAISE EXCEPTION 'BR-ITEM-01 VIOLATION: Trang bi dang mac phai thuoc ve 1 nhan vat cu the';
        END IF;

        SELECT class_code, level INTO v_char_class, v_char_level
        FROM public.characters WHERE id = NEW.owner_character_id;

        SELECT required_class, required_level INTO v_req_class, v_req_level
        FROM public.item_templates WHERE id = NEW.item_template_id;

        IF v_req_class IS NOT NULL AND v_req_class <> v_char_class THEN
            RAISE EXCEPTION 'ERR_CLASS_RESTRICTED: Vat pham yeu cau Class %, nhan vat dang la %', v_req_class, v_char_class;
        END IF;

        IF v_char_level < v_req_level THEN
            RAISE EXCEPTION 'ERR_LEVEL_TOO_LOW: Vat pham yeu cau Lv.%, nhan vat dang o Lv.%', v_req_level, v_char_level;
        END IF;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_validate_equip_class ON public.item_instances;
CREATE TRIGGER trg_validate_equip_class
    BEFORE INSERT OR UPDATE ON public.item_instances
    FOR EACH ROW EXECUTE FUNCTION public.fn_validate_equip_class();

-- Trigger 3 (BR-CLS-01): Giới hạn tối đa 5 nhân vật / tài khoản
CREATE OR REPLACE FUNCTION public.fn_validate_max_characters()
RETURNS TRIGGER AS $$
DECLARE
    v_count INT;
BEGIN
    SELECT COUNT(*) INTO v_count FROM public.characters WHERE account_id = NEW.account_id;
    IF v_count >= 5 THEN
        RAISE EXCEPTION 'MAX_CHARACTERS_REACHED: Tai khoan % da dat toi da 5 nhan vat', NEW.account_id;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_validate_max_characters ON public.characters;
CREATE TRIGGER trg_validate_max_characters
    BEFORE INSERT ON public.characters
    FOR EACH ROW EXECUTE FUNCTION public.fn_validate_max_characters();

-- =============================================================================
-- 4. SUPABASE ROW LEVEL SECURITY (RLS) — BẢO MẬT SERVER-AUTHORITATIVE
-- Chặn toàn bộ thao tác ghi/sửa trực tiếp từ trình duyệt (anon key);
-- Chỉ Kotlin Microservices (kết nối PostgreSQL JDBC) được quyền ghi dữ liệu!
-- =============================================================================

ALTER TABLE public.accounts          ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.classes           ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.zones             ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.monsters          ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.skill_definitions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.item_sets         ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.item_set_bonuses  ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.item_templates    ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.drop_tables       ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.characters        ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.character_skills  ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.item_instances    ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.loot_audit_logs   ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.admin_audit_logs  ENABLE ROW LEVEL SECURITY;

-- Cho phép công khai CHỈ ĐỌC (SELECT) các bảng danh mục tĩnh cho Web Portal / Wiki
DROP POLICY IF EXISTS "Public read classes"           ON public.classes;
CREATE POLICY "Public read classes"           ON public.classes           FOR SELECT USING (true);

DROP POLICY IF EXISTS "Public read zones"             ON public.zones;
CREATE POLICY "Public read zones"             ON public.zones             FOR SELECT USING (true);

DROP POLICY IF EXISTS "Public read monsters"          ON public.monsters;
CREATE POLICY "Public read monsters"          ON public.monsters          FOR SELECT USING (true);

DROP POLICY IF EXISTS "Public read skill_definitions" ON public.skill_definitions;
CREATE POLICY "Public read skill_definitions" ON public.skill_definitions FOR SELECT USING (true);

DROP POLICY IF EXISTS "Public read item_sets"         ON public.item_sets;
CREATE POLICY "Public read item_sets"         ON public.item_sets         FOR SELECT USING (true);

DROP POLICY IF EXISTS "Public read item_set_bonuses"  ON public.item_set_bonuses;
CREATE POLICY "Public read item_set_bonuses"  ON public.item_set_bonuses  FOR SELECT USING (true);

DROP POLICY IF EXISTS "Public read item_templates"    ON public.item_templates;
CREATE POLICY "Public read item_templates"    ON public.item_templates    FOR SELECT USING (true);

-- Các bảng nhạy cảm (accounts, characters, item_instances, audit_logs, drop_tables):
-- Không tạo policy cho anon/authenticated -> mặc định DENY ALL từ trình duyệt, chỉ Backend Server truy cập!

-- =============================================================================
-- 5. SEED DATA (IDEMPOTENT — CHẠY LẠI NHIỀU LẦN KHÔNG LỖI)
-- =============================================================================

INSERT INTO public.classes (code, name, role, base_hp, base_mp, primary_weapon, mastery_stat_per_point) VALUES
    ('FIGHTER',  'Đấu Sĩ',   'Melee Bruiser / DPS',         140,  60, 'Găng Tay Chiến / Đại Đao',      '{"hp":14,"mp":4,"str":2,"vit":1}'::jsonb),
    ('MAGE',     'Pháp Sư',  'Ranged Elemental AoE',         95, 140, 'Trượng Phép / Cầu Pha Lê',      '{"hp":8,"mp":16,"int":2,"agi":1}'::jsonb),
    ('KNIGHT',   'Hiệp Sĩ',  'Tank / Taunt / Retaliation',  180,  70, 'Kiếm & Khiên Nặng',             '{"hp":20,"mp":5,"vit":2,"str":1}'::jsonb),
    ('HEALER',   'Healer',   'Support / Heal / Cleanse',    110, 130, 'Quyền Trượng Thánh / Thánh Thư','{"hp":10,"mp":15,"int":2,"vit":1}'::jsonb),
    ('ASSASSIN', 'Sát Thủ',  'Burst DPS / Stealth / Poison',105,  85, 'Song Chủy Thủ / Phi Tiêu',      '{"hp":10,"mp":8,"agi":2,"str":1}'::jsonb)
ON CONFLICT (code) DO NOTHING;

INSERT INTO public.zones (id, name, min_level, max_level, max_players_per_channel, tilemap_asset_url) VALUES
    ('Z1', 'Rừng Nguyên Sinh',   1, 12, 25, 'r2://maps/z1_forest.json'),
    ('Z2', 'Đầm Lầy Độc Tố',    13, 25, 25, 'r2://maps/z2_swamp.json'),
    ('Z3', 'Hẻm Núi Dung Nham', 26, 38, 25, 'r2://maps/z3_volcano.json'),
    ('Z4', 'Phế Tích Băng Giá', 39, 50, 25, 'r2://maps/z4_glacier.json'),
    ('Z5', 'Vực Thẳm Hắc Ám',   51, 60, 25, 'r2://maps/z5_void.json')
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.monsters (id, zone_id, name, tier, level, max_hp, attack_power, respawn_seconds, sprite_asset_url, behavior_config) VALUES
    ('MOB_Z1_WOLF',      'Z1', 'Sói Rừng Xám',        'NORMAL',    5,     450,   22,   15, 'r2://mobs/z1_wolf.png',      '{"ai":"melee_patrol"}'::jsonb),
    ('ELITE_Z1_BEAR',    'Z1', 'Gấu Nâu Cuồng Nộ',    'ELITE',    10,    2200,   58,  120, 'r2://mobs/z1_bear.png',      '{"ai":"charge_knockback"}'::jsonb),
    ('BOSS_Z1_TREANT',   'Z1', 'Mộc Tinh Cổ Thụ',     'ZONE_BOSS',12,   25000,  120, 1800, 'r2://bosses/z1_treant.png',  '{"skills":["root_snare","branch_sweep"]}'::jsonb),
    ('BOSS_Z2_HYDRA',    'Z2', 'Xà Vương Đầm Lầy',    'ZONE_BOSS',25,   85000,  260, 2700, 'r2://bosses/z2_hydra.png',   '{"skills":["venom_pool","triple_bite"]}'::jsonb),
    ('BOSS_Z3_IGNIS',    'Z3', 'Hỏa Long Thiết Giáp', 'ZONE_BOSS',38,  220000,  480, 3600, 'r2://bosses/z3_ignis.png',   '{"skills":["floor_magma_breath"]}'::jsonb),
    ('BOSS_Z4_EMPRESS',  'Z4', 'Nữ Hoàng Băng Giá',   'ZONE_BOSS',50,  520000,  740, 5400, 'r2://bosses/z4_empress.png', '{"skills":["frostbite_stack","ice_nova"]}'::jsonb),
    ('BOSS_Z5_OVERLORD', 'Z5', 'Chúa Tể Hư Không',    'ZONE_BOSS',60, 1400000, 1250, 7200, 'r2://bosses/z5_overlord.png','{"phases":2,"skills":["void_clone","dark_rift"]}'::jsonb)
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.skill_definitions (id, class_code, parent_skill_id, name, node_type, required_mastery, max_rank, hard_cap_bonus, effect_config) VALUES
    ('SKL_ASN_STRIKE',    'ASSASSIN', NULL,              'Đoạt Mệnh Đâm',                 'ACTIVE',     1, 12, 6, '{"dmg_pct":145,"cooldown":2.0}'::jsonb),
    ('SKL_ASN_POISON_TR', 'ASSASSIN', 'SKL_ASN_STRIKE',  'Lưỡi Dao Tẩm Độc (Transmuter)', 'TRANSMUTER',10,  1, 0, '{"convert_dot_pct":60,"max_stacks":5,"armor_shred_pct":15}'::jsonb),
    ('SKL_ASN_STEALTH',   'ASSASSIN', NULL,              'Bước Chân Bóng Đêm',            'ACTIVE',    10, 12, 6, '{"duration":4.0,"crit_bonus_pct":40}'::jsonb),
    ('SKL_ASN_EXEC_AURA', 'ASSASSIN', NULL,              'Ấn Ký Dạ Sát (Exclusive)',      'EXCLUSIVE', 50, 12, 6, '{"crit_dmg_pct":35,"evasion_pct":15}'::jsonb),
    ('SKL_FGT_COMBO',     'FIGHTER',  NULL,              'Liên Hoàn Quyền',               'ACTIVE',     1, 12, 6, '{"hits":3,"dmg_pct":70}'::jsonb),
    ('SKL_FGT_HEAVY_TR',  'FIGHTER',  'SKL_FGT_COMBO',   'Trọng Quyền (Transmuter)',      'TRANSMUTER',10,  1, 0, '{"cooldown":4.0,"dmg_mult":2.5,"aoe_stun":1.5}'::jsonb),
    ('SKL_MGE_FIREBALL',  'MAGE',     NULL,              'Cầu Lửa',                       'ACTIVE',     1, 12, 6, '{"element":"FIRE","dmg_pct":160}'::jsonb),
    ('SKL_MGE_FROST_TR',  'MAGE',     'SKL_MGE_FIREBALL','Chuyển Hóa Băng (Transmuter)',  'TRANSMUTER',10,  1, 0, '{"element":"ICE","freeze_chance":0.35}'::jsonb),
    ('SKL_KNT_SHIELD',    'KNIGHT',   NULL,              'Khiên Chắn Thánh Kỵ',           'ACTIVE',     1, 12, 6, '{"block_pct":35,"taunt_radius":5}'::jsonb),
    ('SKL_HLR_CIRCLE',    'HEALER',   NULL,              'Vòng Tròn Trị Liệu',            'ACTIVE',     1, 12, 6, '{"heal_pct":28,"radius":6}'::jsonb)
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.item_sets (id, name, required_class, min_level, total_pieces) VALUES
    ('SET_FGT_WARLORD', 'Huyết Chiến Liệt Hỏa', 'FIGHTER',  60, 6),
    ('SET_MGE_ASTRAL',  'Tinh Tú Nguyên Tố',    'MAGE',     60, 6),
    ('SET_KNT_AEGIS',   'Pháo Đài Thánh Kỵ',    'KNIGHT',   60, 6),
    ('SET_HLR_SERAPH',  'Thánh Quang Cứu Rỗi',  'HEALER',   60, 6),
    ('SET_ASN_PHANTOM', 'Vô Ảnh Dạ Sát',        'ASSASSIN', 60, 6)
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.item_set_bonuses (id, set_id, required_pieces, bonus_stats, special_passive) VALUES
    ('SB_ASN_2', 'SET_ASN_PHANTOM', 2, '{"crit_rate_pct":10,"move_speed_pct":12,"evasion_pct":12}'::jsonb, NULL),
    ('SB_ASN_4', 'SET_ASN_PHANTOM', 4, '{"crit_dmg_pct":25,"dot_dmg_pct":20,"skill_tree_bonus":1}'::jsonb, NULL),
    ('SB_ASN_6', 'SET_ASN_PHANTOM', 6, '{}'::jsonb, '{"name":"Ảnh Bộ Tuyệt Mệnh","clone_hits":2,"clone_dmg_ratio":0.45}'::jsonb)
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.item_templates (id, name, slot, rarity, required_class, required_level, set_id, base_stats, affix_pool, unique_passive) VALUES
    ('ITM-COM-Z1-ASN', 'Song Chủy Thủ Tân Thủ',   'WEAPON',  'COMMON',    'ASSASSIN',  1, NULL,              '{"phys_atk":28}'::jsonb,                      '[]'::jsonb, NULL),
    ('ITM-COM-Z1-FGT', 'Găng Tay Tân Thủ',        'WEAPON',  'COMMON',    'FIGHTER',   1, NULL,              '{"phys_atk":32}'::jsonb,                      '[]'::jsonb, NULL),
    ('ITM-COM-Z1-MGE', 'Trượng Gỗ Tân Thủ',       'WEAPON',  'COMMON',    'MAGE',      1, NULL,              '{"magic_atk":34}'::jsonb,                     '[]'::jsonb, NULL),
    ('ITM-COM-Z1-KNT', 'Kiếm Sắt Tân Thủ',        'WEAPON',  'COMMON',    'KNIGHT',    1, NULL,              '{"phys_atk":24,"armor":15}'::jsonb,           '[]'::jsonb, NULL),
    ('ITM-COM-Z1-HLR', 'Quyền Trượng Gỗ Thánh',   'WEAPON',  'COMMON',    'HEALER',    1, NULL,              '{"magic_atk":22,"heal_pwr":18}'::jsonb,       '[]'::jsonb, NULL),
    ('ITM-LEG-Z2-ASN', 'Nanh Xà Vương',           'WEAPON',  'LEGENDARY', 'ASSASSIN', 10, 'SET_ASN_PHANTOM', '{"phys_atk":185,"crit_rate":12}'::jsonb,      '["PFX_DOT_DMG","SFX_CRIT_DMG"]'::jsonb,   '{"name":"Nọc Độc Ăn Mòn","detonate_pct":130}'::jsonb),
    ('ITM-MYT-Z2-ASN', 'Dạ Hành Y Da Xà Vương',   'ARMOR',   'MYTHIC',    'ASSASSIN', 10, 'SET_ASN_PHANTOM', '{"hp":420,"evasion":16}'::jsonb,              '["PFX_FLAT_HP","SFX_EVASION"]'::jsonb,    '{"name":"Lột Xác Ảnh Độc","clone_explode":true}'::jsonb),
    ('ITM-MYT-Z1-KNT', 'Tâm Mộc Bất Diệt',        'OFFHAND', 'MYTHIC',    'KNIGHT',   10, 'SET_KNT_AEGIS',   '{"armor":280,"block_chance":18}'::jsonb,      '["PFX_RETALIATION","SFX_BLOCK_CHANCE"]'::jsonb, '{"name":"Bám Rễ Bất Khuất","reflect_armor_pct":120}'::jsonb),
    ('ITM-MYT-Z5-ASN', 'Song Đao Vô Ảnh',         'WEAPON',  'MYTHIC',    'ASSASSIN', 60, 'SET_ASN_PHANTOM', '{"phys_atk":465,"attack_speed":1.45}'::jsonb, '["PFX_ARMOR_PEN","SFX_CRIT_RATE"]'::jsonb,'{"name":"Nhất Kích Đoạt Hồn","stealth_crit":1.0}'::jsonb)
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.drop_tables (id, monster_id, item_template_id, drop_rate, boss_only_validated) VALUES
    ('DT_Z1_MYT_KNT', 'BOSS_Z1_TREANT',   'ITM-MYT-Z1-KNT', 0.001500, TRUE),
    ('DT_Z2_LEG_ASN', 'BOSS_Z2_HYDRA',    'ITM-LEG-Z2-ASN', 0.010000, TRUE),
    ('DT_Z2_MYT_ASN', 'BOSS_Z2_HYDRA',    'ITM-MYT-Z2-ASN', 0.001500, TRUE),
    ('DT_Z5_MYT_ASN', 'BOSS_Z5_OVERLORD', 'ITM-MYT-Z5-ASN', 0.001500, TRUE)
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.accounts (id, email, password_hash, role, status) VALUES
    ('acc-demo-player', 'demo@chronos.gg',  '123456',   'PLAYER', 'ACTIVE'),
    ('acc-admin-gm',    'admin@chronos.gg', 'admin123', 'ADMIN',  'ACTIVE')
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.characters (id, account_id, class_code, name, level, exp, mastery_points, unspent_attr_points, unspent_skill_points, stat_str, stat_int, stat_vit, stat_agi, gold, current_zone_id) VALUES
    ('char-demo-assassin', 'acc-demo-player', 'ASSASSIN', 'ShadowSon', 10, 4500, 10, 6, 8, 18, 10, 14, 28, 2500, 'Z1')
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.character_skills (character_id, skill_id, allocated_rank, is_active_exclusive) VALUES
    ('char-demo-assassin', 'SKL_ASN_STRIKE', 3, FALSE)
ON CONFLICT (character_id, skill_id) DO NOTHING;

INSERT INTO public.item_instances (id, item_template_id, owner_character_id, owner_account_id, location, equipped_slot, enhance_level, rolled_affixes) VALUES
    ('itm-inst-1', 'ITM-COM-Z1-ASN', 'char-demo-assassin', 'acc-demo-player', 'EQUIPPED',  'WEAPON', 0, '[]'::jsonb),
    ('itm-inst-2', 'ITM-LEG-Z2-ASN', 'char-demo-assassin', 'acc-demo-player', 'INVENTORY', NULL,     3, '[{"code":"PFX_DOT_DMG","value":18.5},{"code":"SFX_CRIT_DMG","value":22.0}]'::jsonb),
    ('itm-inst-3', 'ITM-MYT-Z2-ASN', 'char-demo-assassin', 'acc-demo-player', 'INVENTORY', NULL,     5, '[{"code":"PFX_FLAT_HP","value":310},{"code":"SFX_EVASION","value":11.5}]'::jsonb),
    ('itm-inst-4', 'ITM-MYT-Z1-KNT', 'char-demo-assassin', 'acc-demo-player', 'INVENTORY', NULL,     0, '[{"code":"PFX_RETALIATION","value":95}]'::jsonb)
ON CONFLICT (id) DO NOTHING;
