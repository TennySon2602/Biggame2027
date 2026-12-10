# 06. TÀI LIỆU THIẾT KẾ HỆ THỐNG VẬT PHẨM (ITEM SYSTEM & CATALOG DESIGN)
**Dự án:** Chronos Realm 2D (Web MMORPG 2D)  
**Phiên bản:** 1.0 | **Ngày lập:** 2026-12-09  
**Phạm vi:** 5 Class (*Đấu Sĩ, Pháp Sư, Hiệp Sĩ, Healer, Sát Thủ*) × 6 Bậc Hiếm (*Common → Mythic*) × 5 Vùng Đất (*Lv.1 – Lv.60*)

---

## 1. Cấu trúc Ô Trang bị & Quy tắc Khóa Class (6 Equipment Slots)

Mỗi nhân vật có **6 ô trang bị chiến đấu**. Toàn bộ 6 ô này đều **bắt buộc khóa theo Class (`required_class`)** — đồ của Class nào chỉ Class đó được mặc (`BR-ITEM-01`).

| Ô Trang bị (`slot`) | Đấu Sĩ (`FIGHTER`) | Pháp Sư (`MAGE`) | Hiệp Sĩ (`KNIGHT`) | Healer (`HEALER`) | Sát Thủ (`ASSASSIN`) | Chỉ số gốc cố định (`base_stats`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **`WEAPON`** *(Vũ khí chính)* | Găng Tay Chiến / Đại Đao | Trượng Phép | Trường Kiếm / Thương | Quyền Trượng Thánh | Chủy Thủ Chính / Kiếm Ngắn | Công Vật Lý hoặc Công Phép (+ Tốc độ đánh) |
| **`OFFHAND`** *(Tay phụ)* | Hộ Uyển Sắt *(Bracer)* | Cầu Pha Lê / Sách Cổ | **Khiên Nặng** *(Shield)* | Lư Hương / Kinh Thư | Chủy Thủ Phụ / Túi Phi Tiêu | Đấu sĩ/Sát thủ: Công & Crit; Hiệp sĩ: Giáp & Tỷ lệ Chặn; Pháp sư/Healer: Công Phép & MP |
| **`ARMOR`** *(Áo giáp)* | Giáp Da Chiến | Áo Choàng Nguyên Tố | Giáp Tấm Nặng | Lễ Phục Thánh | Dạ Hành Y | HP tối đa + Phòng thủ Vật Lý / Phép |
| **`HELM`** *(Mũ / Trán)* | Băng Đô Chiến | Mũ Chóp Pháp Sư | Mũ Sắt Kỵ Sĩ | Vương Miện Thánh | Mặt Nạ / Khăn Che Mặt | HP tối đa + Kháng hiệu ứng / MP |
| **`BOOTS`** *(Giày)* | Ủng Chiến Đấu | Giày Vải Ma Thuật | Ủng Sắt Nặng | Giày Thánh Lễ | Giày Vải Đen *(Tabi)* | Tốc độ di chuyển + Phòng thủ / Né tránh |
| **`ACCESSORY`** *(Phụ kiện Class)* | Hộ Phù Cuồng Nộ | Nhẫn Nguyên Tố | Huy Hiệu Thánh Kỵ | Dây Chuyền Ban Phước | Ấn Ký Bóng Đêm | Chỉ số đặc thù Class + Dòng `+Skill` |

---

## 2. Công thức Chỉ số theo Cấp độ & 6 Bậc Hiếm (`Common → Mythic`)

### 2.1. Bảng Hệ số Độ hiếm & Ngân sách Dòng Phụ (Rarity Scaling)

Để tránh lạm phát chỉ số (Power Creep) nhưng vẫn tạo cảm giác "đổi đời" khi nhặt được đồ *Legendary / Mythic*, mọi trang bị đều tuân theo công thức chuẩn:

$$\text{BaseStat}(\text{ilvl}, \text{rarity}) = \left(\text{SlotBase} + \text{ilvl} \times \text{GrowthRate}\right) \times \text{RarityMultiplier}$$

| Bậc | Độ hiếm (`rarity`) | Màu UI | Hệ số chỉ số (`RarityMultiplier`) | Số Prefix | Số Suffix | Khả năng có `+Skill` | Nội tại đặc biệt (`unique_passive`) | Nguồn rơi cho phép |
| :---: | :--- | :--- | :---: | :---: | :---: | :---: | :---: | :--- |
| 1 | **Common** | Trắng `#FFFFFF` | `1.00x` | 0 | 0 | Không | Không | Quái thường, Shop NPC |
| 2 | **Uncommon** | Xanh lá `#22C55E` | `1.18x` | 1 | 0–1 | Không | Không | Quái thường, Tinh Anh, Boss |
| 3 | **Rare** | Xanh dương `#3B82F6` | `1.40x` | 1–2 | 1–2 *(Tổng 3)* | Không | Không | Quái thường (thấp), Tinh Anh, Boss |
| 4 | **Epic** | Tím `#A855F7` | `1.68x` | 2 | 2 *(Tổng 4)* | Có (`+1` 1 kỹ năng) | Không | Quái Tinh Anh (4%), Trùm Vùng |
| 5 | **Legendary** | Vàng cam `#F59E0B` | `2.05x` | 2 | 2 *(Cố định/Roll cao)* | **Chắc chắn** (`+2` 1 kỹ năng) | **1 Nội tại Huyền Thoại** | **DUY NHẤT Trùm Vùng (~1.0%)** |
| 6 | **Mythic** | Đỏ thẫm `#EF4444` | `2.50x` | 3 | 2 *(Tổng 5, Roll đỉnh)* | **Chắc chắn** (`+2~3` Kỹ năng hoặc `+1 Toàn bộ Class`) | **1 Nội tại Thần Thoại** *(Biến đổi lối build)* | **DUY NHẤT Trùm Vùng (~0.15%)** |

### 2.2. Dải Cấp độ Trang bị (Item Level) theo 5 Vùng Đất

| Vùng đất | Cấp đề xuất | Cấp yêu cầu mặc (`required_level`) | Bậc trang bị rơi từ Quái/Tinh Anh | Bậc đồ đặc biệt từ Trùm Vùng |
| :--- | :---: | :---: | :--- | :--- |
| `Z1` — Rừng Nguyên Sinh | Lv. 1 – 12 | Lv. 1 / 5 / 10 | Common → Rare (Tinh Anh: Epic Lv.10) | **Legendary / Mythic Lv.12** |
| `Z2` — Đầm Lầy Độc Tố | Lv. 13 – 25 | Lv. 15 / 20 / 25 | Common → Rare (Tinh Anh: Epic Lv.22) | **Legendary / Mythic Lv.25** |
| `Z3` — Hẻm Núi Dung Nham | Lv. 26 – 38 | Lv. 28 / 33 / 38 | Uncommon → Epic | **Legendary / Mythic Lv.38** |
| `Z4` — Phế Tích Băng Giá | Lv. 39 – 50 | Lv. 40 / 45 / 50 | Uncommon → Epic | **Legendary / Mythic Lv.50** |
| `Z5` — Vực Thẳm Hắc Ám | Lv. 51 – 60 | Lv. 52 / 56 / 60 | Rare → Epic | **Legendary / Mythic Lv.60** *(Endgame)* |

---

## 3. Kho Dòng Chỉ Số Phụ (Affix Pool — Phong cách Grim Dawn)

Mỗi món đồ từ *Uncommon* trở lên khi rơi sẽ được Server quay ngẫu nhiên các dòng **Prefix** (Tiền tố) và **Suffix** (Hậu tố).  
**Quy tắc quay dòng (`BR-AFFIX-01`):**
- Không bao giờ quay ra 2 dòng cùng nhóm chỉ số trên cùng 1 món đồ.
- Áp dụng **Smart Weighting (70%)**: Ưu tiên cao các dòng hữu ích cho Class ghi trên món đồ (ví dụ: đồ `MAGE` không bao giờ roll ra `+Sát thương Vật lý`, đồ `FIGHTER` không roll ra `+Hiệu quả Hồi máu`).

### 3.1. Nhóm Prefix (Thiên về Tấn công & Chỉ số nền)

| Mã Affix | Tên hiển thị | Class ưu tiên | Dải giá trị tham chiếu (Lv.10 → Lv.60) |
| :--- | :--- | :--- | :--- |
| `PFX_PHYS_DMG` | `+X% Sát thương Vật lý` | Đấu Sĩ, Sát Thủ, Hiệp Sĩ | `+6%` → `+32%` |
| `PFX_MAGIC_DMG` | `+X% Sát thương Phép` | Pháp Sư, Healer (Battle) | `+6%` → `+32%` |
| `PFX_HEAL_PWR` | `+X% Hiệu quả Hồi máu` | Healer | `+8%` → `+35%` |
| `PFX_DOT_DMG` | `+X% Sát thương Độc / Chảy Máu` | Sát Thủ, Đấu Sĩ | `+8%` → `+38%` |
| `PFX_RETALIATION` | `+X Sát thương Phản đòn` | Hiệp Sĩ (Build Phản đòn) | `+15` → `+240` |
| `PFX_FLAT_HP` | `+X Máu tối đa (HP)` | Mọi Class (ưu tiên Hiệp Sĩ, Đấu Sĩ) | `+50` → `+950` |
| `PFX_FLAT_MP` | `+X Năng lượng tối đa (MP)` | Pháp Sư, Healer | `+30` → `+450` |
| `PFX_ARMOR_PEN` | `+X% Xuyên Giáp / Xuyên Kháng` | Sát Thủ, Đấu Sĩ, Pháp Sư | `+4%` → `+20%` |

### 3.2. Nhóm Suffix (Thiên về Chiến thuật, Sinh tồn & Cộng cấp Kỹ năng)

| Mã Affix | Tên hiển thị | Class ưu tiên | Dải giá trị tham chiếu (Lv.10 → Lv.60) |
| :--- | :--- | :--- | :--- |
| `SFX_CRIT_RATE` | `+X% Tỷ lệ Bạo kích` | Sát Thủ, Đấu Sĩ, Pháp Sư | `+2%` → `+14%` |
| `SFX_CRIT_DMG` | `+X% Sát thương Bạo kích` | Sát Thủ, Đấu Sĩ, Pháp Sư | `+8%` → `+45%` |
| `SFX_ATK_SPD` | `+X% Tốc độ Đánh / Thi triển` | Mọi Class | `+4%` → `+20%` |
| `SFX_CDR` | `-X% Thời gian Hồi chiêu (CDR)` | Pháp Sư, Healer, Hiệp Sĩ | `-3%` → `-15%` |
| `SFX_LIFESTEAL` | `+X% Hút máu theo sát thương` | Đấu Sĩ, Sát Thủ | `+1.5%` → `+8%` |
| `SFX_BLOCK_CHANCE` | `+X% Tỷ lệ Chặn đòn` | Hiệp Sĩ (`OFFHAND` Khiên) | `+4%` → `+18%` |
| `SFX_EVASION` | `+X% Tỷ lệ Né tránh` | Sát Thủ, Đấu Sĩ | `+3%` → `+16%` |
| `SFX_RES_CC` | `+X% Kháng Choáng / Đóng băng / Độc` | Hiệp Sĩ, Healer, Mọi Class | `+5%` → `+25%` |
| `SFX_SKILL_BONUS` | **`+1~3 Cấp kỹ năng [Tên Skill]`** *(Chỉ từ Epic+)* | Khớp đúng Class của món đồ | Epic: `+1`, Leg: `+2`, Mythic: `+2~3` |

---

## 4. Chủ đề Tạo hình Trang bị Chuẩn (`Common → Epic`) theo 5 Vùng Đất

Để họa sĩ 2D (Pixel Art / Vector) và Developer dễ đồng bộ kho tài nguyên, mỗi vùng đất có một **bộ chủ đề trang bị đặc trưng** cho cả 5 Class:

| Vùng đất | Chủ đề bộ trang bị (`Common → Epic`) | Tạo hình 2D & Bảng màu |
| :--- | :--- | :--- |
| `Z1` — Rừng Nguyên Sinh | **Bộ Mộc Thạch / Tân Thủ** *(Gỗ cổ, Da sói, Đồng thô)* | Nâu gỗ, xanh lá rêu, xám đá |
| `Z2` — Đầm Lầy Độc Tố | **Bộ Độc Nha / Bùn Lầy** *(Vảy rắn, Xương ếch, Vải nhuộm lục)* | Xanh độc neon, tím sẫm, đen bùn |
| `Z3` — Hẻm Núi Dung Nham | **Bộ Dung Nham / Hắc Thiết** *(Sắt nung đỏ, Đá bazan, Hỏa tinh)* | Đen than, đường vân nứt phát sáng cam đỏ |
| `Z4` — Phế Tích Băng Giá | **Bộ Băng Tinh / Tuyết Ngân** *(Pha lê băng, Lông thú trắng, Bạc)* | Xanh băng trong suốt, trắng tuyết, ánh bạc |
| `Z5` — Vực Thẳm Hắc Ám | **Bộ Hư Không / Ám Ảnh** *(Hắc diện thạch, Lõi năng lượng tím)* | Đen tuyền, viền phát sáng tím/đỏ thẫm |

---

## 5. Danh mục Đồ `Legendary` & `Mythic` Độc quyền Trùm Vùng (Boss Loot Catalog)

> **Quy tắc bất biến (`BR-LOOT-01`):** Mọi vật phẩm dưới đây **CHỈ rơi từ Trùm Vùng tương ứng** với tỷ lệ cực thấp (`Legendary`: ~1.0%, `Mythic`: ~0.15%). Mỗi món đều có **Nội tại định hình lối build** kiểu *Grim Dawn* để người chơi săn tìm lâu dài.

### 5.1. Trùm Vùng `Z1` — Mộc Tinh Cổ Thụ (Lv.12)
*(Đồ khởi đầu siêu hiếm giúp người chơi "bay" qua giai đoạn đầu game và trải nghiệm sớm sức mạnh của Build)*

| Mã & Bậc | Tên Vật Phẩm | Ô & Class khóa | Tạo hình 2D | Chỉ số & `+Skill` nổi bật | **Nội tại Độc quyền (Unique Passive)** |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `ITM-LEG-Z1-FGT` *(Legendary)* | **Nắm Đấm Cổ Thụ** | `WEAPON` • **Đấu Sĩ** | Găng tay bằng rễ cây cổ bọc ngọc xanh | Công VL cao, +STR, +Hút máu, **`+2 Liên Hoàn Quyền`** | *Sức Sống Rừng Già:* Mỗi đòn đánh thứ 4 hồi lại 4% Máu tối đa. |
| `ITM-LEG-Z1-HLR` *(Legendary)* | **Trượng Nụ Hoa Sinh Mệnh** | `WEAPON` • **Healer** | Quyền trượng gỗ có nụ hoa phát sáng lục | Công Phép, +Hồi máu, -CDR, **`+2 Vòng Tròn Trị Liệu`** | *Phước Lành Mộc Tinh:* Kỹ năng hồi máu đồng thời xóa 1 hiệu ứng Độc/Chảy máu. |
| `ITM-MYT-Z1-KNT` *(Mythic)* | **Tâm Mộc Bất Diệt** | `OFFHAND` (Khiên) • **Hiệp Sĩ** | Khiên gỗ hóa thạch to bản, lõi phát sáng xanh rực | Giáp cực cao, +VIT, +Phản đòn, +Tỷ lệ Chặn, **`+2 Khiên Chắn`**, **`+1 Toàn bộ kỹ năng Hiệp Sĩ`** | **Bám Rễ Bất Khuất:** Khi chặn đòn thành công, triệu hồi rễ cây trói quái 1.5s và phản 120% sát thương theo chỉ số Giáp (CD 6s). |

### 5.2. Trùm Vùng `Z2` — Xà Vương Đầm Lầy (Lv.25)

| Mã & Bậc | Tên Vật Phẩm | Ô & Class khóa | Tạo hình 2D | Chỉ số & `+Skill` nổi bật | **Nội tại Độc quyền (Unique Passive)** |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `ITM-LEG-Z2-ASN` *(Legendary)* | **Nanh Xà Vương** | `WEAPON` • **Sát Thủ** | Chủy thủ cong màu tím nhỏ giọt độc xanh | Công VL, +AGI, +Sát thương Độc, **`+2 Đoạt Mệnh Đâm`** | *Nọc Độc Ăn Mòn:* Đòn đánh bạo kích làm nổ toàn bộ tầng Độc còn lại gây 130% sát thương tức thì. |
| `ITM-LEG-Z2-MGE` *(Legendary)* | **Cầu Độc Huyền Ảo** | `OFFHAND` • **Pháp Sư** | Quả cầu pha lê chứa sương độc tím xoáy | Công Phép, +INT, +Xuyên Kháng, **`+2 Cầu Lửa`** | *Biến Dị Đầm Lầy:* Chuyển 50% sát thương nguyên tố thành sát thương Độc xuyên giáp. |
| `ITM-MYT-Z2-ASN` *(Mythic)* | **Dạ Hành Y Da Xà Vương** | `ARMOR` • **Sát Thủ** | Áo sát thủ vảy rắn tím ánh lục, khăn choàng sương mù | HP, Né tránh cực cao, +AGI, +Crit DMG, **`+3 Bước Chân Bóng Đêm`**, **`+1 Toàn bộ kỹ năng Sát Thủ`** | **Lột Xác Ảnh Độc:** Khi dùng kỹ năng Tàng Hình hoặc Né tránh thành công, để lại 1 phân thân độc phát nổ gây sát thương Độc diện rộng (CD 8s). |

### 5.3. Trùm Vùng `Z3` — Hỏa Long Thiết Giáp (Lv.38)

| Mã & Bậc | Tên Vật Phẩm | Ô & Class khóa | Tạo hình 2D | Chỉ số & `+Skill` nổi bật | **Nội tại Độc quyền (Unique Passive)** |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `ITM-LEG-Z3-MGE` *(Legendary)* | **Trượng Viêm Long** | `WEAPON` • **Pháp Sư** | Trượng sắt đen đầu rồng ngậm ngọc lửa cháy | Công Phép cao, +INT, +Crit Rate, **`+2 Bão Lửa`** | *Hơi Thở Rồng:* Kỹ năng hệ Hỏa để lại vũng dung nham đốt cháy mặt sàn trong 4 giây. |
| `ITM-LEG-Z3-KNT` *(Legendary)* | **Chiến Giáp Vảy Rồng Thép** | `ARMOR` • **Hiệp Sĩ** | Giáp tấm đen đỏ có gai lửa ở vai | HP cực lớn, Giáp cao, +Phản đòn, **`+2 Hét Khiêu Khích`** | *Lò Luyện Kim:* Khi bị đánh, tích cộng dồn *Nhiệt Giáp* (tối đa 10 tầng, mỗi tầng +3% Giáp và +15% Sát thương Phản đòn). |
| `ITM-MYT-Z3-FGT` *(Mythic)* | **Đại Đao Liệt Hỏa Long** | `WEAPON` • **Đấu Sĩ** | Đại đao to bản bằng thép nung đỏ rực, viền lửa bay | Công VL đỉnh cao, +STR, +Crit DMG, +Xuyên Giáp, **`+3 Trọng Quyền`**, **`+1 Toàn bộ kỹ năng Đấu Sĩ`** | **Bùng Nổ Huyết Chiến:** Dưới 50% HP, tăng +35% Tốc độ đánh và mỗi đòn đánh phát ra sóng dung nham chém xuyên qua quái phía trước. |

### 5.4. Trùm Vùng `Z4` — Nữ Hoàng Băng Giá (Lv.50)

| Mã & Bậc | Tên Vật Phẩm | Ô & Class khóa | Tạo hình 2D | Chỉ số & `+Skill` nổi bật | **Nội tại Độc quyền (Unique Passive)** |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `ITM-LEG-Z4-HLR` *(Legendary)* | **Vương Miện Pha Lê Tuyết** | `HELM` • **Healer** | Vương miện băng phát hào quang xanh trắng | +INT, +MP, -CDR, +Hồi máu, **`+2 Khiên Ánh Sáng`** | *Hàn Băng Bảo Hộ:* Khiên ảo cấp cho đồng đội khi bị vỡ sẽ đóng băng quái xung quanh trong 2 giây. |
| `ITM-LEG-Z4-FGT` *(Legendary)* | **Hộ Phù Băng Huyết** | `ACCESSORY` • **Đấu Sĩ** | Bùa đeo ngực hình tim băng xanh | +STR, +VIT, +Hút máu, **`+2 Cuồng Nộ`** | *Máu Lạnh:* Miễn nhiễm Làm Chậm và chuyển 30% sát thương Chảy Máu thành Sát thương Băng. |
| `ITM-MYT-Z4-MGE` *(Mythic)* | **Áo Choàng Nữ Hoàng Băng** | `ARMOR` • **Pháp Sư** | Áo choàng dài trắng xanh có hoa tuyết lơ lửng | HP, MP cực cao, +INT, -CDR, +Xuyên Kháng, **`+3 Bão Tuyết`**, **`+1 Toàn bộ kỹ năng Pháp Sư`** | **Kỷ Băng Hà Tuyệt Đối:** Mọi kẻ địch bị Đóng Băng nhận thêm +40% sát thương từ tất cả đòn đánh; khi mục tiêu đóng băng bị hạ gục sẽ phát nổ lan sang xung quanh. |

### 5.5. Trùm Vùng `Z5` — Chúa Tể Hư Không (Lv.60 — Endgame)
*(Trùm cuối Endgame có thể rơi bộ vũ khí/phụ kiện đỉnh cao nhất cho **cả 5 Class**)*

| Mã & Bậc | Tên Vật Phẩm | Ô & Class khóa | Tạo hình 2D | Chỉ số & `+Skill` nổi bật | **Nội tại Độc quyền (Unique Passive)** |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `ITM-LEG-Z5-ALL` *(5 món riêng)* | **Bộ Nhẫn / Ấn Ký Hư Không** *(5 bản riêng khóa theo 5 Class)* | `ACCESSORY` • **Từng Class riêng** | Ấn ký/nhẫn đen tỏa tia sét tím | +Chỉ số chính, +Crit/CDR/Block, **`+2 Kỹ năng Tầng 4 của Class`** | *Khe Nứt Không Gian:* Có 15% tỷ lệ khi tung kỹ năng giảm ngay 2 giây hồi chiêu cho toàn bộ kỹ năng còn lại (CD 10s). |
| `ITM-MYT-Z5-FGT` *(Mythic)* | **Cự Thủ Phá Diệt Hư Không** | `WEAPON` • **Đấu Sĩ** | Đôi găng sắt đen năng lượng tím phát sáng | Công VL tối thượng, +STR, +Hút máu, +Xuyên Giáp, **`+2 Toàn bộ kỹ năng Đấu Sĩ`** | **Nghiền Nát Không Gian:** Đòn đánh thứ 5 tạo lỗ đen nhỏ hút toàn bộ quái trong bán kính 3m và gây 300% sát thương Vật lý. |
| `ITM-MYT-Z5-MGE` *(Mythic)* | **Quyền Trượng Hư Vô** | `WEAPON` • **Pháp Sư** | Trượng pha lê tím trôi lơ lửng không cần cầm sát | Công Phép tối thượng, +INT, +Crit DMG, -CDR, **`+2 Toàn bộ kỹ năng Pháp Sư`** | **Cộng Hưởng Đa Nguyên Tố:** Tung chiêu Hỏa, Băng hoặc Lôi tăng +20% sát thương cho 2 nguyên tố còn lại trong 6 giây (khuyến khích build lai đa nguyên tố). |
| `ITM-MYT-Z5-KNT` *(Mythic)* | **Thánh Kiếm Phán Quyết Hư Không** | `WEAPON` • **Hiệp Sĩ** | Đại kiếm ánh tím đen có vòng hào quang sau chuôi | Công VL, +VIT, +Giáp, +Kháng CC, **`+2 Toàn bộ kỹ năng Hiệp Sĩ`** | **Bất Tử Trận Địa:** Khi HP tụt xuống dưới 15%, tự động bật bất tử 3 giây, hồi 40% HP và khiêu khích toàn bộ Boss/Quái trong Khu (CD 90s). |
| `ITM-MYT-Z5-HLR` *(Mythic)* | **Thánh Thư Tái Sinh** | `OFFHAND` • **Healer** | Sách cổ bay quanh nhân vật, trang giấy phát sáng vàng tím | Công Phép, +Hồi máu cực lớn, +MP, -CDR, **`+2 Toàn bộ kỹ năng Healer`** | **Phép Màu Cứu Rỗi:** Hồi sinh đồng đội tức thì không cần thời gian niệm (cast) và tăng +25% toàn bộ sát thương cho Party trong 10 giây (CD 45s). |
| `ITM-MYT-Z5-ASN` *(Mythic)* | **Song Đao Vô Ảnh** | `WEAPON` • **Sát Thủ** | Song đao bóng đêm không có lưỡi thật, chỉ là vệt năng lượng đỏ tím | Công VL tối thượng, +AGI, +Crit Rate, +Tốc đánh, **`+2 Toàn bộ kỹ năng Sát Thủ`** | **Nhất Kích Đoạt Hồn:** Mọi đòn đánh từ trạng thái Tàng Hình chắc chắn 100% Bạo kích, bỏ qua 50% Giáp Boss và làm mới lại 50% Cooldown kỹ năng Lướt (Dash). |

---

## 6. Vật Phẩm Tiêu Hao, Nguyên Liệu & Vòng Đời Vật Phẩm (Item Sink)

### 6.1. Vật phẩm dùng chung (`required_class = NULL`)

| Mã Vật phẩm | Tên | Công dụng | Nguồn nhận |
| :--- | :--- | :--- | :--- |
| `CON_HP_T1..T5` | **Bình Máu (Nhỏ → Siêu Cấp)** | Hồi ngay 25%–50% HP (Cooldown 8 giây để không thay thế vai trò Healer). | Shop NPC (Vàng), Rơi từ quái |
| `CON_MP_T1..T5` | **Bình Năng Lượng (Nhỏ → Siêu Cấp)** | Hồi ngay 30%–60% MP (Cooldown 8 giây). | Shop NPC (Vàng), Rơi từ quái |
| `CON_RESPEC_SCROLL` | **Cuộn Tẩy Tủy Toàn Phần** | Hoàn trả 100% Điểm Tiềm năng & Kỹ năng (kể cả Mastery) để đổi hướng build. | Nhiệm vụ mốc cấp, Rơi từ Tinh Anh/Boss |
| `CON_TP_STONE` | **Đá Dịch Chuyển Làng** | Đưa nhân vật tức thì về Làng Tân Thủ (`Z1`) khi không trong giao tranh. | Shop NPC (Vàng) |
| `MAT_ESSENCE_1..4` | **Mảnh Tinh Chất** *(Thường / Hiếm / Sử Thi / Huyền Thoại)* | Nguyên liệu dùng để **Cường hóa trang bị (`+1` đến `+10`)** hoặc **Đúc lại 1 dòng Affix** trên trang bị. | **Phân giải (Salvage)** trang bị thừa hoặc đồ rơi sai Class |

### 6.2. Vòng đời Vật phẩm & Cơ chế Phân giải (Giải quyết đồ rác & đồ sai Class)

```mermaid
flowchart LR
    Drop["Quái / Boss Rơi Đồ"] --> CheckBag{"Túi đồ còn chỗ?"}
    CheckBag -->|"Còn chỗ"| Inv["Túi đồ (Inventory)"]
    CheckBag -->|"Đầy"| Mail["Hòm thư (Mailbox - 7 ngày)"] --> Inv
    Inv -->|"Đúng Class & Mạnh hơn"| Equip["Trang bị (Equipped)"]
    Inv -->|"Sai Class nhưng Quý (Epic+)"| Stash["Kho Chung Tài Khoản<br>(Chuyển cho nhân vật phụ)"]
    Inv -->|"Đồ thừa / Sai Class"| Salvage["Phân giải (Salvage)<br>→ Nhận Mảnh Tinh Chất + Vàng"]
    Inv -->|"Đồ Common/Uncommon"| Sell["Bán NPC → Nhận Vàng"]
```

- **Quy tắc Cường hóa an toàn ở MVP (`BR-ENH-01`):** Trang bị có thể cường hóa từ `+0` lên `+10` bằng Vàng + Mảnh Tinh Chất (tăng `+5%` chỉ số gốc mỗi cấp). **Thất bại chỉ tốn nguyên liệu, KHÔNG làm vỡ hay giảm cấp trang bị** (giữ trải nghiệm tích cực, đặc biệt với đồ *Mythic* siêu hiếm).

---

## 7. Cấu trúc JSON chuẩn của Item (Handoff cho Developer Kotlin/PostgreSQL)

Để Developer có thể đưa thẳng thiết kế này vào bảng `ITEM_TEMPLATES` và `ITEM_INSTANCES`:

### 7.1. Mẫu `ITEM_TEMPLATE` (Cấu hình Admin quản lý)
```json
{
  "id": "ITM-MYT-Z5-ASN",
  "name": "Song Đao Vô Ảnh",
  "slot": "WEAPON",
  "rarity": "MYTHIC",
  "required_class": "ASSASSIN",
  "required_level": 60,
  "boss_only": true,
  "sprite_asset_url": "r2://items/weapons/assassin_void_blades.png",
  "base_stats": {
    "phys_atk_min": 420,
    "phys_atk_max": 485,
    "attack_speed": 1.45
  },
  "guaranteed_affixes": [
    { "code": "SFX_SKILL_BONUS", "target": "ALL_ASSASSIN_SKILLS", "min": 2, "max": 2 }
  ],
  "affix_roll_rules": { "prefix_count": 3, "suffix_count": 1 },
  "unique_passive": {
    "id": "PASSIVE_VOID_STRIKE",
    "name": "Nhất Kích Đoạt Hồn",
    "params": { "stealth_crit_rate": 1.0, "ignore_armor_pct": 0.5, "dash_cdr_refund_pct": 0.5 }
  }
}
```

### 7.2. Mẫu `ITEM_INSTANCE` (Món đồ thực tế trong túi người chơi)
```json
{
  "instance_id": "9f8c2a1b-4d7e-4b10-9a3e-123456789abc",
  "template_id": "ITM-MYT-Z5-ASN",
  "owner_character_id": "char-001",
  "location": "EQUIPPED",
  "enhance_level": 7,
  "rolled_affixes": [
    { "code": "PFX_PHYS_DMG", "value": 29.5 },
    { "code": "PFX_ARMOR_PEN", "value": 18.0 },
    { "code": "PFX_DOT_DMG", "value": 34.0 },
    { "code": "SFX_CRIT_RATE", "value": 12.5 },
    { "code": "SFX_SKILL_BONUS", "target": "ALL_ASSASSIN_SKILLS", "value": 2 }
  ],
  "dropped_from_monster_id": "BOSS_Z5_VOID_OVERLORD",
  "created_at": "2026-12-09T14:55:00Z"
}
```
