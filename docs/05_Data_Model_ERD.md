# 05. MÔ HÌNH DỮ LIỆU NGHIỆP VỤ (CONCEPTUAL DATA MODEL & ERD)
**Dự án:** Chronos Realm 2D (Web MMORPG 2D)  
**Phiên bản:** 1.0 | **Hệ quản trị mục tiêu:** PostgreSQL (Lưu trữ bền vững) + Redis/RAM (Trạng thái Real-time)  

---

## 1. Sơ đồ Thực thể — Mối quan hệ (Entity-Relationship Diagram)

```mermaid
erDiagram
    ACCOUNTS ||--o{ CHARACTERS : "sở hữu (tối đa 5)"
    ACCOUNTS ||--o{ ADMIN_AUDIT_LOGS : "thực hiện (nếu là Admin)"
    CLASSES ||--o{ CHARACTERS : "quy định hệ phái"
    CLASSES ||--o{ SKILL_DEFINITIONS : "sở hữu cây kỹ năng"
    CLASSES ||--o{ ITEM_TEMPLATES : "khóa trang bị (required_class)"

    CHARACTERS ||--o{ CHARACTER_SKILLS : "phân bổ điểm (Grim Dawn)"
    SKILL_DEFINITIONS ||--o{ CHARACTER_SKILLS : "tham chiếu node"
    SKILL_DEFINITIONS ||--o{ SKILL_DEFINITIONS : "parent_skill_id (Modifier/Transmuter)"

    ZONES ||--o{ CHARACTERS : "đang đứng tại"
    ZONES ||--o{ MONSTERS : "sinh sống tại"
    MONSTERS ||--o{ DROP_TABLES : "có bảng rơi đồ"
    ITEM_TEMPLATES ||--o{ DROP_TABLES : "có thể rơi"

    CHARACTERS ||--o{ ITEM_INSTANCES : "sở hữu trong Túi/Đang mặc"
    ACCOUNTS ||--o{ ITEM_INSTANCES : "cất trong Kho Chung"
    ITEM_TEMPLATES ||--o{ ITEM_INSTANCES : "khởi tạo từ mẫu"

    CHARACTERS ||--o{ LOOT_AUDIT_LOGS : "nhận đồ Legendary/Mythic"
    MONSTERS ||--o{ LOOT_AUDIT_LOGS : "rơi từ Boss"
    ITEM_INSTANCES ||--o| LOOT_AUDIT_LOGS : "ghi nhận kiểm toán"

    ACCOUNTS {
        uuid id PK
        string email UK
        string password_hash
        string role "PLAYER | GM | ADMIN"
        string status "ACTIVE | BANNED"
        timestamp banned_until
    }

    CLASSES {
        string code PK "FIGHTER | MAGE | KNIGHT | HEALER | ASSASSIN"
        string name
        int base_hp
        int base_mp
        jsonb mastery_stat_per_point "HP/MP/Stat cộng mỗi điểm Mastery"
    }

    CHARACTERS {
        uuid id PK
        uuid account_id FK
        string class_code FK
        string name UK
        int level "1..60"
        bigint exp
        int mastery_points "0..50"
        int unspent_attr_points
        int unspent_skill_points
        int stat_str
        int stat_int
        int stat_vit
        int stat_agi
        bigint gold
        string current_zone_id FK
        int respec_count
    }

    SKILL_DEFINITIONS {
        string id PK
        string class_code FK
        string parent_skill_id FK "NULL nếu là Active/Passive gốc"
        string node_type "ACTIVE | PASSIVE | MODIFIER | TRANSMUTER | EXCLUSIVE"
        int required_mastery "1 | 10 | 20 | 35 | 50"
        int max_rank "Soft cap, VD: 12"
        int hard_cap_bonus "VD: +6 từ trang bị"
        jsonb effect_config "Sát thương, Cooldown, Chuyển đổi nguyên tố"
    }

    CHARACTER_SKILLS {
        uuid character_id PK, FK
        string skill_id PK, FK
        int allocated_rank "Điểm người chơi đã cộng"
        boolean is_active_exclusive "Chỉ 1 Exclusive bật tại 1 thời điểm"
    }

    ZONES {
        string id PK "Z1..Z5"
        string name
        int min_level "Mốc tính Suy Yếu Vượt Cấp"
        int max_level
        int max_players_per_channel "Mặc định 25"
        string tilemap_asset_url
    }

    MONSTERS {
        string id PK
        string zone_id FK
        string name
        string tier "NORMAL | ELITE | ZONE_BOSS"
        int level
        bigint max_hp
        int attack_power
        int respawn_seconds "Boss: 1800..7200s"
        string sprite_asset_url
        jsonb behavior_config "AI, Skill Boss theo % máu"
    }

    ITEM_TEMPLATES {
        string id PK
        string name
        string slot "WEAPON | OFFHAND | ARMOR | HELM | BOOTS | ACCESSORY | CONSUMABLE | MATERIAL"
        string rarity "COMMON | UNCOMMON | RARE | EPIC | LEGENDARY | MYTHIC"
        string required_class FK "NULL nếu là tiêu hao, BẮT BUỘC nếu là trang bị"
        int required_level
        jsonb base_stats
        jsonb affix_pool "Dải chỉ số phụ & +Skill"
        jsonb unique_passive "Nội tại cho Legendary/Mythic"
    }

    DROP_TABLES {
        uuid id PK
        string monster_id FK
        string item_template_id FK
        decimal drop_rate "VD: 0.0015 = 0.15%"
        boolean boss_only_validated "Check constraint DB"
    }

    ITEM_INSTANCES {
        uuid id PK
        string item_template_id FK
        uuid owner_character_id FK "NULL nếu ở Kho Chung"
        uuid owner_account_id FK
        string location "INVENTORY | EQUIPPED | SHARED_STASH | MAILBOX"
        string equipped_slot "NULL nếu chưa mặc"
        jsonb rolled_affixes "Chỉ số thực tế đã quay ra"
        timestamp created_at
    }

    LOOT_AUDIT_LOGS {
        uuid id PK
        uuid character_id FK
        string monster_id FK
        uuid item_instance_id FK
        string rarity "LEGENDARY | MYTHIC"
        string zone_id
        timestamp dropped_at
    }

    ADMIN_AUDIT_LOGS {
        uuid id PK
        uuid admin_account_id FK
        string action "UPDATE_DROP_RATE | BAN_USER | EDIT_SKILL"
        string target_entity
        jsonb before_value
        jsonb after_value
        string reason
        timestamp created_at
    }
```

---

## 2. Ràng buộc Dữ liệu Nghiệp vụ Bắt buộc (Business Data Constraints)

Để các quy tắc nghiệp vụ không bao giờ bị phá vỡ kể cả khi có lỗi code hay Admin nhập nhầm, cần áp đặt các ràng buộc sau ngay ở tầng Cơ sở dữ liệu (PostgreSQL) & Service:

1. **Khóa Class Trang bị (`BR-ITEM-01`):**
   - Bảng `ITEM_TEMPLATES`: Nếu `slot IN ('WEAPON', 'OFFHAND', 'ARMOR', 'HELM', 'BOOTS', 'ACCESSORY')` thì `required_class IS NOT NULL`.
   - Khi cập nhật `ITEM_INSTANCES.location = 'EQUIPPED'`: Server bắt buộc xác thực `ITEM_TEMPLATES.required_class = CHARACTERS.class_code`.
2. **Độc quyền Đồ Legendary/Mythic từ Trùm Vùng (`BR-LOOT-01`):**
   - Khi thêm/sửa bản ghi vào `DROP_TABLES`: Nếu `ITEM_TEMPLATES.rarity IN ('LEGENDARY', 'MYTHIC')` thì `MONSTERS.tier` **bắt buộc phải bằng `'ZONE_BOSS'`**.
3. **Giới hạn 1 Kỹ năng Độc tôn (`BR-BUILD-03`):**
   - Trong `CHARACTER_SKILLS`: Partial Unique Index đảm bảo mỗi `character_id` chỉ có tối đa **1 dòng** có `is_active_exclusive = TRUE`.
4. **Giới hạn 5 Nhân vật / Tài khoản (`BR-CLS-01`):**
   - Kiểm tra `COUNT(*) FROM CHARACTERS WHERE account_id = ? < 5` trong cùng Transaction khi tạo nhân vật.

---

## 3. Phân tầng Lưu trữ Dữ liệu (Hot State vs. Persistent State)

Để đáp ứng mục tiêu vận hành siêu rẻ (1 VPS 2vCPU/4GB RAM cho ~200 CCU), dữ liệu được tách rõ thành 2 tầng:

| Tầng lưu trữ | Dữ liệu nắm giữ | Tần suất ghi | Mục đích |
| :--- | :--- | :--- | :--- |
| **RAM Game Server / Redis** *(Hot Data)* | Tọa độ `(x, y)` nhân vật, HP/MP hiện tại, Cooldown kỹ năng, Buff/Debuff *Áp Lực Vùng Đất*, Trạng thái sống/chết của Quái & Boss, Bảng đóng góp đánh Boss, Danh sách Khu (Channel). | Liên tục (20 ticks/giây) | Đảm bảo độ trễ WebSocket < 100ms, không gây quá tải ổ cứng Database. |
| **PostgreSQL** *(Cold / ACID Data)* | Tài khoản, Nhân vật (Level, EXP, Vàng, Điểm kỹ năng), Túi đồ & Trang bị (`ITEM_INSTANCES`), Cấu hình Game (Zones, Monsters, Items, Drop Tables), Audit Logs. | - Auto-save mỗi **30 giây** cho EXP/Vàng.<br>- **Ghi ngay lập tức (ACID)** khi: Lên cấp, Cộng/Tẩy điểm, Nhặt đồ Epic/Legendary/Mythic, Mặc/Tháo đồ, Đăng xuất. | Chống mất đồ, chống nhân bản vật phẩm (Dupe), dễ dàng kiểm toán (Audit). |
