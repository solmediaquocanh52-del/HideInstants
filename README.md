# HideInstants 1.0.0

Tweak ẩn chồng ảnh **Instants** nổi ở góc phải màn hình danh sách chat Messenger — tính năng Meta mới đẩy sang Messenger (11–12/2026), trong app không tắt được.

- Package: `com.anhdang.hideinstants`
- Chỉ chạy trong Messenger (`com.facebook.Messenger`, đã kiểm chứng qua Apple iTunes Lookup API ngày 2026-12-07, bản Messenger 589.0.0)
- Chỉ ẩn view hiển thị, không đụng dữ liệu chat, không chặn mạng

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

Đẩy trọn cây lên GitHub (commit mới), file workflow `build-hideinstants-1.0.0.yml` đính kèm riêng phải nằm ở `.github/workflows/build.yml`. Workflow build 3 bản rootful / rootless / roothide trên `macos-latest`, có cài `ldid` trước khi build.

## Trạng thái

1.0.0: đã rà tĩnh toàn cây (API deprecated, nullability, thứ tự khai báo, khoá prefs khớp Root.plist, entry PreferenceLoader 2 lớp). **Chưa build thật, chưa test máy thật** — chờ anh Quoc cài bản rootless, mở Messenger và gửi nhật ký.
