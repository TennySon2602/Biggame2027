---
name: dev-to-uat
description: >-
  Quy trình tự động khép kín DEV -> BUILD -> TEST -> UAT DEPLOY cho dự án Chronos Realm 2D
  (Kotlin Backend + Godot 4 Web Client + Nuxt.js Portal). Kích hoạt khi người dùng yêu cầu
  phát triển tính năng mới, sửa lỗi, cân bằng game hoặc triển khai lên môi trường UAT để duyệt.
---

# Quy trình Tự động: DEV → BUILD → TEST → UAT DEPLOY

Khi người dùng gọi `/dev-to-uat <yêu cầu>` hoặc yêu cầu làm tính năng và đưa lên UAT, thực hiện nghiêm ngặt **5 giai đoạn** sau theo đúng thứ tự:

---

## Giai đoạn 0: Lập kế hoạch & Cổng Duyệt 1 (Plan Gate)
1. Đọc tài liệu nghiệp vụ liên quan trong `docs/` (`01` đến `07`) và `AGENTS.md`.
2. Nếu đây là tính năng mới/thay đổi lớn (và người dùng không nói "tự chạy luôn không cần hỏi"), tạo một **Plan Artifact** (`RequestFeedback: true`) tóm tắt:
   - Các file sẽ tạo/sửa ở `game-server/`, `game-client/`, `web-portal/`.
   - Các test case tương ứng với Acceptance Criteria.
   - Chờ người dùng bấm **Proceed** (Duyệt).

## Giai đoạn 1: DEV (Phát triển mã nguồn & Viết Test)
1. Thực thi thay đổi tại `game-server/` (Kotlin), `game-client/` (Godot 4 GDScript) và/hoặc `web-portal/` (Nuxt.js).
2. **Bắt buộc tuân thủ Figma-Ready:** Mọi logic Frontend đặt trong `web-portal/composables/`, giữ trang UI (`pages/`) sạch và tối giản.
3. Viết hoặc cập nhật Unit Test kiểm chứng đúng luật nghiệp vụ (ví dụ: khóa Class, suy yếu vượt cấp, Boss-only loot).

## Giai đoạn 2: BUILD (Biên dịch toàn bộ Monorepo)
1. Chạy script chuẩn:
   `powershell -ExecutionPolicy Bypass -File .\.agents\skills\dev-to-uat\scripts\build.ps1`
2. Script sẽ tự động:
   - Biên dịch Kotlin Backend (`mvn package -DskipTests`).
   - Xuất Godot 4 Web Export (nếu có `godot` CLI trên máy) vào `web-portal/public/game/`, hoặc xác nhận bản Web Client dự phòng hợp lệ.
   - Build Nuxt.js Portal (`npm run build`).
3. **Vòng lặp tự sửa lỗi (Self-healing):** Nếu lệnh Build trả về exit code ≠ 0, đọc lỗi biên dịch → sửa code → chạy lại `build.ps1` (tối đa 3 vòng).

## Giai đoạn 3: TEST (Cổng Kiểm thử Bắt buộc)
1. Chạy script kiểm thử:
   `powershell -ExecutionPolicy Bypass -File .\.agents\skills\dev-to-uat\scripts\test.ps1`
2. Script chạy toàn bộ Unit Test Kotlin (`mvn test`), Test Nuxt.js (`npm run test`), và kiểm tra tồn tại bundle `web-portal/public/game/index.html`.
3. **Cấm vượt rào:** Nếu bất kỳ test nào Fail, **TUYỆT ĐỐI KHÔNG chạy bước UAT Deploy**. Quay lại Giai đoạn 1 sửa code và chạy lại đến khi Pass 100%.

## Giai đoạn 4: UAT DEPLOY & Cổng Duyệt 2 (UAT Sign-off)
1. Chạy script triển khai UAT:
   `powershell -ExecutionPolicy Bypass -File .\.agents\skills\dev-to-uat\scripts\deploy_uat.ps1`
2. Script sẽ tự động khởi động môi trường UAT (ưu tiên Docker Compose `docker-compose.uat.yml` nếu Docker sẵn sàng, hoặc tự động khởi chạy UAT Local Mode cho Kotlin + Nuxt) và xác thực Health Check (`http://localhost:8081/health` và `http://localhost:3001`).
3. Trình bày **Báo cáo UAT ngắn gọn** cho người dùng gồm:
   - Đường link truy cập UAT (`http://localhost:3001` — Trang chủ + Nút "CHƠI NGAY" mở khung game).
   - Tóm tắt kết quả Build & số lượng Test đã Pass.
   - Checklist 3–5 thao tác cụ thể để người dùng bấm kiểm thử.
4. **DỪNG LẠI CHỜ DUYỆT:** Không tự ý merge vào `main` hay đẩy Production cho đến khi người dùng xác nhận "Duyệt / OK".
