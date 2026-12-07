# HideInstants 1.0.1

Tweak ẩn chồng ảnh **Instants** nổi ở góc phải màn hình danh sách chat Messenger — tính năng Meta mới đẩy sang Messenger (11–12/2026), trong app không tắt được.

- Package: `com.anhdang.hideinstants`
- Chỉ chạy trong Messenger (`com.facebook.Messenger`, đã kiểm chứng qua Apple iTunes Lookup API ngày 2026-12-07, bản Messenger 589.0.0)
- Chỉ ẩn view hiển thị, không đụng dữ liệu chat, không chặn mạng

## Cách hoạt động (bản 1.0.1 — hook đúng class)

Log máy thật của 1.0.0 (2026-12-07) đã bắt được tên class thật: `MSGQuicksnapCornerPeek.MSGQuicksnapCornerPeekView`. Bản 1.0.1 hook thẳng vào class đó bằng runtime (chặn `setHidden:` khi Messenger định hiện nó + ẩn ngay ở `didMoveToWindow`) nên chồng ảnh bị ẩn ngay từ lúc sinh ra, hết delay 1–2 giây của vòng quét. Vòng quét 3 tầng bên dưới giữ lại làm dự phòng, thêm 2 lớp bảo vệ rút từ log 1.0.0: không ẩn `UIControl` / view nằm trong `UIControl` (nút 46×46 bị chế độ mạnh 1.0.0 ẩn nhầm), và ứng viên phải nằm gọn trong màn hình theo chiều dọc.

## Cách hoạt động (bản 1.0.0 — vừa ẩn vừa soi)

Chưa có log máy thật nên chưa biết tên class thật của chồng ảnh. Tweak quét cây view của Messenger mỗi 1,2 giây và ẩn theo 3 tầng bằng chứng:

- **Tầng A:** tên class / nhãn trợ năng chứa `instant` → ẩn cả cụm view cha gần nhất còn nhỏ gọn.
- **Tầng B:** view nhỏ (20–150pt) ở nửa dưới màn hình, mép phải bị cắt khỏi màn hình hoặc sát mép phải, bên trong có ảnh → ẩn.
- **Tầng C:** view nhỏ có ảnh ở góc phải dưới nhưng chưa khớp hẳn → chỉ ghi log tên class; bật **Chế độ mạnh** trong Cài đặt thì ẩn luôn tầng này.

Mỗi lần ẩn đều ghi log tên class thật (Cài đặt → HideInstants → Xem nhật ký) để bản sau chốt cứng theo class.

## Cài đặt

Cài đặt → HideInstants:

- **Bật HideInstants** (mặc định bật) — đổi là ăn ngay, tắt là các view đã ẩn hiện lại.
- **Chế độ mạnh** (mặc định tắt) — ẩn cả ứng viên tầng C.
- **Ghi nhật ký gỡ lỗi** (mặc định bật) + Xem / Chia sẻ / Xoá nhật ký.
- Respring.

## Build

Repo GitHub do Muse tự vận hành: `solmediaquocanh52-del/HideInstants` (đẩy cây, build Actions, mổ .deb rồi giao file cài). Workflow build 3 bản rootful / rootless / roothide trên `macos-latest`, có cài `ldid` trước khi build; file workflow rời của bản này là `build-hideinstants-1.0.1.yml`.

## Trạng thái

1.0.0: build xanh 3 bản (run 47791583907), .deb rootless đã mổ kiểm chứng và giao 2026-12-07. Log máy thật cùng ngày: ẩn đúng class Quicksnap ở mọi phiên nhưng delay 1–2 giây; chế độ mạnh có ẩn nhầm 1 nút UIControl.
1.0.1: hook đúng class + 2 lớp bảo vệ như trên; chờ build + test máy thật (mở Messenger xem còn ló không; log phải có dòng "da hook class").
