# 03. ĐẶC TẢ CHỨC NĂNG (FRS), USE CASES & MÔ HÌNH QUY TRÌNH (BPMN)
**Dự án:** Chronos Realm 2D (Web MMORPG 2D)  
**Phiên bản:** 1.0 | **Ngày lập:** 2026-12-09  

---

## 1. Bảng Yêu cầu Chức năng tổng hợp (Functional Requirements Matrix)

### 1.1. Phân hệ Người chơi (Player / User)

| Mã FR | Tên chức năng | Ưu tiên (MoSCoW) | Mô tả nghiệp vụ cốt lõi |
| :--- | :--- | :---: | :--- |
| **FR-P01** | Đăng ký / Đăng nhập & Tạo Nhân vật | Must Have | Tạo tài khoản (Email/Password hoặc Google OAuth); tạo tối đa 5 nhân vật, chọn cố định 1 trong 5 Class (*Đấu sĩ, Pháp sư, Hiệp sĩ, Healer, Sát thủ*). |
| **FR-P02** | Di chuyển, Chiến đấu 2D & Chuyển Khu | Must Have | Di chuyển trái/phải/nhảy, tung kỹ năng real-time qua WebSocket; hỗ trợ phím PC và Joystick ảo trên Mobile Web; cho phép chuyển Khu (Channel) trong cùng Vùng. |
| **FR-P03** | Chuyển Vùng Đất & Cảnh báo Vượt Cấp | Must Have | Đi qua Cổng dịch chuyển sang Vùng đất bất kỳ; nếu cấp thấp hơn `zone_min_level`, hiển thị hộp thoại cảnh báo % Suy Yếu và áp dụng debuff *Áp Lực Vùng Đất* khi vào. |
| **FR-P04** | Phân bổ Điểm Tiềm năng & Cây Kỹ năng (Grim Dawn) | Must Have | Cộng điểm vào 4 chỉ số gốc (STR/INT/VIT/AGI), đổ Skill Points vào Thanh Mastery (0–50), nâng cấp Active Skill, Modifier, chọn Transmuter và 1 Exclusive Skill. |
| **FR-P05** | Tẩy điểm (Respec) | Should Have | Gặp NPC hoặc dùng vật phẩm để hoàn trả điểm kỹ năng/tiềm năng, cho phép người chơi thay đổi lối build linh hoạt. |
| **FR-P06** | Túi đồ, Kho chung & Trang bị Khóa Class | Must Have | Nhặt đồ rơi, xem thông tin 6 bậc hiếm (*Common → Mythic*), trang bị vật phẩm (chỉ cho phép mặc đúng Class & đúng cấp độ), cất vào Kho Chung Tài Khoản, phân giải hoặc bán NPC. |
| **FR-P07** | Tổ đội (Party) & Chat | Should Have | Mời/rời Party (tối đa 5 người — lý tưởng 1 Tank + 1 Healer + 3 DPS/Sát thủ) để chia sẻ đóng góp khi đánh Trùm Vùng và chat khu vực/tổ đội. |

### 1.2. Phân hệ Quản trị viên (Admin / GM)

| Mã FR | Tên chức năng | Ưu tiên (MoSCoW) | Mô tả nghiệp vụ cốt lõi |
| :--- | :--- | :---: | :--- |
| **FR-A01** | Quản lý Cấu hình Vùng Đất & Quái vật/Boss | Must Have | Thêm/Sửa/Tắt Vùng đất (`min_level`, `max_level`, hệ số suy yếu), tạo/sửa thông số Quái thường, Tinh Anh, Trùm Vùng và chu kỳ hồi sinh (Respawn Timer). |
| **FR-A02** | Quản lý Danh mục Vật phẩm & Bảng Drop Rate | Must Have | Tạo/Sửa vật phẩm (Rarity, `required_class`, Affix pool), cấu hình Drop Table. Hệ thống chặn lưu nếu Admin vô tình gán đồ *Legendary/Mythic* vào quái thường/tinh anh. |
| **FR-A03** | Cân bằng Kỹ năng & Class | Should Have | Điều chỉnh hệ số sát thương, thời gian hồi chiêu, mức tiêu hao MP của từng Skill/Modifier/Transmuter từ Admin Panel (ghi lịch sử thay đổi/versioning). |
| **FR-A04** | Quản lý Người chơi & Xử lý Gian lận | Must Have | Tra cứu thông tin nhân vật/túi đồ, khóa (Ban) tạm thời hoặc vĩnh viễn tài khoản vi phạm, thu hồi vật phẩm bất hợp pháp (kèm lý do bắt buộc). |
| **FR-A05** | Giám sát Audit Log & Thông báo Toàn Server | Must Have | Theo dõi bảng log thời gian thực mọi vật phẩm *Legendary/Mythic* vừa rơi, cảnh báo bất thường (Anti-cheat), phát thông báo hệ thống hoặc bật chế độ Bảo trì. |

### 1.3. Phân hệ Hệ thống Game (Game System — Automated Actor)

| Mã FR | Tên chức năng | Ưu tiên (MoSCoW) | Mô tả nghiệp vụ cốt lõi |
| :--- | :--- | :---: | :--- |
| **FR-S01** | Động cơ Chiến đấu & Suy yếu Vượt cấp (Server-Authoritative) | Must Have | Tiếp nhận hành động từ Client, xác thực cooldown/tầm đánh/MP, áp dụng hệ số **Áp Lực Vùng Đất** ($\Delta$), tính sát thương/hồi máu/Aggro và đồng bộ trạng thái cho mọi người chơi trong Khu. |
| **FR-S02** | Quản lý Vòng đời Quái & Trùm Vùng | Must Have | Tự động sinh quái theo mật độ Khu, điều khiển AI quái (tuần tra, đuổi theo Tank có Aggro cao nhất, tung cơ chế Boss theo mốc máu), đếm ngược hồi sinh Trùm Vùng và phát thông báo sắp xuất hiện Boss. |
| **FR-S03** | Động cơ Quay số Rơi đồ (RNG Loot Engine) | Must Have | Tính toán đóng góp chiến đấu (DPS + Tank + Healer), chạy thuật toán RNG theo Drop Table của quái/Boss, sinh ngẫu nhiên dòng chỉ số (Affixes), áp dụng ưu tiên 60% đúng Class, phát thông báo toàn Khu/Server cho đồ *Legendary/Mythic*. |
| **FR-S04** | Xác thực Trang bị & Xây dựng Kỹ năng | Must Have | Kiểm tra điều kiện `required_class`, `required_level`, điều kiện tiên quyết của Mastery Bar và Skill Tree trước khi ghi nhận thay đổi chỉ số nhân vật. |
| **FR-S05** | Tự động Lưu dữ liệu & Phát hiện Gian lận | Must Have | Auto-save trạng thái nhân vật mỗi 30 giây từ RAM/Redis xuống PostgreSQL; lưu tức thì (ACID) khi nhặt đồ *Epic+*; tự động gắn cờ cảnh báo gửi Admin nếu phát hiện tốc độ/sát thương/tỷ lệ bất thường. |

---

## 2. Đặc tả Use Case Trọng Tâm (Core Use Cases)

### UC-01: Chuyển Vùng Đất & Áp dụng Hiệu ứng Suy Yếu Vượt Cấp
- **Tác nhân:** Người dùng (Player), Hệ thống Game (Game System).
- **Điều kiện tiên quyết:** Nhân vật đang sống và đứng tại Cổng dịch chuyển hoặc mở Bản đồ Thế giới.
- **Luồng chính (Main Flow — Vào vùng vượt cấp):**
  1. Người chơi chọn di chuyển sang Vùng đích `Z_target` (ví dụ *Hẻm Núi Dung Nham*, `min_level = 26`).
  2. Hệ thống Game kiểm tra cấp độ nhân vật (`player_level = 20` < `26`, tính $\Delta = 6$).
  3. Hệ thống gửi cảnh báo về Client: *"Cảnh báo Áp Lực Nặng: Bạn thấp hơn vùng này 6 cấp (-60% Sát thương/Hồi máu, +105% Sát thương nhận vào, +36% Tỷ lệ đánh trượt). Bạn có chắc chắn muốn vào?"*
  4. Người chơi bấm **"Xác nhận vào"**.
  5. Hệ thống kiểm tra Khu (Channel) còn trống (< 25 người) tại `Z_target`, chuyển vị trí nhân vật sang tọa độ cửa vào, gán trạng thái debuff `ZONE_SUPPRESSION(delta=6)` vào bộ nhớ chiến đấu nhân vật.
  6. Client hiển thị bản đồ `Z_target` cùng biểu tượng debuff màu cam/đỏ trên thanh trạng thái nhân vật.
- **Luồng rẽ nhánh / Ngoại lệ (Alternate Flows):**
  - *A1 (Đủ cấp độ):* Nếu `player_level >= zone_min_level`, bỏ qua bước cảnh báo, chuyển thẳng nhân vật vào vùng và gỡ mọi debuff suy yếu cũ (nếu có).
  - *A2 (Người chơi hủy):* Ở bước 4, nếu người chơi bấm "Hủy", giữ nguyên nhân vật tại vùng hiện tại.
  - *A3 (Khu đầy 25 người):* Hệ thống tự động tạo hoặc điều phối nhân vật sang Khu kế tiếp (ví dụ Khu 2).

---

### UC-02: Đánh Trùm Vùng (Zone Boss) & Quay số Rơi đồ Legendary/Mythic
- **Tác nhân:** Người dùng (Player / Party), Hệ thống Game (Game System).
- **Điều kiện tiên quyết:** Trùm Vùng đang tồn tại trong Khu; nhân vật/Party tham gia chiến đấu.
- **Luồng chính (Main Flow):**
  1. Người chơi (hoặc Party) tấn công, chịu đòn (Tank) và hồi máu (Healer) trong trận đánh Trùm Vùng.
  2. Hệ thống Game liên tục ghi nhận **Bảng đóng góp chiến đấu (Contribution Table)** cho từng cá nhân/Party gồm: Tổng sát thương gây ra + Tổng sát thương gánh chịu hợp lệ + Tổng lượng hồi máu thực tế cho đồng đội.
  3. Khi máu Trùm Vùng về `0`, Hệ thống Game chuyển trạng thái Boss sang `DEAD` và kích hoạt bộ đếm thời gian hồi sinh (Respawn Timer).
  4. Hệ thống lọc danh sách người chơi đủ điều kiện nhận thưởng (`BR-LOOT-02`: đóng góp ≥ 3% và không vi phạm quy tắc đứng ngoài ké đồ).
  5. Với mỗi người chơi đủ điều kiện, **RNG Loot Engine** quay số theo Drop Table của Boss:
     - Xác định bậc hiếm (*Uncommon / Rare / Epic / Legendary / Mythic*).
     - Xác định Class vật phẩm (60% khớp Class người chơi, 40% ngẫu nhiên 4 Class còn lại).
     - Sinh ngẫu nhiên các dòng chỉ số phụ (Affixes) phù hợp bậc hiếm.
  6. Hệ thống mở ACID Transaction lưu vật phẩm vào DB (bảng `character_items`) và ghi `loot_audit_logs` nếu độ hiếm là *Legendary* hoặc *Mythic*.
  7. Hệ thống hiển thị vật phẩm rơi cá nhân trên màn hình người chơi; nếu trúng **Mythic**, hệ thống phát thông báo banner vàng/đỏ toàn Server!
- **Luồng rẽ nhánh / Ngoại lệ:**
  - *A1 (Túi đồ đầy):* Hệ thống tự động gửi vật phẩm vào **Hòm thư hệ thống (Mailbox)** của nhân vật (lưu trữ 7 ngày) để tuyệt đối không bị mất đồ *Legendary/Mythic*.
  - *A2 (Không đủ 3% đóng góp):* Người chơi chỉ nhận được EXP/Vàng khuyến khích nhỏ, không có lượt quay thưởng trang bị Boss.

---

### UC-03: Phân bổ Điểm Kỹ năng & Biến đổi Lối chơi (Grim Dawn System)
- **Tác nhân:** Người dùng (Player), Hệ thống Game (Game System).
- **Điều kiện tiên quyết:** Nhân vật có `unspent_skill_points > 0` và không trong trạng thái bị khóa thao tác.
- **Luồng chính (Main Flow):**
  1. Người chơi mở giao diện Bảng Kỹ Năng của Class mình.
  2. Người chơi cộng điểm vào Thanh Mastery (0→50) hoặc cộng vào các Node Kỹ năng Chủ động / Modifier / Transmuter (chế độ *Xem trước - Preview* ở Client).
  3. Người chơi bấm **"Lưu thay đổi (Confirm Build)"**.
  4. Hệ thống Game xác thực toàn bộ cây kỹ năng mới:
     - Tổng điểm tăng thêm ≤ `unspent_skill_points`.
     - Mọi kỹ năng tầng cao đều thỏa mãn mốc Mastery tối thiểu.
     - Mọi Modifier/Transmuter đều có Kỹ năng cha ≥ cấp 1.
     - Không vượt quá 1 Kỹ năng Độc tôn (Exclusive Skill) ở Tầng 5.
  5. Hệ thống cập nhật DB, tính toán lại toàn bộ chỉ số tổng hợp của nhân vật (HP, MP, Sát thương, Cooldown, Hiệu ứng Transmuter) và phản hồi trạng thái mới về Client.
- **Luồng rẽ nhánh / Ngoại lệ:**
  - *A1 (Request giả mạo / vi phạm điều kiện):* Server từ chối gói tin, trả mã lỗi `ERR_INVALID_SKILL_ALLOCATION` và đồng bộ lại trạng thái hợp lệ gần nhất cho Client.

---

### UC-04: Trang bị Vật phẩm (Kiểm tra Khóa Class)
- **Tác nhân:** Người dùng (Player), Hệ thống Game (Game System).
- **Luồng chính (Main Flow):**
  1. Người chơi chọn một vật phẩm trong túi đồ và bấm **"Trang bị (Equip)"**.
  2. Hệ thống Game kiểm tra: (a) Vật phẩm thuộc sở hữu của nhân vật, (b) `character.level >= item.required_level`, (c) `item.required_class == NULL` hoặc `item.required_class == character.class_code`.
  3. Hợp lệ → Hệ thống hoán đổi vật phẩm cũ (nếu ô trang bị đang có đồ) về túi đồ, gắn vật phẩm mới vào ô trang bị, tính lại toàn bộ chỉ số nhân vật (bao gồm điểm cộng kỹ năng `+Skill` từ đồ hiếm) và cập nhật ngoại hình 2D của nhân vật cho cả Khu nhìn thấy.
- **Luồng rẽ nhánh:**
  - *A1 (Sai Class):* `item.required_class != character.class_code` → Từ chối, trả thông báo *"Vật phẩm này chỉ dành cho hệ phái [Tên Class]!"*.

---

### UC-05: Admin Quản lý Bảng Tỷ lệ Rơi Đồ (Drop Table) & Kiểm toán Đồ Hiếm
- **Tác nhân:** Quản trị viên (Admin), Hệ thống Game (Game System).
- **Luồng chính (Main Flow):**
  1. Admin đăng nhập Admin Panel (xác thực tài khoản + 2FA) và mở mục *Quản lý Quái vật & Drop Table*.
  2. Admin chọn Trùm Vùng (ví dụ *Hỏa Long Thiết Giáp*) và chỉnh sửa tỷ lệ rơi đồ (*Legendary*, *Mythic*) hoặc thêm trang bị mới vào danh sách.
  3. Hệ thống kiểm tra tính hợp lệ: Tổng xác suất bảng Drop = 100%, và **tuyệt đối không có vật phẩm *Legendary/Mythic* nào gắn cho quái không phải Trùm Vùng (`is_boss = false`)**.
  4. Hệ thống lưu cấu hình vào PostgreSQL, ghi `admin_audit_logs` (Ai sửa, sửa gì, lúc nào) và phát tín hiệu cập nhật bộ nhớ đệm (Cache Invalidation) để Game Server áp dụng ngay mà không cần khởi động lại (Hot-reload).

---

## 3. Mô hình Quy trình Nghiệp vụ (BPMN / Swimlane Flows)

### 3.1. Luồng BPMN: Hành trình Vào Vùng Vượt Cấp → Săn Boss → Nhận Đồ Hiếm

```mermaid
flowchart TD
    subgraph P["Lane 1: Người dùng (Player)"]
        P1(["Bắt đầu: Chọn cổng sang Vùng mới"]) --> P2["Xem cảnh báo Áp Lực Vùng Đất"]
        P2 --> P3{"Xác nhận vào?"}
        P3 -->|"Không"| P_End1(["Ở lại vùng cũ"])
        P3 -->|"Có"| P4["Tham chiến cùng Party / Cá nhân"]
        P4 --> P5["Nhận đồ rơi & bấm Trang bị"]
    end

    subgraph GS["Lane 2: Hệ thống Game (Server Engine)"]
        S1{"player_level < zone_min_level?"}
        S2["Tính hệ số Δ & gửi cảnh báo UI"]
        S3["Phân Khu (<25 người) & Gắn Debuff Suy Yếu"]
        S4["Phân Khu (<25 người) — Không Debuff"]
        S5["Tính sát thương / Hồi máu (áp dụng Δ) & Ghi đóng góp"]
        S6{"Boss chết (HP = 0)?"}
        S7["Lọc người đủ điều kiện ≥ 3% đóng góp"]
        S8["Chạy RNG Loot Engine (Boss Drop Table)"]
        S9{"Rơi Legendary / Mythic?"}
        S10["Lưu DB (ACID) + Ghi Audit Log + Thông báo toàn Server"]
        S11["Lưu DB (ACID) & Gửi đồ vào Túi/Hòm thư"]
        S12{"Kiểm tra required_class == player.class?"}
        S13["Cập nhật chỉ số & ngoại hình 2D"]
        S14["Từ chối: Báo lỗi sai Class"]
    end

    subgraph ADM["Lane 3: Quản trị viên (Admin)"]
        A1["Theo dõi Dashboard Audit Log đồ hiếm & Cảnh báo Anti-cheat"]
    end

    P1 --> S1
    S1 -->|"Có (Vượt cấp)"| S2 --> P2
    S1 -->|"Không (Đủ cấp)"| S4 --> P4
    P3 -->|"Có"| S3 --> P4
    P4 --> S5 --> S6
    S6 -->|"Chưa"| P4
    S6 -->|"Rồi"| S7 --> S8 --> S9
    S9 -->|"Có"| S10 --> P5
    S10 -.->|"Real-time Alert"| A1
    S9 -->|"Không"| S11 --> P5
    P5 --> S12
    S12 -->|"Khớp Class"| S13
    S12 -->|"Sai Class"| S14
```

---

### 3.2. Biểu đồ Tuần tự (Sequence Diagram): Cơ chế Chiến đấu Server-Authoritative

```mermaid
sequenceDiagram
    actor Player as Người chơi (Nuxt + Canvas)
    participant Server as Hệ thống Game (Kotlin)
    participant Redis as Redis (Zone State)
    participant DB as PostgreSQL

    Player->>Server: WebSocket: USE_SKILL(skill_id, target_id, dir)
    Server->>Server: Xác thực Cooldown, MP, Tầm đánh & Transmuter
    Server->>Server: Kiểm tra Debuff Vượt Cấp (Δ) của Player
    Server->>Server: Tính Damage / Heal / Crit / Miss & Cập nhật Aggro
    Server->>Redis: Cập nhật HP Quái & Bảng đóng góp chiến đấu
    Server-->>Player: Broadcast tới cả Khu (Zone): SKILL_EFFECT + HP_UPDATE
    alt Quái / Boss bị hạ gục (HP <= 0)
        Server->>Server: Chạy RNG Loot Engine & Tính EXP
        Server->>DB: ACID Transaction: Lưu Đồ hiếm / EXP / Audit Log
        Server-->>Player: Gửi sự kiện LOOT_DROP + EXP_GAIN
    end
```
