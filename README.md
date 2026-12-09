# Screen Draw

[![License: GPL v3](https://img.shields.io/badge/License-GPLv3-blue.svg)](LICENSE)

![screenshot](AppStore/Screenshot%202.png)

Screen Draw là ứng dụng thanh menu trên macOS giúp bạn vẽ, ghi chú, chụp và quay màn hình ngay trên màn hình đang dùng. Ứng dụng phù hợp khi trình chiếu, dạy học, họp online hoặc quay video hướng dẫn: thay vì khoanh chuột lung tung, bạn có thể vẽ mũi tên, đường thẳng, hình chữ nhật, hình tròn hay viết chữ đè lên bất kỳ cửa sổ nào.

Dự án là bản fork của [QuickDraw](https://github.com/maxchuquimia/quickdraw) (Max Chuquimia), được TOMOSIA phát triển thêm và phát hành theo giấy phép [GPL-3.0](LICENSE).

## Tính năng

- Vẽ đường thẳng, mũi tên, hình chữ nhật, hình tròn và chữ đè lên màn hình
- 5 màu có sẵn, màu tuỳ chỉnh và điều chỉnh cỡ nét vẽ
- Đổi kích thước hình chữ nhật/hình tròn bằng cách nhấp đúp vào hình
- Chụp toàn màn hình hoặc một vùng chọn, lưu vào thư mục hoặc sao chép vào bộ nhớ tạm
- Quay màn hình và lưu thành file video
- Chế độ click xuyên: nét vẽ vẫn hiện trên màn hình nhưng chuột và bàn phím thao tác với app bên dưới
- Hỗ trợ nhiều màn hình: nét vẽ được lưu riêng cho từng màn hình
- Tuỳ chọn (Preferences): thư mục lưu, tiền tố tên file, màu mặc định, font và cỡ chữ mặc định, tự đánh số hình vẽ, tự mờ dần nét vẽ
- Hỗ trợ tiếng Anh, tiếng Việt, tiếng Nhật và tiếng Trung giản thể

## Phím tắt

| Phím | Chức năng |
| --- | --- |
| `⌥⇥` | Hiện/Ẩn Screen Draw (dùng được ở mọi nơi, đổi được trong Preferences) |
| `⌥R` | Bắt đầu/Dừng quay màn hình (dùng được ở mọi nơi, đổi được trong Preferences) |
| `⌥P` | Bật/Tắt click xuyên: giữ nét vẽ, click và gõ phím vào app bên dưới (dùng được ở mọi nơi, đổi được trong Preferences) |
| `1` … `5` | Chọn màu từ 1 đến 5 |
| `L` | Đường thẳng (giữ `Shift` để vẽ thẳng) |
| `A` | Mũi tên (giữ `Shift` để vẽ thẳng) |
| `R` | Hình chữ nhật (giữ `Shift` để vẽ hình vuông) |
| `C` | Hình tròn (giữ `Shift` để vẽ hình tròn đều) |
| `T` | Chữ |
| `B` | Làm mờ vùng: kéo một khung, vùng màn hình bên dưới bị pixelate để che thông tin nhạy cảm (hình chụp lại tại thời điểm vẽ) |
| `H` | Bút dạ quang: nét tô bán trong suốt, to hơn nét thường (giữ `Shift` để tô thẳng) |
| `Space` | Giữ khi đang vẽ để di chuyển hình |
| `⌫` | Xoá nét vẽ trước đó |
| `⌘Z` | Hoàn tác |
| `⌘C` | Sao chép ảnh chụp màn hình vào bộ nhớ tạm |
| `⌘S` | Lưu ảnh chụp màn hình vào thư mục đã chọn |
| `⌥`-click nút chọn vùng | Bỏ vùng đã lưu và chọn vùng mới |
| `/` | Bật/tắt bảng phím tắt (được ghi nhớ) |
| `⌥/` | Bật/tắt thanh công cụ (được ghi nhớ) |
| `⌘,` | Mở Tuỳ chọn |
| `ESC` | Xoá toàn bộ nét vẽ; nhấn lần nữa để ẩn Screen Draw |
| `⌘Q` | Thoát Screen Draw |

Lần đầu chụp hoặc quay màn hình, macOS sẽ yêu cầu cấp quyền **Ghi màn hình** (System Settings → Privacy & Security → Screen Recording).

## Yêu cầu

- macOS 10.14 trở lên
- Xcode (để build từ mã nguồn)

## Build

Mở `ScreenDrawer.xcodeproj` bằng Xcode và chạy scheme `ScreenDrawer-Debug`, hoặc build bằng dòng lệnh:

```bash
xcodebuild -project ScreenDrawer.xcodeproj -scheme ScreenDrawer-Debug build
```

Bản phát hành App Store dùng scheme `ScreenDrawer-AppStore`. Phụ thuộc duy nhất là gói SwiftPM [HotKey](https://github.com/soffes/HotKey), Xcode sẽ tự tải về.

## Góp ý và báo lỗi

Nếu gặp lỗi hoặc có ý tưởng mới, hãy tạo issue hoặc gửi pull request tại [TOMOSIA-VIETNAM/screen_drawer](https://github.com/TOMOSIA-VIETNAM/screen_drawer).

## Giấy phép

Screen Draw là phần mềm tự do, phát hành theo các điều khoản của **GNU General Public License phiên bản 3** (GPL-3.0). Toàn văn giấy phép nằm trong file [LICENSE](LICENSE).

```
Screen Draw
Copyright (C) 2023 TOMOSIA
Dựa trên QuickDraw, Copyright (C) Max Chuquimia

Chương trình này là phần mềm tự do: bạn có thể phân phối lại và/hoặc sửa đổi
nó theo các điều khoản của GNU General Public License do Free Software
Foundation công bố, phiên bản 3 của Giấy phép, hoặc (tuỳ bạn chọn) bất kỳ
phiên bản nào mới hơn.

Chương trình được phân phối với hy vọng sẽ hữu ích, nhưng KHÔNG CÓ BẤT KỲ BẢO
HÀNH NÀO, kể cả bảo đảm ngầm định về khả năng thương mại hoặc sự phù hợp với
một mục đích cụ thể. Xem GNU General Public License để biết thêm chi tiết.
```

### Nguồn gốc

- Mã nguồn gốc: [QuickDraw](https://github.com/maxchuquimia/quickdraw) của Max Chuquimia, phát hành theo GPL-3.0. Bản quyền của phần mã gốc thuộc về tác giả ban đầu.
- Các thay đổi và tính năng bổ sung (bút dạ quang, làm mờ vùng, tự đánh số, tự mờ dần nét vẽ, trang Preferences, ...) do TOMOSIA phát triển. Lịch sử thay đổi xem trong `git log`.

### Quyền và nghĩa vụ khi sử dụng lại

Bạn được tự do sử dụng, nghiên cứu, sửa đổi và phân phối lại Screen Draw. Khi phân phối bản gốc hoặc bản đã sửa đổi (dạng mã nguồn hoặc bản build), bạn phải:

- Giữ nguyên giấy phép GPL-3.0 cho toàn bộ tác phẩm phái sinh.
- Cung cấp mã nguồn tương ứng cho người nhận (ví dụ link tới repo của bạn).
- Giữ nguyên thông báo bản quyền và giấy phép, đồng thời ghi rõ những thay đổi bạn đã thực hiện cùng ngày thực hiện.
- Không thêm hạn chế nào khác ngoài những gì GPL-3.0 cho phép.

### Thành phần của bên thứ ba

- [HotKey](https://github.com/soffes/HotKey) (soffes), giấy phép MIT: phụ thuộc SwiftPM dùng cho phím tắt toàn cục.
- Các font trong `ScreenDrawer/Resources/Fonts` thuộc bản quyền của tác giả từng font và tuân theo giấy phép riêng của họ (ví dụ Lato, Amatic SC, Satisfy theo SIL Open Font License). Hãy kiểm tra giấy phép của từng font trước khi phân phối lại.

### Lưu ý khi phát hành lên App Store

GPL-3.0 có thể xung đột với điều khoản sử dụng của Mac App Store. Chỉ phát hành trên App Store khi bạn là chủ sở hữu bản quyền của toàn bộ mã nguồn, hoặc đã được tác giả gốc cho phép cấp phép theo điều khoản khác.
