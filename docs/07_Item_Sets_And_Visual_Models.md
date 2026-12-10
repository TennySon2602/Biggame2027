# 07. THIẾT KẾ BỘ TRANG BỊ (ITEM SETS) & ĐẶC TẢ MODEL 2D (ASSET SPECS)
**Dự án:** Chronos Realm 2D (Web MMORPG 2D)  
**Phiên bản:** 1.0 | **Ngày lập:** 2026-12-09  
**Phạm vi:** 5 Bộ Trang bị theo Vùng + 5 Bộ Endgame Tối thượng theo Class (6 món/bộ) + Quy chuẩn Model 2D (Paper-doll & Icon Sheet) + Data Model JSON/SQL

---

## 1. Cơ chế Bộ Trang bị (Equipment Set Bonus System)

Để khuyến khích người chơi săn đủ bộ trang bị đúng Class thay vì mặc chắp vá, hệ thống áp dụng cơ chế **Kích hoạt Bộ (Set Bonus)** tại 3 mốc **2 món / 4 món / 6 món** (`BR-SET-01`):

- **Quy tắc cộng dồn:** Khi nhân vật mặc từ `2`, `4` hoặc đủ `6` trang bị thuộc cùng một `set_id`, các chỉ số thưởng tương ứng được tự động kích hoạt và cộng dồn.
- **Ràng buộc Khóa Class:** Mọi Bộ Trang bị đều gắn chặt `required_class` tương ứng (không thể dùng đồ Class khác để kích hoạt bộ).
- **Linh hoạt Build (kiểu *Grim Dawn*):** Người chơi có thể chọn mặc **6 món cùng 1 Bộ** để lấy hiệu ứng tối thượng, HOẶC mặc kết hợp **4 món Bộ Endgame + 2 món Legendary/Mythic lẻ** từ các Trùm Vùng khác để tối ưu hướng build sáng tạo.

---

## 2. Thiết kế 5 Bộ Trang Bị Tối Thượng (Class Endgame Sets — 6 Món/Bộ)

Mỗi Class sở hữu một **Bộ Trang Bị Biểu Tượng (Signature 6-Piece Set)** rơi từ vùng `Z4–Z5` và Trùm Cuối `Z5`:

### 2.1. Đấu Sĩ (`FIGHTER`) — Bộ **Huyết Chiến Liệt Hỏa (Crimson Warlord Set)**
- **Danh sách 6 món (`set_id: SET_FGT_WARLORD`):**
  1. `WEAPON`: Đại Đao Liệt Hỏa / Cự Thủ Phá Diệt
  2. `OFFHAND`: Hộ Uyển Dung Nham
  3. `ARMOR`: Chiến Giáp Liệt Hỏa
  4. `HELM`: Băng Đô Huyết Chiến
  5. `BOOTS`: Ủng Chấn Địa
  6. `ACCESSORY`: Hộ Phù Cuồng Nộ
- **Hiệu ứng Bộ (Set Bonuses):**
  - **(2 món):** `+15% Sát thương Vật lý`, `+350 Máu tối đa (HP)`.
  - **(4 món):** `+12% Tốc độ Đánh`, `+5% Hút máu theo sát thương`, **`+1 Toàn bộ kỹ năng nhánh Huyết Chiến`**.
  - **(6 món):** *Huyết Nộ Bất Diệt* — Khi HP dưới 60%, nhận thêm `+25% Sát thương Bạo kích` và kỹ năng *Trọng Quyền / Liên Hoàn Quyền* giảm 30% thời gian hồi chiêu.

### 2.2. Pháp Sư (`MAGE`) — Bộ **Tinh Tú Nguyên Tố (Astral Arcanist Set)**
- **Danh sách 6 món (`set_id: SET_MGE_ASTRAL`):**
  1. `WEAPON`: Quyền Trượng Hư Vô / Trượng Viêm Long
  2. `OFFHAND`: Cầu Pha Lê Tinh Tú
  3. `ARMOR`: Áo Choàng Tinh Tú
  4. `HELM`: Mũ Chóp Pháp Sư Cổ Đại
  5. `BOOTS`: Giày Bước Chân Không Gian
  6. `ACCESSORY`: Nhẫn Cộng Hưởng Nguyên Tố
- **Hiệu ứng Bộ (Set Bonuses):**
  - **(2 món):** `+15% Sát thương Phép`, `+250 Năng lượng tối đa (MP)`.
  - **(4 món):** `-12% Thời gian Hồi chiêu (CDR)`, `+10% Xuyên Kháng Phép`, **`+1 Toàn bộ kỹ năng Nguyên Tố`**.
  - **(6 món):** *Bùng Nổ Ma Lực* — Mỗi khi tung 3 kỹ năng khác nhau trong vòng 8 giây, kỹ năng thứ 4 chắc chắn Bạo kích và không tiêu hao MP.

### 2.3. Hiệp Sĩ (`KNIGHT`) — Bộ **Pháo Đài Thánh Kỵ (Aegis Sentinel Set)**
- **Danh sách 6 món (`set_id: SET_KNT_AEGIS`):**
  1. `WEAPON`: Thánh Kiếm Phán Quyết
  2. `OFFHAND`: Khiên Thành Lũy Bất Diệt
  3. `ARMOR`: Giáp Tấm Thánh Kỵ
  4. `HELM`: Mũ Sắt Khải Hoàn
  5. `BOOTS`: Ủng Thép Bất Động
  6. `ACCESSORY`: Huy Hiệu Hộ Vệ
- **Hiệu ứng Bộ (Set Bonuses):**
  - **(2 món):** `+20% Giáp`, `+600 Máu tối đa (HP)`.
  - **(4 món):** `+10% Tỷ lệ Chặn đòn`, `+25% Sát thương Phản đòn`, **`+1 Toàn bộ kỹ năng Phòng Ngự`**.
  - **(6 món):** *Hào Quang Hộ Mệnh* — Khi kích hoạt *Hét Khiêu Khích (Taunt)*, toàn bộ đồng đội trong Party nhận ngay lớp Khiên hấp thụ sát thương bằng `15% HP tối đa của Hiệp Sĩ` trong 6 giây.

### 2.4. Healer (`HEALER`) — Bộ **Thánh Quang Cứu Rỗi (Seraphic Grace Set)**
- **Danh sách 6 món (`set_id: SET_HLR_SERAPH`):**
  1. `WEAPON`: Quyền Trượng Thánh Quang
  2. `OFFHAND`: Thánh Thư Tái Sinh / Lư Hương Thánh
  3. `ARMOR`: Lễ Phục Thiên Sứ
  4. `HELM`: Vương Miện Hào Quang
  5. `BOOTS`: Giày Thánh Bước
  6. `ACCESSORY`: Dây Chuyền Ban Phước
- **Hiệu ứng Bộ (Set Bonuses):**
  - **(2 món):** `+18% Hiệu quả Hồi máu`, `+20% Tốc độ Hồi MP`.
  - **(4 món):** `-12% Thời gian Hồi chiêu (CDR)`, kỹ năng giải hiệu ứng (Cleanse) xóa tối đa 2 debuff cùng lúc, **`+1 Toàn bộ kỹ năng Trị Liệu`**.
  - **(6 món):** *Ân Điển Thần Thánh* — Lượng hồi máu dư thừa (Overheal) tự động chuyển hóa thành **Khiên Ánh Sáng** (tối đa 25% HP mục tiêu); nếu kích hoạt Transmuter *Vòng Tròn Trừng Phạt*, tăng thêm `+35% Sát thương Ánh Sáng`.

### 2.5. Sát Thủ (`ASSASSIN`) — Bộ **Vô Ảnh Dạ Sát (Phantom Nightblade Set)**
- **Danh sách 6 món (`set_id: SET_ASN_PHANTOM`):**
  1. `WEAPON`: Song Đao Vô Ảnh / Chủy Thủ Chính
  2. `OFFHAND`: Chủy Thủ Phụ / Túi Phi Tiêu Hư Không
  3. `ARMOR`: Dạ Hành Y Vô Ảnh
  4. `HELM`: Mặt Nạ Ám Ảnh
  5. `BOOTS`: Giày Vải Tabi Bóng Đêm
  6. `ACCESSORY`: Ấn Ký Dạ Sát
- **Hiệu ứng Bộ (Set Bonuses):**
  - **(2 món):** `+10% Tỷ lệ Bạo kích`, `+12% Tốc độ Di chuyển & Né tránh`.
  - **(4 món):** `+25% Sát thương Bạo kích`, `+20% Sát thương Độc & Chảy Máu`, **`+1 Toàn bộ kỹ năng Ám Sát`**.
  - **(6 món):** *Ảnh Bộ Tuyệt Mệnh* — Sau khi dùng kỹ năng Lướt (Dash) hoặc thoát Tàng Hình, 2 đòn đánh kế tiếp tạo thêm **1 Phân thân bóng đêm** chém phụ gây 45% sát thương gốc và áp dụng toàn bộ hiệu ứng Độc/Chảy máu.

---

## 3. Bộ Trang Bị Chuyển Tiếp theo Vùng (`Z1` → `Z4` — Bậc `Rare / Epic`)

Để người chơi có cảm giác tiến bộ rõ rệt qua từng bản đồ trước khi chạm tới Endgame `Z5`, mỗi vùng từ `Z1` đến `Z4` có bộ **4 món** *(Armor, Helm, Boots, Weapon)* dùng chung cấu trúc thưởng theo vùng:

| Vùng | Tên Bộ Vùng | Mốc (2 món) | Mốc (4 món) |
| :--- | :--- | :--- | :--- |
| `Z1` (Lv.10) | **Bộ Tân Thủ Rừng Xanh** | `+8% Công VL/Phép`, `+80 HP` | `+10% EXP nhận được khi đánh quái` *(Giúp cày cấp nhanh)* |
| `Z2` (Lv.22) | **Bộ Thợ Săn Đầm Lầy** | `+20% Kháng Độc`, `+150 HP` | Đòn đánh có 15% tỷ lệ gây hiệu ứng *Nhiễm Độc* rút máu 3 giây |
| `Z3` (Lv.35) | **Bộ Chiến Binh Dung Nham** | `+12% Xuyên Giáp/Kháng`, `+250 HP` | Nhận sát thương tạo lá chắn Lửa thiêu đốt quái xung quanh |
| `Z4` (Lv.48) | **Bộ Vệ Binh Băng Giá** | `+20% Kháng Đóng Băng/Choáng`, `-8% CDR` | Tăng `+15% Sát thương` lên các mục tiêu đang bị Làm Chậm / Khống chế |

---

## 4. Đặc tả Kỹ thuật Model & Sprite 2D (Visual Model Sheet Spec)

Để chạy mượt ở **60 FPS trên Web (Nuxt.js + Phaser.js / PixiJS)** và dung lượng nhẹ dưới 30MB trên **Cloudflare R2**, toàn bộ hình ảnh vật phẩm được chia thành 2 định dạng chuẩn:

### 4.1. Quy chuẩn Icon Túi Đồ (Inventory Icons)
- **Kích thước chuẩn:** `64 × 64 px` (xuất thành Texture Atlas `.webp` + file tọa độ `.json` để trình duyệt chỉ tải 1 ảnh thay vì hàng trăm request rời rạc).
- **Khung viền 6 Bậc Hiếm (Overlay tách rời để tái sử dụng):**
  - `COMMON`: Viền `#FFFFFF` tĩnh (1px).
  - `UNCOMMON`: Viền `#22C55E` tĩnh (1.5px).
  - `RARE`: Viền `#3B82F6` kèm ánh sáng nhẹ góc.
  - `EPIC`: Viền `#A855F7` phát sáng nhẹ.
  - `LEGENDARY`: Viền `#F59E0B` hoa văn kim loại vàng + hiệu ứng lấp lánh 4 frames.
  - `MYTHIC`: Viền `#EF4444` nạm ngọc 4 góc + hiệu ứng hào quang lửa/năng lượng chạy quanh viền (8 frames animation).

### 4.2. Quy chuẩn Model Hiển thị Nhân vật 2D (Layered Paper-Doll System)
Thay vì vẽ riêng từng bộ ảnh cho hàng nghìn tổ hợp trang bị (rất nặng dung lượng), nhân vật 2D trong game sử dụng kỹ thuật **Xếp lớp (Paper-Doll Layering)** giống *Ninja School Online* & *MapleStory*:

```mermaid
flowchart LR
    L1["Layer 1: Back Aura<br>(Hào quang Mythic / Choàng)"] --> L2["Layer 2: Base Body<br>(Thân & Mặt nhân vật)"]
    L2 --> L3["Layer 3: Boots & Armor<br>(Giày & Áo giáp Class)"]
    L3 --> L4["Layer 4: Helm / Mask<br>(Mũ / Mặt nạ / Vương miện)"]
    L4 --> L5["Layer 5: Offhand<br>(Khiên / Cầu / Dao phụ)"]
    L5 --> L6["Layer 6: Main Weapon<br>(Vũ khí chính + VFX Trail)"]
```

- **Kích thước khung hình mỗi Frame (Sprite Cell):** `128 × 128 px` (tâm chân nhân vật căn cố định tại tọa độ `(64, 112)` để mọi lớp giáp/vũ khí khớp khít 100%).
- **Bộ Animation tối thiểu cần có cho mỗi lớp trang bị:**
  - `idle` (4 frames), `run` (6 frames), `jump/fall` (2 frames), `attack_melee / cast` (4–6 frames), `hurt` (2 frames).

---

## 5. Mô hình Dữ liệu cho Bộ Trang Bị (Set Bonus Data Model)

Bổ sung 2 bảng vào PostgreSQL (liên kết trực tiếp với bảng `ITEM_TEMPLATES` trong [05_Data_Model_ERD.md](file:///C:/Users/ASUS/.gemini/antigravity/scratch/web-mmorpg-2d/docs/05_Data_Model_ERD.md)):

```sql
CREATE TABLE item_sets (
    id              VARCHAR(64) PRIMARY KEY,       -- VD: 'SET_ASN_PHANTOM'
    name            VARCHAR(120) NOT NULL,         -- VD: 'Vô Ảnh Dạ Sát'
    required_class  VARCHAR(20) NOT NULL REFERENCES classes(code),
    min_level       INT NOT NULL,
    total_pieces    INT NOT NULL DEFAULT 6         -- 4 cho bộ vùng, 6 cho bộ Endgame
);

CREATE TABLE item_set_bonuses (
    id              UUID PRIMARY KEY,
    set_id          VARCHAR(64) NOT NULL REFERENCES item_sets(id),
    required_pieces INT NOT NULL,                  -- 2, 4, hoặc 6
    bonus_stats     JSONB NOT NULL,                -- VD: {"crit_rate": 0.10, "evasion": 0.12}
    special_passive JSONB                          -- Hiệu ứng đặc biệt mốc 6 món (nếu có)
);

-- Bổ sung khóa ngoại vào bảng item_templates:
-- ALTER TABLE item_templates ADD COLUMN set_id VARCHAR(64) REFERENCES item_sets(id);
```

### Mẫu JSON Cấu hình Bộ Trang bị (`SET_ASN_PHANTOM`)
```json
{
  "id": "SET_ASN_PHANTOM",
  "name": "Vô Ảnh Dạ Sát",
  "required_class": "ASSASSIN",
  "min_level": 60,
  "total_pieces": 6,
  "pieces": [
    "ITM-MYT-Z5-ASN",
    "ITM-SET-Z5-ASN-OFFHAND",
    "ITM-SET-Z5-ASN-ARMOR",
    "ITM-SET-Z5-ASN-HELM",
    "ITM-SET-Z5-ASN-BOOTS",
    "ITM-LEG-Z5-ASN-RING"
  ],
  "bonuses": [
    { "required_pieces": 2, "stats": { "crit_rate_pct": 10, "move_speed_pct": 12, "evasion_pct": 12 } },
    { "required_pieces": 4, "stats": { "crit_dmg_pct": 25, "dot_dmg_pct": 20, "skill_tree_bonus": 1 } },
    {
      "required_pieces": 6,
      "passive": {
        "id": "PASSIVE_SHADOW_CLONE_STRIKE",
        "name": "Ảnh Bộ Tuyệt Mệnh",
        "trigger": "POST_DASH_OR_STEALTH",
        "clone_hits": 2,
        "clone_dmg_ratio": 0.45
      }
    }
  ]
}
```
