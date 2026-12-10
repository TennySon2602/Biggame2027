# Chronos Realm 2D — Project Agent Rules (AGENTS.md)

## 1. Kiến trúc Monorepo & Nguồn chân lý (Single Source of Truth)
- Mọi tính năng mới **BẮT BUỘC** phải đối chiếu trước với bộ tài liệu BA trong `docs/` (`01_BRD_Actors_Scope.md` đến `07_Item_Sets_And_Visual_Models.md`).
- Cấu trúc dự án gồm 3 phần:
  1. `game-server/` — **Kotlin (Ktor + Maven)**: Server-Authoritative Backend (REST API + WebSockets).
  2. `web-portal/` — **Nuxt.js (Vue 3 + TypeScript)**: Trang chủ, Tin tức, Sự kiện, Admin CMS & Khung nhúng chơi game (kiểu Game24h).
  3. `game-client/` — **Godot 4.3+ (GDScript)**: Client 2D Web Export (`Compatibility` + Single-threaded WebGL2) xuất vào `web-portal/public/game/`.

## 2. Quy tắc Tách biệt Giao diện (Figma-Ready Rule)
- Trong `web-portal/`, **TUYỆT ĐỐI KHÔNG trộn lẫn logic gọi API / quản lý trạng thái vào thẳng UI template**.
- Mọi logic nghiệp vụ (đăng nhập, tải tin tức/sự kiện, mở/đóng/phóng to khung game, giao tiếp `postMessage` với Godot) phải đóng gói gọn trong `web-portal/composables/` (`useAuth.ts`, `usePortalData.ts`, `useGameWindow.ts`) để chủ dự án có thể thay toàn bộ HTML/CSS từ **Figma** vào `pages/` và `components/` mà không ảnh hưởng chức năng.

## 3. Luật Nghiệp vụ Bất biến (Game Rules Guardrails)
- **5 Class cố định:** `FIGHTER`, `MAGE`, `KNIGHT`, `HEALER`, `ASSASSIN`. Không đổi Class sau khi tạo; tối đa 5 nhân vật/tài khoản.
- **Server-Authoritative 100%:** Toàn bộ tính toán sát thương, hiệu ứng **Suy Yếu Vượt Cấp (`Δ = zone_min_level - player_level`)**, kiểm tra **Khóa Class (`required_class`)** và quay thưởng **Legendary/Mythic** phải thực hiện tại `game-server/`.
- **Độc quyền Đồ Trùm Vùng:** `LEGENDARY` và `MYTHIC` chỉ được phép rơi từ `ZONE_BOSS`.

## 4. Quy tắc Quy trình Dev → Build → Test → UAT Deploy
- Không bao giờ bỏ qua bước `test.ps1`. Nếu Test Fail, phải sửa code đến khi Pass 100% trước khi triển khai UAT.
- Sau khi triển khai UAT thành công, **BẮT BUỘC DỪNG LẠI** báo cáo link UAT + kết quả Test và chờ người dùng duyệt. Tuyệt đối không tự ý merge vào `main` hoặc deploy Production khi chưa có xác nhận rõ ràng.
