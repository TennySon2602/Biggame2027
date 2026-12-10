# 01. BUSINESS REQUIREMENTS DOCUMENT (BRD) & PHÂN TÍCH TÁC NHÂN
**Tên dự án (tạm gọi):** Chronos Realm 2D *(Web MMORPG 2D phong cách Ninja School Online × Grim Dawn Build)*  
**Phiên bản:** 1.0  
**Ngày lập:** 2026-12-09  
**Vai trò soạn thảo:** Business Analyst (BA)  
**Trạng thái:** Draft — Chờ Sponsor/PO duyệt  

---

## 1. Tóm tắt điều hành (Executive Summary)

### 1.1. Cơ hội nghiệp vụ
Người chơi yêu thích dòng game nhập vai 2D màn hình ngang (Side-scrolling MMORPG như *Ninja School Online*, *MapleStory*) thường gặp hai rào cản lớn:
1. **Rào cản cài đặt:** Phải tải bộ cài nặng, cập nhật thủ công, khó chơi đa nền tảng giữa PC và di động.
2. **Lối xây dựng nhân vật cứng nhắc:** Đa số game 2D cũ chỉ cho nâng 1 bộ kỹ năng tuyến tính cố định theo class, nhanh gây nhàm chán ở giai đoạn cuối game (endgame).

Dự án xây dựng một **Web Game 2D MMORPG** chạy trực tiếp trên trình duyệt (không cần tải client), kết hợp lối chơi khám phá vùng đất – săn Boss kinh điển với **hệ thống phân bổ điểm kỹ năng đa nhánh chiều sâu** (lấy cảm hứng từ *Grim Dawn*), cho phép mỗi người chơi tạo ra phong cách chiến đấu riêng biệt trong 5 hệ phái cốt lõi (**Đấu sĩ, Pháp sư, Hiệp sĩ, Healer, Sát thủ**).

### 1.2. Giá trị kỳ vọng & Chỉ số thành công (Success Metrics)

| Mục tiêu nghiệp vụ (Objective) | Chỉ tiêu (Target - Giai đoạn MVP) | Cách đo lường (Measurement) |
| :--- | :--- | :--- |
| **Giảm ma sát tiếp cận người chơi mới** | Thời gian từ lúc bấm link đến lúc điều khiển nhân vật < 10 giây | Analytics Funnel (Landing → In-game) |
| **Tính đa dạng lối chơi (Build Diversity)** | Ít nhất 3 hướng build khả thi trên mỗi Class; ≥ 40% người chơi sử dụng tính năng tùy biến nhánh kỹ năng | Thống kê phân bố Skill Tree trong DB |
| **Giữ chân người chơi (Retention)** | D1 Retention ≥ 35%, D7 Retention ≥ 15% | Cohort Retention Report |
| **Tính công bằng & chống gian lận** | 100% logic chiến đấu, rơi đồ và trang bị được xác thực phía Server (Server-Authoritative) | Audit Log & Anti-cheat Alert Rate |
| **Tối ưu chi phí vận hành giai đoạn đầu** | Hạ tầng vận hành cho 100–200 CCU ≤ 500.000 VNĐ/tháng | Báo cáo chi phí VPS + Cloudflare |

---

## 2. Phạm vi dự án (Scope Definition)

### 2.1. Trong phạm vi (In-Scope — Giai đoạn 1 / MVP)
- **Hệ thống Tài khoản & Nhân vật:** Đăng ký, đăng nhập, tạo nhân vật chọn 1 trong 5 Class (*Đấu sĩ, Pháp sư, Hiệp sĩ, Healer, Sát thủ*).
- **Thế giới & Bản đồ 2D theo Cấp độ:** 5 Vùng đất phân tầng cấp độ (Lv.1 – Lv.60), cơ chế chia Khu (Channel/Zone) và **Hiệu ứng Suy Yếu Vượt Cấp** khi vào vùng cấp cao hơn.
- **Hệ thống Quái vật & Trùm Vùng:** Quái thường, Quái Tinh Anh (Elite) và Trùm Vùng (Zone Boss) có tạo hình, hành vi và chu kỳ hồi sinh riêng.
- **Hệ thống Vật phẩm & Rơi đồ:** 6 bậc hiếm (*Common → Uncommon → Rare → Epic → Legendary → Mythic*), khóa trang bị theo Class, độc quyền rơi đồ *Legendary/Mythic* từ Trùm Vùng với tỷ lệ cực thấp.
- **Hệ thống Phân bổ điểm kiểu Grim Dawn:** Điểm Tiềm năng (Attributes), Thanh Tinh Thông (Mastery Bar), Cây kỹ năng đa nhánh kèm Node biến đổi (Modifiers/Transmuters) và cơ chế Tẩy điểm (Respec).
- **Tương tác Multiplayer cơ bản:** Nhìn thấy người chơi khác di chuyển/đánh quái real-time trong cùng Khu, Chat khu vực/Thế giới, Lập Tổ đội (Party tối đa 5 người) để săn Boss.
- **Cổng Quản trị (Admin Panel):** Quản lý cấu hình Vùng/Quái/Boss/Vật phẩm/Drop Table, quản lý tài khoản người chơi, theo dõi log rơi đồ hiếm & chống gian lận.

### 2.2. Ngoài phạm vi Giai đoạn 1 (Out-of-Scope — Để dành Phase 2)
- Hệ thống nạp tiền thật (Payment Gateway) & Cửa hàng tiền mặt.
- Chợ giao dịch tự do giữa người chơi (Auction House / Trading) — *tránh rủi ro lạm phát/clone ở MVP*.
- Chiến trường PvP quy mô lớn / Bang hội (Guild War).
- Ứng dụng Mobile Native riêng trên App Store / Google Play (MVP chơi qua Web PC & Mobile Browser).

---

## 3. Phân tích Tác nhân Hệ thống & Các bên liên quan (Actors & Stakeholders)

Theo yêu cầu nghiệp vụ, hệ thống xoay quanh **3 Tác nhân (System Actors)** cốt lõi:

```mermaid
flowchart LR
    P["<b>1. Người dùng (Player)</b><br>Chơi game trên Web"] <-->|"WebSocket / REST API"| GS["<b>3. Hệ thống Game (Game System)</b><br>Server-Authoritative Engine"]
    A["<b>2. Quản trị viên (Admin / GM)</b><br>Admin CMS Web"] <-->|"Admin API (RBAC)"| GS
```

### 3.1. Chi tiết vai trò 3 Tác nhân

| Tác nhân (Actor) | Bản chất | Trách nhiệm & Quyền hạn chính | Tương tác chính |
| :--- | :--- | :--- | :--- |
| **Người dùng (Player / User)** | Tác nhân con người (End-User) | - Tạo tài khoản, tạo/chọn nhân vật (5 Class).<br>- Di chuyển, chiến đấu, săn quái/Boss qua các Vùng đất.<br>- Phân bổ & tẩy điểm Tiềm năng/Kỹ năng.<br>- Nhặt, quản lý túi đồ, mặc/tháo trang bị đúng Class.<br>- Lập Party, chat, báo cáo lỗi/gian lận. | Trình duyệt Web (Nuxt.js + Canvas 2D) |
| **Quản trị viên (Admin / GM)** | Tác nhân con người (Internal Operator) | - Cấu hình thông số game (Vùng, Quái, Boss, Vật phẩm, Bảng Drop Rate, Cân bằng Skill).<br>- Quản lý người chơi (Tra cứu túi đồ, Khóa/Mở tài khoản vi phạm, Hỗ trợ sự cố).<br>- Giám sát Audit Log (nhất là lịch sử rơi đồ *Legendary/Mythic*).<br>- Điều khiển bảo trì server, phát thông báo toàn hệ thống. | Trang Quản trị Admin Panel (bảo mật RBAC + 2FA) |
| **Hệ thống Game (Game System)** | Tác nhân tự động (Server Engine) | - **Xác thực mọi hành động (Server-Authoritative):** Chống hack tốc độ, hack sát thương, hack đồ.<br>- Tính toán sát thương, hồi máu, Aggro quái và **Hiệu ứng Suy Yếu Vượt Cấp**.<br>- Điều phối vòng đời Quái/Boss (Spawn/Respawn Timer) và phân Khu (Zone/Channel).<br>- Chạy thuật toán quay số rơi đồ (RNG Loot Engine) & phát thông báo toàn server khi có đồ *Legendary/Mythic*.<br>- Lưu định kỳ dữ liệu nhân vật (Auto-save) & ghi nhận bất thường (Anti-cheat). | Chạy liên tục 24/7 trên Backend (Kotlin + Redis + PostgreSQL) |

### 3.2. Ma trận RACI cho quá trình phát triển & vận hành

| Hoạt động | Product Owner / Sponsor | Business Analyst | Dev / Tech Team | Admin / GM (Vận hành) | Người chơi (Player) |
| :--- | :---: | :---: | :---: | :---: | :---: |
| Chốt luật chơi & cân bằng Class/Drop | **A** | **R** | **C** | **C** | **I** |
| Thiết kế & phát triển Game/Server | **I** | **C** | **R / A** | **I** | **I** |
| Kiểm thử chấp nhận (UAT) | **A** | **R** | **C** | **R** | **C** (Beta Tester) |
| Cấu hình Drop Rate & Sự kiện | **A** | **C** | **I** | **R** | **I** |
| Xử lý vi phạm / Anti-cheat | **I** | **I** | **C** | **R / A** | **I** |

*(R = Responsible, A = Accountable, C = Consulted, I = Informed)*

---

## 4. Yêu cầu Phi chức năng (Non-Functional Requirements — NFR)

| Mã NFR | Danh mục | Yêu cầu đo lường được |
| :--- | :--- | :--- |
| **NFR-01** | **Hiệu năng Real-time** | Độ trễ đồng bộ hành động (di chuyển/tung skill) qua WebSocket ≤ 100ms tại khu vực Việt Nam; Server tick rate ổn định 20 ticks/giây; Client render ổn định ≥ 60 FPS trên PC và ≥ 30 FPS trên Mobile Web. |
| **NFR-02** | **Bảo mật & Chống gian lận** | 100% tính toán sát thương, kiểm tra điều kiện Class trang bị, tính hiệu ứng suy yếu và quay số rơi đồ phải thực thi tại Server. Mật khẩu băm bằng Argon2/BCrypt; giao tiếp bắt buộc HTTPS/WSS. |
| **NFR-03** | **Toàn vẹn dữ liệu** | Mọi giao dịch thay đổi vật phẩm hiếm (*Epic/Legendary/Mythic*) phải ghi xuống PostgreSQL ngay lập tức theo cơ chế ACID Transaction + Audit Log để chống nhân bản vật phẩm (Dupe). |
| **NFR-04** | **Khả năng chịu tải** | Giai đoạn MVP hỗ trợ tối thiểu **200 CCU** (người chơi đồng thời) trên 1 VPS 2vCPU/4GB RAM nhờ cơ chế chia Khu (tối đa 25 người/Khu) và cache tài nguyên tĩnh 100% trên Cloudflare. |
| **NFR-05** | **Khả năng bảo trì (Config-driven)** | Các thông số cân bằng (tỷ lệ drop, máu Boss, hệ số suy yếu, chỉ số skill) được quản lý qua dữ liệu cấu hình (Database/Admin CMS), Admin có thể điều chỉnh mà không cần sửa code lại từ đầu. |

---

## 5. Giả định, Ràng buộc & Quản lý Rủi ro (Constraints & Risks)

### 5.1. Ràng buộc kỹ thuật & nguồn lực
- **Nền tảng:** Web Browser (PC & Mobile), sử dụng stack **Nuxt.js + Canvas 2D (Phaser/PixiJS)** và **Kotlin Backend + PostgreSQL + Redis**.
- **Chi phí:** Tối ưu hạ tầng ở mức tối thiểu (Cloudflare Pages/R2 Free + VPS giá rẻ).

### 5.2. Bảng Phân tích Rủi ro Nghiệp vụ

| Mã | Rủi ro | Xác suất | Tác động | Biện pháp giảm thiểu |
| :--- | :--- | :---: | :---: | :--- |
| **R-01** | **Mất cân bằng giữa 5 Class** (ví dụ: Đấu sĩ/Sát thủ quá mạnh khiến không ai chơi Tank/Healer) | Cao | Cao | Thiết kế Trùm Vùng có cơ chế sát thương lớn bắt buộc cần Hiệp sĩ (Taunt/Tank) và Healer hồi máu; Admin có công cụ cân bằng hệ số skill nhanh. |
| **R-02** | **Người chơi nản vì tỷ lệ rơi đồ Mythic quá thấp** | Trung bình | Cao | Kết hợp cơ chế **Pity nhẹ** hoặc **Mảnh ghép Boss (Boss Token)** ở giai đoạn sau, đồng thời đảm bảo đồ *Rare/Epic* vẫn đủ sức vượt nội dung chính. |
| **R-03** | **Gian lận phía trình duyệt (F12, Hack Speed, Auto-click)** | Cao | Rất cao | Áp dụng 100% Server-Authoritative, kiểm tra giới hạn tốc độ di chuyển/hồi chiêu (Cooldown Validation) và Rate Limit trên WebSocket. |
| **R-04** | **Người chơi cấp thấp cố sang vùng cấp cao "ké" (leech) Boss để kiếm đồ Mythic** | Cao | Trung bình | Áp dụng **Hiệu ứng Suy Yếu Vượt Cấp** (giảm mạnh sát thương & tăng sát thương nhận vào) + Điều kiện nhận loot Boss (phải đạt ngưỡng đóng góp tối thiểu hoặc sống sót trong phạm vi chiến đấu). |
| **R-05** | **Mất dữ liệu nhân vật khi server tắt đột ngột** | Thấp | Cao | Auto-save định kỳ mỗi 30 giây + lưu tức thì (Write-through) khi lên cấp, nhặt đồ Epic+, hoặc đăng xuất. |
