# 04. PRODUCT BACKLOG — USER STORIES & ACCEPTANCE CRITERIA
**Dự án:** Chronos Realm 2D (Web MMORPG 2D)  
**Phiên bản:** 1.0 | **Chuẩn áp dụng:** Agile INVEST + Gherkin (`Given / When / Then`)  

---

## Tổng quan Epics

| Epic ID | Tên Epic | Đối tượng chính | Độ ưu tiên |
| :--- | :--- | :--- | :---: |
| **EP-01** | Tài khoản, Nhân vật & 5 Hệ phái (Classes) | Người chơi | Must Have |
| **EP-02** | Hệ thống Phân bổ Điểm & Cây Kỹ năng kiểu Grim Dawn | Người chơi, Hệ thống Game | Must Have |
| **EP-03** | Thế giới 2D, Vùng đất, Quái/Boss & Suy yếu Vượt cấp | Người chơi, Hệ thống Game | Must Have |
| **EP-04** | Hệ thống Vật phẩm (Common → Mythic), Khóa Class & Loot | Người chơi, Hệ thống Game | Must Have |
| **EP-05** | Cổng Quản trị (Admin Panel), Cân bằng & Anti-Cheat | Quản trị viên, Hệ thống Game | Must Have |

---

## EPIC 01: Tài khoản, Nhân vật & 5 Hệ phái

### US-101: Tạo nhân vật và chọn 1 trong 5 Class
- **User Story:**  
  *Là một **Người chơi**, tôi muốn tạo nhân vật mới và chọn 1 trong 5 hệ phái (Đấu sĩ, Pháp sư, Hiệp sĩ, Healer, Sát thủ), để tôi có thể bắt đầu trải nghiệm vai trò chiến đấu mình yêu thích.*
- **Ưu tiên:** Must Have | **Ước lượng:** 5 SP
- **Acceptance Criteria:**
  1. **Given** người chơi đã đăng nhập và có ít hơn 5 nhân vật, **When** người chơi nhập tên hợp lệ (3–16 ký tự, không trùng lặp) và chọn 1 trong 5 Class (`FIGHTER`, `MAGE`, `KNIGHT`, `HEALER`, `ASSASSIN`), **Then** hệ thống tạo nhân vật cấp 1 với bộ chỉ số nền và trang bị khởi đầu (*Common*) đúng của Class đó, đồng thời đặt nhân vật tại `Z1 - Rừng Nguyên Sinh`.
  2. **Given** người chơi đã có đủ 5 nhân vật trong tài khoản, **When** người chơi bấm "Tạo nhân vật mới", **Then** hệ thống vô hiệu hóa nút tạo và hiển thị thông báo *"Đã đạt giới hạn tối đa 5 nhân vật/tài khoản"*.
  3. **Given** nhân vật đã được tạo thành công, **When** người chơi vào màn hình thông tin nhân vật, **Then** hệ thống không cung cấp tính năng đổi Class.

---

## EPIC 02: Hệ thống Phân bổ Điểm & Cây Kỹ năng kiểu Grim Dawn

### US-201: Tự do phân bổ Điểm Tiềm năng (Attribute Points)
- **User Story:**  
  *Là một **Người chơi**, tôi muốn tự do cộng điểm Tiềm năng vào 4 chỉ số STR/INT/VIT/AGI mỗi khi lên cấp, để tôi tùy chỉnh hướng phát triển nhân vật theo phong cách riêng.*
- **Ưu tiên:** Must Have | **Ước lượng:** 5 SP
- **Acceptance Criteria:**
  1. **Given** nhân vật vừa tăng từ cấp $N$ lên cấp $N+1$, **When** hệ thống xử lý sự kiện lên cấp, **Then** nhân vật nhận thêm đúng `+3` điểm Tiềm năng chưa dùng (`unspent_attr_points`).
  2. **Given** nhân vật có `unspent_attr_points >= 3`, **When** người chơi phân bổ 2 điểm vào `VIT`, 1 điểm vào `INT` và bấm "Xác nhận", **Then** Server kiểm tra hợp lệ, trừ 3 điểm chưa dùng và cập nhật ngay HP, MP, Phòng thủ, Sát thương phép mới.
  3. **Given** người chơi gửi gói tin giả mạo cộng nhiều hơn số điểm hiện có, **When** Server xác thực, **Then** Server từ chối request, giữ nguyên dữ liệu DB và ghi nhận cảnh báo bất thường.

### US-202: Đầu tư Thanh Tinh Thông (Mastery Bar) & Nâng cấp Kỹ năng / Transmuter
- **User Story:**  
  *Là một **Người chơi**, tôi muốn đầu tư điểm Kỹ năng vào Thanh Mastery để mở khóa các tầng chiêu thức và chọn các nhánh bổ trợ (Modifier/Transmuter), để tôi xây dựng lối chơi độc đáo (ví dụ Healer chiến đấu hoặc Hiệp sĩ phản sát thương).*
- **Ưu tiên:** Must Have | **Ước lượng:** 8 SP
- **Acceptance Criteria:**
  1. **Given** nhân vật đang có Mastery = 9 điểm, **When** người chơi bấm cộng vào kỹ năng Tầng 2 (yêu cầu Mastery ≥ 10), **Then** giao diện khóa node đó và Server từ chối nếu nhận request.
  2. **Given** nhân vật nâng Mastery từ 9 lên 10 điểm, **When** người chơi xác nhận, **Then** các kỹ năng Tầng 2 được mở khóa VÀ nhân vật nhận thêm chỉ số nền tương ứng với 1 điểm Mastery của Class.
  3. **Given** nhân vật đã học kỹ năng cha `Cầu Lửa` ≥ cấp 1 và chọn node Transmuter `Chuyển Hóa Băng`, **When** nhân vật tung chiêu `Cầu Lửa`, **Then** Server tính sát thương theo hệ Băng và áp dụng hiệu ứng làm chậm/đóng băng thay vì thiêu đốt.
  4. **Given** nhân vật đạt Mastery 50 và đang kích hoạt 1 kỹ năng Độc tôn (Exclusive Skill A), **When** người chơi kích hoạt kỹ năng Độc tôn B, **Then** hệ thống tự động tắt Exclusive Skill A (đảm bảo chỉ có tối đa 1 Exclusive Skill hoạt động cùng lúc).

### US-203: Tẩy điểm Kỹ năng / Tiềm năng (Respec)
- **User Story:**  
  *Là một **Người chơi**, tôi muốn rút lại các điểm kỹ năng đã cộng tại NPC hoặc bằng Cuộn Tẩy Điểm, để tôi có thể thử nghiệm lối build mới mà không phải tạo lại nhân vật.*
- **Ưu tiên:** Should Have | **Ước lượng:** 5 SP
- **Acceptance Criteria:**
  1. **Given** người chơi đủ Vàng và đứng cạnh NPC *Học Giả Tẩy Tủy*, **When** người chơi bấm rút 1 điểm khỏi một kỹ năng đang ở cấp ≥ 1, **Then** hệ thống trừ Vàng, giảm cấp kỹ năng đi 1 và cộng lại `+1` vào `unspent_skill_points`.
  2. **Given** nhân vật đang có kỹ năng Tầng 2 (yêu cầu Mastery ≥ 10) ở cấp 3, **When** người chơi cố rút điểm Thanh Mastery từ 10 xuống 9, **Then** hệ thống chặn thao tác và báo *"Cần rút hết điểm kỹ năng Tầng 2 trở lên trước khi giảm Mastery"*.

---

## EPIC 03: Vùng Đất, Quái/Boss & Hiệu Ứng Suy Yếu Vượt Cấp

### US-301: Di chuyển qua Vùng đất cấp cao hơn & Dính Hiệu ứng Suy Yếu
- **User Story:**  
  *Là một **Người chơi**, tôi muốn được quyền bước vào các vùng đất có cấp độ cao hơn cấp hiện tại của mình để khám phá thử thách, nhưng hiểu rõ mình sẽ bị suy yếu tương xứng với độ chênh lệch cấp.*
- **Ưu tiên:** Must Have | **Ước lượng:** 8 SP
- **Acceptance Criteria:**
  1. **Given** nhân vật đang ở Lv.15 và chọn cổng vào vùng `Z3 - Hẻm Núi Dung Nham` (`min_level = 26`, $\Delta = 11$), **When** người chơi kích hoạt cổng dịch chuyển, **Then** hệ thống hiển thị hộp thoại cảnh báo đỏ nêu rõ mức suy yếu (`-85% Sát thương/Hồi máu`, `+200% Sát thương phải nhận`, `+60% Miss`).
  2. **Given** người chơi bấm "Xác nhận vào" và đánh quái trong `Z3`, **When** Server tính toán sát thương, **Then** sát thương gây ra chỉ còn đúng `15%` giá trị bình thường (và tỷ lệ đánh trượt tăng thêm `60%`), sát thương quái đánh lên nhân vật được nhân `3.0x`.
  3. **Given** nhân vật đang dính *Áp Lực Vùng Đất* tại `Z2` (`min_level = 13`) khi ở Lv.12 ($\Delta = 1$), **When** nhân vật đánh quái và tăng lên Lv.13 ngay trong vùng, **Then** Server lập tức gỡ bỏ hiệu ứng *Áp Lực Vùng Đất* và cập nhật UI mất biểu tượng cảnh báo.

### US-302: Hệ thống tự động Sinh quái, Hồi sinh Trùm Vùng & Phân Khu
- **User Story:**  
  *Là **Hệ thống Game**, tôi cần tự động chia Khu (tối đa 25 người/Khu) và quản lý vòng đời hồi sinh Quái thường, Tinh Anh và Trùm Vùng, để đảm bảo server mượt mà và người chơi luôn có nội dung săn Boss.*
- **Ưu tiên:** Must Have | **Ước lượng:** 8 SP
- **Acceptance Criteria:**
  1. **Given** Khu 1 của vùng `Z1` đã có đủ 25 người chơi, **When** người chơi thứ 26 bước vào `Z1`, **Then** hệ thống tự động đưa người chơi thứ 26 vào Khu 2 (khởi tạo Khu 2 nếu chưa tồn tại).
  2. **Given** Trùm Vùng `Mộc Tinh Cổ Thụ` (`respawn = 30 phút`) vừa bị tiêu diệt lúc 14:00:00, **When** đồng hồ server điểm 14:25:00, **Then** hệ thống phát thông báo trong Khu *"Mộc Tinh Cổ Thụ sẽ xuất hiện sau 5 phút!"*, và đúng 14:30:00 Boss được sinh ra đầy 100% máu tại tọa độ quy định.

---

## EPIC 04: Vật Phẩm (Common → Mythic), Khóa Class & Rơi Đồ Boss

### US-401: Khóa Trang bị theo đúng Class
- **User Story:**  
  *Là một **Người chơi**, tôi muốn hệ thống chỉ cho phép mặc các trang bị thuộc đúng Class của nhân vật và cho phép cất đồ Class khác vào Kho chung, để giữ rõ bản sắc từng Class.*
- **Ưu tiên:** Must Have | **Ước lượng:** 5 SP
- **Acceptance Criteria:**
  1. **Given** nhân vật thuộc Class `MAGE` đang sở hữu vũ khí `Đại Đao Hỏa Long` (`required_class = FIGHTER`), **When** người chơi mở túi đồ xem vật phẩm, **Then** UI hiển thị dòng chữ đỏ *"Chỉ dành cho: Đấu Sĩ"* và vô hiệu hóa nút "Trang bị".
  2. **Given** người chơi cố gửi API trực tiếp `EQUIP_ITEM` với vật phẩm của Class khác, **When** Server kiểm tra, **Then** Server từ chối và trả mã lỗi `ERR_CLASS_RESTRICTED`.
  3. **Given** nhân vật thuộc Class `MAGE` mặc trang bị `Trượng Băng Vương` (`required_class = MAGE`, `required_level <= player_level`), **When** người chơi bấm "Trang bị", **Then** Server xác nhận thành công, cộng toàn bộ chỉ số + hiệu ứng `+Skill` và cập nhật hình ảnh vũ khí trên nhân vật 2D.

### US-402: Độc quyền rơi đồ Legendary & Mythic từ Trùm Vùng
- **User Story:**  
  *Là **Hệ thống Game**, tôi cần đảm bảo trang bị Legendary và Mythic chỉ có thể rơi từ Trùm Vùng với tỷ lệ cực thấp và ghi nhận đầy đủ công sức của Tank/Healer/DPS, để duy trì giá trị lâu dài của đồ đỉnh cao.*
- **Ưu tiên:** Must Have | **Ước lượng:** 8 SP
- **Acceptance Criteria:**
  1. **Given** người chơi hạ gục bất kỳ Quái thường hoặc Quái Tinh Anh nào, **When** RNG Loot Engine quay thưởng, **Then** xác suất rơi đồ `LEGENDARY` và `MYTHIC` luôn tuyệt đối bằng `0%`.
  2. **Given** một Party gồm 1 Hiệp sĩ (gánh 40% sát thương), 1 Healer (hồi 30% tổng máu Party), 3 DPS/Sát thủ hạ gục Trùm Vùng, **When** Boss chết, **Then** cả 5 thành viên đều đạt ngưỡng đóng góp (≥ 3%) và mỗi người nhận 1 lượt quay thưởng cá nhân độc lập.
  3. **Given** một người chơi quay trúng trang bị bậc `MYTHIC` từ Trùm Vùng, **When** giao dịch lưu vật phẩm thành công vào PostgreSQL, **Then** hệ thống đồng thời ghi 1 bản ghi vào `loot_audit_logs` và phát thông báo toàn Server; nếu túi đồ người chơi đầy, vật phẩm được chuyển an toàn vào Hòm thư (Mailbox).

---

## EPIC 05: Quản Trị Hệ Thống (Admin Panel) & Chống Gian Lận

### US-501: Admin Cấu hình Vùng, Quái, Vật phẩm & Ràng buộc Drop Table
- **User Story:**  
  *Là một **Quản trị viên (Admin)**, tôi muốn tạo và tinh chỉnh thông số Vùng đất, Quái vật, Trùm Vùng, Vật phẩm và Bảng Drop Rate qua giao diện web mà không cần sửa code, để vận hành và cân bằng game linh hoạt.*
- **Ưu tiên:** Must Have | **Ước lượng:** 8 SP
- **Acceptance Criteria:**
  1. **Given** Admin đăng nhập Admin Panel với quyền `GAME_MASTER` trở lên, **When** Admin cố gắng thêm vật phẩm bậc `LEGENDARY` hoặc `MYTHIC` vào Drop Table của một quái có `is_boss = false`, **Then** hệ thống chặn lưu và hiển thị lỗi nghiệp vụ *"Vật phẩm Legendary/Mythic chỉ được phép cấu hình cho Trùm Vùng"*.
  2. **Given** Admin chỉnh sửa tỷ lệ drop của Trùm Vùng hợp lệ (tổng xác suất = 100%) và bấm "Áp dụng", **Then** hệ thống lưu cấu hình mới, ghi `admin_audit_logs` và tự động cập nhật cache trên Game Server trong vòng ≤ 5 giây.

### US-502: Giám sát Audit Log Đồ Hiếm & Xử lý Tài khoản Gian lận
- **User Story:**  
  *Là một **Quản trị viên (Admin)**, tôi muốn theo dõi lịch sử rơi đồ Legendary/Mythic cùng các cảnh báo Anti-cheat và có thể khóa tài khoản vi phạm, để bảo vệ tính công bằng của game.*
- **Ưu tiên:** Must Have | **Ước lượng:** 5 SP
- **Acceptance Criteria:**
  1. **Given** Game System phát hiện một nhân vật gửi lệnh tung kỹ năng nhanh hơn cooldown cho phép quá 5 lần liên tiếp, **When** sự kiện xảy ra, **Then** Hệ thống tự động hủy các gói tin gian lận và tạo 1 cảnh báo trong bảng `anticheat_alerts` trên Admin Dashboard.
  2. **Given** Admin kiểm tra bằng chứng và bấm "Khóa tài khoản (Ban)" kèm lý do bắt buộc, **When** Admin xác nhận, **Then** tài khoản đó bị ngắt kết nối WebSocket ngay lập tức, không thể đăng nhập lại trong thời hạn khóa, và hành động được lưu vào `admin_audit_logs`.
