# 02. ĐẶC TẢ LUẬT NGHIỆP VỤ GAME (GAME BUSINESS RULES SPECIFICATION)
**Dự án:** Chronos Realm 2D (Web MMORPG 2D)  
**Phiên bản:** 1.0 | **Ngày lập:** 2026-12-09  

---

## 1. Hệ thống 5 Class Nhân vật (Character Classes)

Mỗi tài khoản có thể tạo tối đa **5 nhân vật** (cho phép trải nghiệm trọn vẹn cả 5 Class). Khi tạo nhân vật, người chơi chọn cố định 1 trong 5 hệ phái sau (**không thể đổi Class sau khi tạo** — `BR-CLS-01`):

| Mã Class | Tên Class | Vai trò chính (Role) | Vũ khí đặc trưng (Class-locked) | Giáp đặc trưng (Class-locked) | Chỉ số trọng tâm |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `FIGHTER` | **Đấu Sĩ** | Sát thương cận chiến (Melee Bruiser/DPS), combo mạnh, bền bỉ | Găng Tay Chiến, Đại Đao, Cự Phủ | Giáp Da Chiến (Medium Armor) | STR, VIT |
| `MAGE` | **Pháp Sư** | Sát thương phép tầm xa (Ranged AoE DPS), khống chế nguyên tố | Trượng Phép, Cầu Pha Lê, Sách Cổ | Áo Choàng Pháp Sư (Cloth) | INT, AGI |
| `KNIGHT` | **Hiệp Sĩ** | Chống chịu tuyến đầu (**Tank**), hút sát thương (Taunt/Aggro), bảo vệ đồng đội | Kiếm & Khiên, Thương Nặng | Giáp Tấm Nặng (Heavy Plate) | VIT, STR |
| `HEALER` | **Healer** *(Mục Sư)* | Trị liệu (**Support/Healer**), giải hiệu ứng (Cleanse), buff đồng đội, hồi sinh | Quyền Trượng Thánh, Lư Hương | Lễ Phục Thánh (Sacred Robe) | INT, VIT |
| `ASSASSIN` | **Sát Thủ** | Sốc sát thương đơn mục tiêu (Burst DPS), tốc đánh/bạo kích cao, tàng hình, độc & chảy máu | Song Chủy Thủ (Dao Găm), Phi Tiêu, Ám Khí | Dạ Hành Y (Shadow Garb) | AGI, STR |

---

## 2. Hệ thống Phân bổ Điểm & Xây dựng Lối chơi (Grim Dawn-Style Build System)

Để đảm bảo tính đa dạng tối đa theo yêu cầu (*"người chơi có thể chọn phân bổ điểm vào kỹ năng mình thích để chơi như Grim Dawn"*), hệ thống phát triển nhân vật gồm **3 tầng tùy biến độc lập**:

### 2.1. Tầng 1: Điểm Tiềm năng (Attribute Points) — `BR-BUILD-01`
- Mỗi khi tăng 1 cấp độ (Lv.2 → Lv.60), nhân vật nhận được **+3 Điểm Tiềm năng**.
- Người chơi tự do phân bổ vào 4 chỉ số gốc (không bắt buộc theo khuôn mẫu):
  - **STR (Sức mạnh):** Tăng Sát thương Vật lý, Xuyên giáp, Sức mang vác.
  - **INT (Trí tuệ):** Tăng Sát thương Phép, Hiệu quả Hồi máu (Healing Power), Tối đa MP & Hồi MP.
  - **VIT (Thể lực):** Tăng Tối đa HP, Phòng thủ Vật lý/Phép, Kháng hiệu ứng bất lợi.
  - **AGI (Nhanh nhẹn):** Tăng Tỷ lệ Bạo kích (Crit Rate), Né tránh (Evasion), Tốc độ đánh / Tốc độ thi triển (Cast Speed).

### 2.2. Tầng 2: Thanh Tinh Thông (Mastery Bar) & Điểm Kỹ Năng — `BR-BUILD-02`
Lấy cảm hứng trực tiếp từ **Mastery Bar của Grim Dawn**:
- Mỗi khi lên cấp, nhân vật nhận **+3 Điểm Kỹ năng (Skill Points)** (từ Lv.2 đến Lv.50) và **+2 Điểm Kỹ năng** (từ Lv.51 đến Lv.60).
- Người chơi phải cân nhắc **đánh đổi (Trade-off)** khi dùng chung nguồn Skill Points này cho 2 việc:
  1. **Đổ vào Thanh Tinh Thông (Mastery Bar: 0 → 50 điểm):**
     - Cộng trực tiếp chỉ số nền (HP, MP, chỉ số chính của Class) cho mỗi điểm đầu tư.
     - Mở khóa các **Tầng Kỹ Năng (Skill Tiers)**:
       - **Tầng 1:** Mở tại `1 điểm` Mastery
       - **Tầng 2:** Mở tại `10 điểm` Mastery
       - **Tầng 3:** Mở tại `20 điểm` Mastery
       - **Tầng 4:** Mở tại `35 điểm` Mastery
       - **Tầng 5 (Kỹ năng Tối thượng / Exclusive Aura):** Mở tại `50 điểm` Mastery
  2. **Đổ vào Các Node Kỹ Năng (Active / Passive / Modifier / Transmuter):** Tăng sức mạnh trực tiếp cho chiêu thức đã chọn.

### 2.3. Tầng 3: Cấu trúc Cây Kỹ Năng Đa Nhánh & Node Biến Đổi — `BR-BUILD-03`

```mermaid
flowchart LR
    M["<b>Mastery Bar (0-50)</b><br>Mở khóa các Tầng"] --> AS["<b>Kỹ năng Chủ động (Active Skill)</b><br>Cấp 1 - 12"]
    AS --> MOD1["<b>Modifier 1 (Nâng cấp)</b><br>Cộng thêm hiệu ứng / sát thương<br>Cấp 1 - 8"]
    MOD1 --> MOD2["<b>Modifier 2 (Chuyên sâu)</b><br>Cấp 1 - 8"]
    AS -.-> TR["<b>Transmuter (Biến thể lối chơi)</b><br>1-3 điểm | Thay đổi hoàn toàn cơ chế chiêu!"]
```

- **Quy tắc Soft Cap / Overcap (như Grim Dawn):** Một kỹ năng có cấp tối đa từ điểm cộng là `12/12`, nhưng nếu mặc trang bị hiếm (*Epic/Legendary/Mythic*) có dòng `+2 cấp kỹ năng X`, kỹ năng đó có thể vượt giới hạn lên tới `14/12` (tối đa `+6` điểm cộng thêm từ đồ — **Hard Cap**).
- **Quy tắc Exclusive Skill (Kỹ năng Độc tôn Tầng 5):** Mỗi Class có 2–3 kỹ năng Độc tôn ở mốc Mastery 50, nhưng người chơi chỉ được kích hoạt **1 kỹ năng Độc tôn duy nhất** tại một thời điểm để định hình rõ lối chơi.

#### Bảng 15 Hướng Build Mẫu (3 lối chơi khác nhau cho mỗi Class)

| Class | Hướng Build A | Hướng Build B | Hướng Build C | Ví dụ Node Biến Đổi (Transmuter) |
| :--- | :--- | :--- | :--- | :--- |
| **Đấu Sĩ** (`FIGHTER`) | **Cuồng Chiến Tốc Đánh** *(Max STR/AGI, combo liên hoàn)* | **Huyết Chiến Hút Máu** *(Cận chiến trâu bò, tự hồi HP khi đánh)* | **Chấn Động Chảy Máu** *(Đánh lan AoE + Sát thương theo thời gian DoT)* | Chiêu *Liên Hoàn Quyền*: Gắn Transmuter biến thành **Trọng Quyền** (thêm Cooldown 4s nhưng sát thương x2.5 + choáng diện rộng). |
| **Pháp Sư** (`MAGE`) | **Hỏa Ngục Dồn Sát Thương** *(Thiêu đốt, nổ diện rộng)* | **Băng Giá Khống Chế** *(Làm chậm, đóng băng, giữ khoảng cách)* | **Lôi Thần Tốc Độ** *(Sét giật chuỗi liên hoàn, giảm hồi chiêu)* | Chiêu *Cầu Lửa*: Gắn Transmuter **Chuyển Hóa Băng** (100% sát thương Lửa đổi thành Băng + thêm hiệu ứng Đóng Băng). |
| **Hiệp Sĩ** (`KNIGHT`) | **Pháo Đài Bất Tử** *(Thuần Tank: Giáp tối đa, Khiên chặn, Taunt diện rộng)* | **Giáp Gai Phản Sát Thương** *(Retaliation Tank: Quái tự đánh tự chết)* | **Thánh Chiến Đột Kích** *(Off-tank / Bruiser: Đẩy lùi, gây sát thương theo % Giáp)* | Chiêu *Khiên Chắn*: Gắn Transmuter **Khiên Cuồng Nộ** (bỏ giảm sát thương để chuyển 150% chỉ số Giáp thành sát thương húc). |
| **Healer** (`HEALER`) | **Thánh Dược Thuần Trị Liệu** *(Hồi máu diện rộng, giải độc, hồi sinh Party)* | **Ánh Sáng Bảo Hộ** *(Buff khiên ảo, tăng công/thủ cho toàn đội)* | **Thẩm Phán Chiến Đấu** *(Battle Cleric: Biến kỹ năng hồi máu thành gây sát thương phép để solo farm)* | Chiêu *Vòng Tròn Trị Liệu*: Gắn Transmuter **Vòng Tròn Trừng Phạt** (giảm 50% lượng hồi máu nhưng gây sát thương Ánh Sáng liên tục lên quái đứng trong vòng). |
| **Sát Thủ** (`ASSASSIN`) | **Ám Ảnh Bạo Kích** *(Tàng hình áp sát, sốc sát thương 100% Crit sau lưng)* | **Độc Ảnh Sát Nhân** *(Tích tầng Độc & Chảy Máu rút máu Boss cực nhanh)* | **Phi Tiêu Cơ Động** *(Đánh tầm trung bằng ám khí, phân thân né đòn kiểu Ninja)* | Chiêu *Đoạt Mệnh Đâm*: Gắn Transmuter **Lưỡi Dao Tẩm Độc** (giảm 40% sát thương tức thì nhưng chuyển thành sát thương Độc cộng dồn 5 tầng + giảm giáp Boss). |

### 2.4. Quy tắc Tẩy Điểm (Respec Rules) — `BR-BUILD-04`
- Người chơi có thể gặp NPC *Học Giả Tẩy Tủy* tại Làng Khởi Nguyên để **rút lại từng điểm kỹ năng** (tốn Vàng tăng dần theo tổng số lần tẩy, có mức trần) hoặc dùng vật phẩm **Cuộn Tẩy Điểm** để reset toàn bộ Điểm Tiềm năng / Kỹ năng.
- **Ràng buộc:** Không thể rút điểm khỏi Thanh Mastery xuống thấp hơn mốc yêu cầu của một kỹ năng đang có điểm (phải rút điểm ở kỹ năng tầng cao trước).

---

## 3. Hệ thống Vùng Đất, Quái Vật & Hiệu Ứng Suy Yếu Vượt Cấp

### 3.1. Bản đồ 5 Vùng Đất & Thiết kế Quái vật / Trùm Vùng (Lv.1 – Lv.60)

Mỗi vùng đất được chia thành nhiều **Khu (Channel)**, tối đa **25 người chơi/Khu** (`BR-ZONE-02`), cho phép người chơi tự do chuyển Khu (cooldown 10 giây) để tránh quá đông hoặc tụ họp cùng Party săn Boss.

| Mã Vùng | Tên Vùng Đất | Bối cảnh 2D (Side-scrolling) | Cấp đề xuất (`Min - Max`) | Quái Thường & Quái Tinh Anh (Tạo hình đề xuất) | **Trùm Vùng (Zone Boss)** & Tạo hình / Cơ chế | Chu kỳ Hồi sinh Boss |
| :--- | :--- | :--- | :---: | :--- | :--- | :---: |
| `Z1` | **Rừng Nguyên Sinh** *(Làng Tân Thủ & Bìa Rừng)* | Rừng tre/gỗ xanh mát, nắng xuyên lá, cầu gỗ, đền cổ nhỏ | **Lv. 1 – 12** | - *Ốc Sên Rêu* (chậm, thân thiện)<br>- *Sói Rừng Xám* (vồ cận chiến)<br>- *Tinh Anh: Gấu Nâu Cuồng Nộ* (húc văng) | **Mộc Tinh Cổ Thụ (Elder Treant)**<br>Tạo hình: Cây cổ thụ khổng lồ mắt phát sáng xanh, rễ cây trồi mặt đất.<br>Cơ chế: Triệu hồi rễ trói chân (cần Healer giải/né), quật cành diện rộng. | **30 phút** |
| `Z2` | **Đầm Lầy Độc Tố** | Rừng ngập mặn u tối, sương mù xanh lục, nấm phát sáng tím, mặt nước sủi bọt | **Lv. 13 – 25** | - *Ếch Phun Độc* (tầm xa)<br>- *Xác Ướp Bùn Lầy* (chậm, trâu)<br>- *Tinh Anh: Nhện Độc Chúa* (bắn tơ giữ chân) | **Xà Vương Đầm Lầy (Venom Hydra)**<br>Tạo hình: Rắn khổng lồ 3 đầu vảy tím lục, phun vũng độc.<br>Cơ chế: Rải vùng độc liên tục theo thời gian (DoT), cần Hiệp sĩ xoay đầu Boss khỏi team. | **45 phút** |
| `Z3` | **Hẻm Núi Dung Nham** | Vách đá đen cháy xém, dòng nham thạch chảy rực đỏ, cầu xích sắt treo | **Lv. 26 – 38** | - *Tiểu Quỷ Lửa* (bay lơ lửng, ném cầu lửa)<br>- *Người Đá Bazan* (giáp cực dày)<br>- *Tinh Anh: Chiến Binh Nham Thạch* (búa lửa) | **Hỏa Long Thiết Giáp (Ignis Drake)**<br>Tạo hình: Rồng lửa 2 chân bọc vảy thép nóng chảy, cánh lửa.<br>Cơ chế: Gồng hơi phun lửa toàn mặt sàn (bắt buộc nhảy lên bậc đá cao để né!). | **60 phút** |
| `Z4` | **Phế Tích Băng Giá** | Thành cổ tuyết phủ, cột băng pha lê trong suốt, bão tuyết rơi ngang | **Lv. 39 – 50** | - *Bóng Ma Tuyết* (tàng hình, áp sát)<br>- *Người Tuyết Khổng Lồ* (ném tảng băng)<br>- *Tinh Anh: Kỵ Sĩ Băng Hàn* (thương băng gây đóng băng) | **Nữ Hoàng Băng Giá (Frost Empress)**<br>Tạo hình: Hoàng hậu mặc áo giáp băng trôi lơ lửng, vương miện pha lê.<br>Cơ chế: Gây hiệu ứng *Tê Cóng* tích lũy (đủ 5 tầng bị đóng băng 3s, cần Healer Cleanse & hồi máu liên tục). | **90 phút** |
| `Z5` | **Vực Thẳm Hắc Ám** *(Endgame)* | Đảo đá bay lơ lửng giữa hư không tím đen, vết nứt không gian, xích ma thuật | **Lv. 51 – 60** | - *Ác Quỷ Hư Không* (dịch chuyển tức thời)<br>- *Hộ Vệ Hắc Ám* (khiên bóng tối)<br>- *Tinh Anh: Sứ Giả Tử Thần* (lưỡi hái hút máu) | **Chúa Tể Hư Không (Void Overlord)**<br>Tạo hình: Kỵ sĩ giáp đen khổng lồ có 4 cánh tay năng lượng tím và mắt đỏ.<br>Cơ chế 2 Phase: Ở 50% máu triệu hồi Phân thân + vùng sát thương bóng tối, đòi hỏi đầy đủ đội hình Tank + Healer + 3 DPS/Sát thủ. | **120 phút** |

---

### 3.2. Quy tắc Hiệu ứng Suy Yếu Vượt Cấp (`BR-ZONE-01`)

Người chơi **KHÔNG bị chặn cửa** khi bước vào vùng đất có cấp độ đề xuất cao hơn cấp hiện tại của mình (khuyến khích sự tò mò và khám phá). Tuy nhiên, ngay khi bước vào vùng có `player_level < zone_min_level`, **Hệ thống Game (Game System)** tự động áp đặt hiệu ứng bất lợi không thể giải trừ: **Áp Lực Vùng Đất (Zone Suppression)**.

Gọi mức chênh lệch cấp độ là:  
$$\Delta = \text{zone\_min\_level} - \text{player\_level} \quad (\text{khi } \Delta > 0)$$

| Mức chênh lệch ($\Delta$) | Trạng thái hiển thị (UI) | Giảm Sát thương & Hồi máu gây ra | Tăng Sát thương phải nhận từ Quái | Giảm Chính xác (Tỷ lệ Đánh trượt / Miss) |
| :---: | :--- | :---: | :---: | :---: |
| **$\Delta = 0$** | Bình thường (Không debuff) | `0%` | `0%` | `0%` |
| **$1 \le \Delta \le 3$** | 🟡 *Áp Lực Nhẹ* (Cảnh báo vàng) | `-10% × Δ` (tối đa `-30%`) | `+15% × Δ` (tối đa `+45%`) | `+5% × Δ` |
| **$4 \le \Delta \le 7$** | 🟠 *Áp Lực Nặng* (Cảnh báo cam) | `-30% - 10% × (Δ - 3)` (tối đa `-70%`) | `+45% + 20% × (Δ - 3)` (tối đa `+125%`) | `+15% + 7% × (Δ - 3)` |
| **$\Delta \ge 8$** | 🔴 *Áp Lực Hủy Diệt* (Cảnh báo đỏ nhấp nháy) | **Cố định `-85%`** *(Vẫn gây tối thiểu 15% sát thương, không bị chia 0)* | **Cố định `+200%`** *(Nhận x3 sát thương)* | **Cố định `+60%`** |

**Quy tắc bổ sung cho cơ chế Vượt Cấp:**
1. **Cảnh báo trước khi vào:** Khi người chơi bấm vào Cổng dịch chuyển sang vùng có $\Delta > 0$, giao diện bật hộp thoại xác nhận hiển thị rõ % suy yếu hiện tại (*"Vùng này yêu cầu cấp 26. Bạn sẽ bị giảm X% sát thương và nhận thêm Y% sát thương. Tiếp tục?"*).
2. **Tự động gỡ bỏ:** Ngay khi người chơi tăng cấp đạt `player_level >= zone_min_level` ngay trong vùng, hoặc quay về vùng phù hợp cấp, Hệ thống Game tự động gỡ bỏ debuff ngay lập tức.
3. **Tính toán phía Server:** 100% hệ số suy yếu được áp dụng trong công thức sát thương tại Backend Kotlin, Client chỉ nhận cờ `suppression_tier` để hiển thị icon cảnh báo.

---

## 4. Hệ thống Vật Phẩm, Độ Hiếm, Khóa Class & Quy tắc Rơi Đồ

### 4.1. Phân cấp 6 Bậc Hiếm Vật Phẩm (`BR-ITEM-02`)

| Bậc (Tier) | Tên độ hiếm | Mã màu UI | Số dòng chỉ số phụ (Random Affixes) | Nguồn rơi cho phép (Drop Source) | Đặc tính nổi bật |
| :---: | :--- | :--- | :---: | :--- | :--- |
| 1 | **Common** *(Thường)* | Trắng `#FFFFFF` | 0 dòng | Quái thường, Cửa hàng NPC | Chỉ có chỉ số cơ bản (Công/Thủ). |
| 2 | **Uncommon** *(Khá)* | Xanh lá `#22C55E` | 1 – 2 dòng | Quái thường, Tinh Anh, Boss | Cộng thêm chỉ số cơ bản (STR/INT/VIT/AGI). |
| 3 | **Rare** *(Hiếm)* | Xanh dương `#3B82F6` | 3 dòng | Quái thường (thấp), Tinh Anh, Boss | Có thêm tốc đánh, bạo kích, xuyên giáp, hồi MP. |
| 4 | **Epic** *(Sử Thi)* | Tím `#A855F7` | 4 dòng | Quái Tinh Anh (thấp), Trùm Vùng | Có thể chứa dòng `+1 cấp kỹ năng` cụ thể của Class. |
| 5 | **Legendary** *(Huyền Thoại)* | Vàng cam `#F59E0B` | 4 dòng + **1 Nội tại đặc biệt** | **DUY NHẤT Trùm Vùng (Zone Boss)** | Nội tại thay đổi lối build + `+2 cấp kỹ năng`. Phát thông báo toàn Khu khi rơi. |
| 6 | **Mythic** *(Thần Thoại)* | Đỏ thẫm `#EF4444` *(Viền phát sáng)* | 5 dòng + **1 Nội tại Thần Thoại** | **DUY NHẤT Trùm Vùng (Zone Boss)** | Trang bị đỉnh cao nhất game (`+2~3 cấp kỹ năng` hoặc `+1 toàn bộ Kỹ năng Class`). **Phát thông báo toàn Server!** |

### 4.2. Quy tắc Bảng Tỷ Lệ Rơi Đồ (Drop Table Rules) — `BR-LOOT-01`

Bảng tỷ lệ rơi trang bị tham chiếu (Admin có thể tinh chỉnh qua Admin Panel, nhưng ràng buộc hệ thống **cấm gán đồ Legendary/Mythic vào quái thường/tinh anh**):

| Loại Quái | Không rơi trang bị | Common | Uncommon | Rare | Epic | **Legendary** | **Mythic** |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **Quái Thường** | 70.0% | 20.0% | 8.0% | 2.0% | 0% | **0% (Cấm)** | **0% (Cấm)** |
| **Quái Tinh Anh (Elite)** | 30.0% | 15.0% | 30.0% | 21.0% | 4.0% | **0% (Cấm)** | **0% (Cấm)** |
| **Trùm Vùng (Zone Boss)** | 0% *(Luôn rơi ít nhất 1 món)* | 0% | 20.0% | 55.0% | 23.85% | **1.00%** *(Cực thấp)* | **0.15%** *(Siêu hiếm)* |

#### Quy tắc Quyền Sở Hữu & Chia Đồ Khi Đánh Boss (Loot Attribution) — `BR-LOOT-02`:
- Khi Trùm Vùng bị hạ gục, hệ thống áp dụng cơ chế **Personal Loot (Rơi đồ cá nhân)** cho những người chơi/Party đủ điều kiện nhằm chống nạn "cướp đồ" (ninja loot) gây ức chế:
  - **Điều kiện nhận lượt quay thưởng Boss:** Người chơi (hoặc Party của họ) phải gây tối thiểu **3% tổng lượng máu Boss** HOẶC thực hiện lượng **Hồi máu/Chịu sát thương tương đương** (để bảo vệ vai trò của **Healer** và **Hiệp sĩ Tank**, không bị thiệt thòi so với DPS!).
  - **Chống "ké" cấp thấp:** Nếu người chơi đang dính trạng thái *Áp Lực Hủy Diệt* ($\Delta \ge 8$) và đứng ngoài phạm vi chiến đấu hoặc chết trước khi Boss còn >50% máu mà không hồi sinh tham chiến, sẽ không được tính lượt quay thưởng Boss.

### 4.3. Quy tắc Khóa Trang Bị Theo Class (`BR-ITEM-01`)
- **Phân loại vật phẩm:**
  1. **Trang bị chiến đấu** *(Vũ khí chính, Vũ khí phụ/Khiên, Áo giáp, Mũ, Giày, Phụ kiện Class)*: Bắt buộc có trường `required_class` ∈ `{FIGHTER, MAGE, KNIGHT, HEALER, ASSASSIN}`.
  2. **Vật phẩm tiêu hao / Nguyên liệu** *(Bình HP, Bình MP, Cuộn Tẩy Điểm, Đá Nâng Cấp)*: `required_class = NULL` (mọi Class đều dùng được).
- **Kiểm tra nghiêm ngặt (2 lớp):**
  - **UI (Client):** Nếu `item.required_class != character.class_code`, hiển thị viền đỏ/dòng chữ đỏ *"Chỉ dành cho: [Tên Class]"* và làm mờ nút "Trang bị".
  - **Backend (Game System):** Khi nhận lệnh `EQUIP_ITEM(item_instance_id)`, Server kiểm tra `item.required_class == character.class_code` VÀ `character.level >= item.required_level`. Nếu sai, từ chối thao tác và trả về lỗi `ERR_CLASS_RESTRICTED`.
- **Xử lý khi nhặt trúng đồ Class khác:**
  - Khi đánh Boss, tỷ lệ rơi đồ đúng Class của người chơi được ưu tiên **60%**, **40%** còn lại có thể rơi đồ của 4 Class còn lại (tăng giá trị chơi nhiều nhân vật).
  - Người chơi có thể: (a) Cất vào **Kho Chung Tài Khoản (Shared Stash)** để chuyển cho nhân vật phụ thuộc Class đó của chính mình, (b) Phân giải thành nguyên liệu cường hóa, hoặc (c) Bán cho NPC lấy Vàng.
