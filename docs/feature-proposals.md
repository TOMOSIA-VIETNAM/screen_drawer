# Đề xuất tính năng mới cho Screen Draw

Ngày: 2026-11-26

Bổ sung cho `feature-review.md`. Danh sách xếp theo giá trị/công sức, bám kiến trúc hiện có (`Renderable`, `Screenshotter`, `ScreenRecorder`, hotkey toàn cục). Mọi chuỗi giao diện mới cần đủ 4 ngôn ngữ (en, vi, ja, zh-Hans).

## Ưu tiên cao (rẻ, giá trị lớn)

1. **Bút dạ quang (highlighter)** — đã triển khai (phím `H`).
   - Công cụ Line hiện có đã là nét vẽ tay làm mượt, nên phần còn thiếu chỉ là highlighter: nét bán trong suốt, to hơn nét thường.
   - Triển khai bằng `RenderableLine(isHighlighter: true)`; giữ `Shift` để tô thẳng.
2. **Đánh số bước (①②③)** — đã triển khai dưới dạng tuỳ chọn trong Settings (Auto Numbering): khi bật, mỗi hình vẽ mới tự gắn badge số tăng dần ở điểm bắt đầu, phù hợp tài liệu hướng dẫn và báo bug. Đếm lại từ 1 khi xoá hết nét vẽ.
3. **Làm mờ/pixelate vùng** — đã triển khai (phím `B`): che thông tin nhạy cảm trước khi chụp. Dùng `CIFilter` trên vùng chữ nhật.
4. **Redo (⌘⇧Z)**: kiểm tra undo manager đã hỗ trợ redo chưa; thường chỉ thiếu keybinding.
5. **Nét tự mờ dần (fade-out ink)** — đã triển khai dưới dạng tuỳ chọn trong Settings (Fade Out Ink): hình vẽ tự mờ dần rồi biến mất sau 2–30 giây, hợp khi thuyết trình; chữ và vùng làm mờ không bị ảnh hưởng. Kết hợp được với click xuyên (⌥P).

## Ưu tiên vừa

6. **Spotlight / highlight con trỏ**: vòng sáng quanh chuột, hiệu ứng click, làm tối phần còn lại của màn hình. Hợp khi quay màn hình.
7. **Whiteboard / blackboard**: nền trắng hoặc đen thay cho màn hình, bật tắt bằng phím.
8. **Phóng to màn hình (zoom)**: ⌥ + cuộn hoặc phím, vẽ lên vùng đã phóng.
9. **Hiện phím bấm khi quay màn hình**: overlay phím và tổ hợp phím. Cần quyền Input Monitoring, phải đối chiếu các lần App Review bị từ chối trong `AppStore/` trước khi làm.
10. **Ghi âm micro / âm thanh hệ thống khi quay**: micro thêm `AVCaptureDeviceInput` âm thanh là đủ; âm thanh hệ thống cần ScreenCaptureKit.

## Ưu tiên thấp / làm sau

11. **Xuất GIF** từ bản quay ngắn.
12. **Preset công cụ và lưu style** (màu, độ dày theo từng công cụ), phím số chọn nhanh.
13. **Đếm ngược 3-2-1 trước khi quay** và chọn vùng quay thay vì chỉ toàn màn hình.
14. **Chú thích ảnh đã chụp**: mở trình sửa sau khi chụp, thêm hình trước khi lưu.
15. **Thêm tuỳ chọn Preferences**: định dạng ảnh (PNG/JPG), mẫu tên tệp, tự sao chép vào clipboard.

## Thứ tự làm đề xuất

1 → 2 → 3 → 5 → 6. Bộ này biến app từ "vẽ hình học" thành công cụ hướng dẫn/demo hoàn chỉnh và ít đụng tới entitlements, an toàn với App Store.
