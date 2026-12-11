# Leaneo Connect - Printer and devices — Đặc tả chức năng

| Thông tin | Giá trị |
| --- | --- |
| Sản phẩm | Leaneo Connect - Printer and devices |
| Phiên bản sản phẩm | 1 |
| Phiên bản tài liệu | 1.0 |
| Ngày cập nhật | Dec 9, 2026 |
| Thời gian cập nhật | 16:42 (GMT+7) |

## 1. Giới thiệu

### 1.1 Mục đích

Đây là tài liệu đặc tả Leaneo Connect, kết nối máy in trên Windows với Leaneo, và các chức năng liên quan trên Leaneo.

### 1.2 Phạm vi

Hệ thống gồm hai thành phần, được đặc tả thành hai phần riêng:

- **Phần A — Leaneo Connect - Printer and devices:** ứng dụng nhận lệnh in và gửi tới máy in. Chạy trên máy tính Windows tại site của khách hàng; dành cho IT của khách hàng và nhân viên tại site.
- **Phần B — Leaneo:** màn quản trị in, cấu hình PDF model và tự in trong workflow. Chạy trên server và giao diện web Leaneo; dành cho quản trị viên, người thiết kế workflow và người dùng workflow.

Màn quản trị in nằm ở **Cài đặt → In ấn**, dành cho quản trị viên, gồm bốn tab: Sites, Leaneo Connect, Máy in, Print jobs.

### 1.3 Thuật ngữ

| Thuật ngữ | Định nghĩa |
| --- | --- |
| Khách hàng | Công ty (entreprise) sở hữu workflow và máy in. |
| Site | Nơi khách hàng làm việc và đặt máy in. Một khách hàng có một hoặc nhiều site. |
| Leaneo Connect | Ứng dụng Windows của Leaneo, cài từ Microsoft Store trên một máy tính tại site. Gọi tắt là Connect. |
| Máy in | Máy in đã cài trong Windows trên máy tính chạy Connect, do Connect tự báo lên Leaneo. |
| Print job | Một yêu cầu in một PDF trên một máy in, có trạng thái và lịch sử. |
| Ghép nối | Gắn một Connect mới cài vào một site của khách hàng. |
| Mã ghép nối | Mã dùng một lần, có hiệu lực 15 phút, do Leaneo sinh ra để ghép nối. |

### 1.4 Luồng tổng quan

1. Quản trị viên tạo site và ghép nối Leaneo Connect vào site đó.
2. Connect báo lên Leaneo các máy in đã cài trong Windows.
3. Người thiết kế workflow chọn máy in cho PDF model và bật Tự động in.
4. Khi workflow sinh PDF, Leaneo tạo print job và gửi tới Connect.
5. Connect in âm thầm trên máy in đích và báo kết quả về Leaneo.

Connect chỉ kết nối ra ngoài tới Leaneo qua HTTPS, nên khách hàng không phải mở port hay sửa firewall. Một Connect phục vụ được nhiều máy in.

## 2. Phần A — Leaneo Connect - Printer and devices

Leaneo Connect là ứng dụng Windows chạy nền, có icon ở khay hệ thống. Connect nhận print job từ Leaneo và gửi tới các máy in đã cài trên máy tính. Sau khi ghép nối, Connect hoạt động tự động.

### A1. Cài đặt và yêu cầu hệ thống

Connect được phát hành và cài đặt qua Microsoft Store.

| Yêu cầu | Chi tiết |
| --- | --- |
| Hệ điều hành | Windows 10 hoặc 11, 64-bit, cài được ứng dụng từ Microsoft Store |
| Phiên Windows | Máy tính bật và có người dùng đăng nhập Windows khi cần in |
| Mạng | Ra được Internet qua HTTPS (port 443), kể cả khi đi qua proxy của công ty |
| Máy in | Đã được cài trong Windows trên máy tính đó |

### A2. Ghép nối

Lần mở đầu tiên, Connect hiển thị màn ghép nối với hai phương thức:

**Bằng mã ghép nối** (pairing code)

1. Người dùng tạo mã ghép nối từ giao diện Leaneo.
2. Nhập mã trên Connect và bấm **Kết nối**.
3. Connect thực hiện ghép nối và việc ghép nối hoàn tất.

**Bằng trình duyệt **(OAuth + PKCE)

1. Người cài bấm **Kết nối với Leaneo**.
2. Trình duyệt mở trang kết nối và cài đặt trên Leaneo (đăng nhập nếu chưa đăng nhập).
3. Bấm **Kết nối**.
4. Trình duyệt quay về Connect và việc ghép nối hoàn tất.

**Cơ chế ghép nối**: xem chi tiết ở mục 4.1 Ghép nối và bảo mật.

**Lỗi ghép nối**:

| Lỗi | Thông báo |
| --- | --- |
| Mã sai, hết hạn hoặc đã dùng | "Mã không hợp lệ hoặc đã được dùng. Hãy xin mã mới từ quản trị viên Leaneo." |
| Không ra được Internet | "Không kết nối được Internet. Kiểm tra mạng hoặc proxy." |

### A3. Giao diện

**Icon ở khay hệ thống**

| Màu | Ý nghĩa |
| --- | --- |
| Xanh lá | Đã kết nối, sẵn sàng in |
| Cam | Mất kết nối, đang tự kết nối lại |
| Đỏ | Không kết nối được, cần xử lý |

Menu chuột phải: Mở Leaneo Connect, Kết nối lại, Thoát.

**Cửa sổ chính**

- Trạng thái kết nối và thông tin Connect: tên, site, phiên bản.
- Log các job đã thực hiện (20 job gần nhất) kèm kết quả.
- Nút **Kiểm tra kết nối** (A6) và **Huỷ ghép nối**.
- Danh sách máy in và các thao tác trên từng máy (A4).

### A4. Quản lý máy in

Connect quản lý các máy in đã cài trong Windows trên máy tính: tự động đồng bộ danh sách lên Leaneo và cho phép thao tác trên từng máy.

**Đồng bộ hai chiều**

Các thao tác quản lý máy in giống nhau trên Connect và trên Leaneo (B3). Thao tác ở bên nào cũng được đồng bộ sang bên kia, tự động ở nền, ngay khi có thay đổi.

- **Thao tác** (đổi tên, bật / tắt, làm mới, in thử) — thực hiện được ở cả hai nơi; kết quả được đồng bộ sang phía còn lại. Thao tác cần thực hiện trên máy tính (làm mới, in thử), khi kích hoạt từ Leaneo, được chuyển tới Connect thực hiện.
- **Thông tin từ Windows** (danh sách máy in đã cài, trạng thái, tên trong Windows) — do máy tính tạo ra, Connect gửi lên Leaneo.

**Quy tắc đồng bộ**

- Thay đổi được gửi ngay khi phát sinh: Connect theo dõi sự kiện thêm, gỡ, đổi tên và đổi trạng thái máy in của Windows; Leaneo đẩy thay đổi cấu hình tới Connect qua kết nối đang mở.
- Khi mất kết nối, các thay đổi được giữ lại và gửi đi khi kết nối lại; sau đó hai bên đối chiếu toàn bộ một lần.
- Cùng một thông tin thay đổi ở cả hai phía: giữ thay đổi sau cùng, theo thời điểm trên server.
- Leaneo xử lý máy in thêm, gỡ hoặc đổi tên trong Windows theo các quy tắc ở B3.

**Danh sách máy in** — hiện trong cửa sổ chính. Mỗi máy in có trạng thái, log riêng (A6) và các thao tác bên dưới.

**Thao tác trên từng máy in**

- **Bật / tắt** — máy in bị tắt không nhận job.
- **Làm mới** — cập nhật ngay trạng thái máy in và gửi lên Leaneo.
- **Đổi tên** — đổi tên hiển thị của máy in; tên mới được đồng bộ lên Leaneo. Tên trong Windows không đổi.
- **In thử** và **Xem log** — xem A6.

### A5. Nhận và in job

- Nhận job in từ Leaneo và in tự động trên máy in ghi trong job, không cần người dùng thao tác.
- In âm thầm: không mở PDF, không hiện hộp thoại, dùng cài đặt mặc định của máy in trong Windows.
- Báo kết quả từng job về Leaneo: Đã in hoặc lỗi kèm nguyên nhân.

Cách nhận job và báo trạng thái: xem mục 4.2.

### A6. Chẩn đoán

- **Kiểm tra kết nối** — kiểm tra kết nối tới Leaneo và hiển thị nguyên nhân nếu lỗi: không có mạng, proxy chặn, sai địa chỉ.
- **In trang thử** trên từng máy in — Connect gửi một trang mẫu trực tiếp tới máy in để kiểm tra máy in và driver.&#32;
- **Xem log** trên từng máy in — hiện log của riêng máy in đó (job đã nhận, kết quả, lỗi, lần in thử).

### A7. Kết nối, cập nhật và gỡ cài đặt

- Tự khởi động khi người dùng đăng nhập Windows; có thể tắt trong cài đặt khởi động của Windows.
- Tự kết nối lại sau khi mất mạng, khởi động lại máy hoặc Leaneo bảo trì.
- Tự cập nhật qua Microsoft Store; cấu hình và ghép nối được giữ nguyên.
- Huỷ ghép nối từ Leaneo (B2): Connect chuyển icon sang đỏ và quay về màn ghép nối.
- Gỡ cài đặt xoá toàn bộ cấu hình và thông tin xác thực trên máy; trong Leaneo, Connect hiện Offline cho tới khi bị huỷ ghép nối.

## 3. Phần B — Chức năng trên Leaneo

Phần B gồm bảy chức năng, sắp theo thứ tự dữ liệu được tạo ra: site, Leaneo Connect, máy in, cấu hình PDF model, tự in, print job và thông báo.

### B1. Quản lý site

Site là nơi khách hàng đặt máy in. Mỗi Leaneo Connect được ghép nối vào đúng một site; máy in gắn với site, không gắn với tài khoản người dùng. Quản trị viên phải tạo ít nhất một site trước khi ghép nối Connect đầu tiên.

**Danh sách** (tab Sites) — mỗi site một dòng, sắp theo tên:

| Cột | Nội dung |
| --- | --- |
| Tên | Tên site |
| Khách hàng | Công ty sở hữu site |
| Địa chỉ | Văn bản tự do |
| Leaneo Connect | Số Connect đã ghép nối tại site |
| Máy in | Số máy in, kèm số máy đang online |
| Trạng thái | Đang dùng hoặc Ngừng dùng |

**Thao tác**

- **Tạo site** — dialog gồm Tên (bắt buộc), Khách hàng (bắt buộc), Địa chỉ (không bắt buộc).
- **Sửa site** — cùng dialog. Không đổi được khách hàng khi site đã có Connect.
- **Ngừng dùng site** — máy in của site không còn chọn được trong PDF model; các model đang dùng máy in đó hiện cảnh báo (B4).

**Quy tắc**

- Tên site là duy nhất trong cùng một khách hàng.
- Site đã có Connect không xoá được, chỉ ngừng dùng được.
- Người dùng chỉ thấy site của những khách hàng họ có quyền truy cập.

### B2. Quản lý Leaneo Connect

Tab Leaneo Connect cho quản trị viên quản lý các Connect đã ghép nối với site của khách hàng. Việc kết nối do Connect thực hiện (A2).

**Danh sách** (tab Leaneo Connect) — mỗi Connect một dòng:

| Cột | Nội dung |
| --- | --- |
| Tên | Mặc định là tên máy tính; đổi được |
| Site | Site đã ghép nối |
| Trạng thái | Online, hoặc Offline kèm thời điểm thấy lần cuối |
| Máy in | Số máy in Connect báo lên |
| Phiên bản | Phiên bản Connect đang cài |
| Ngày ghép nối | Ngày ghép nối và người thực hiện |

**Thao tác**

- **Tạo mã ghép nối** — bấm **Thêm Leaneo Connect** và chọn site; Leaneo hiện mã (hiệu lực 15 phút, dùng một lần) và link tải Connect trên Microsoft Store. Mã gồm 9 ký tự chữ và số, hiển thị theo nhóm 3 ký tự (XXX-XXX-XXX), không phân biệt hoa thường, chỉ dùng cho site đã chọn; mỗi lần bấm tạo một mã mới.
- **Đổi tên** Connect.
- **Huỷ ghép nối** — ngắt Connect ngay sau khi xác nhận; job đang chờ bị huỷ.
- **Xem lịch sử kết nối** — ghép nối, kết nối, mất kết nối, huỷ ghép nối.
- **In thử toàn tuyến** — gửi trang mẫu Leaneo → Connect → máy in; kết quả hiện trong tab Print jobs.

### B3. Quản lý máy in

Tab Máy in hiện các máy in do Connect đồng bộ lên (A4), nhóm theo site.

**Thông tin mỗi máy in:** Printer ID, tên hiển thị, tên Windows, Connect, site, trạng thái (Online / Offline / Không thấy), số PDF model đang dùng.

**Thao tác:** giống trên Connect (A4) — đổi tên, bật / tắt, làm mới, in thử, xem log; thêm **Xem các PDF model** đang dùng máy in. Máy in bị tắt không chọn được trong PDF model.

**Quy tắc**

- Mỗi máy in thuộc đúng một Connect, một site, một khách hàng; không hiện cho khách hàng khác.
- Máy in không còn thấy trong Windows chỉ được đánh dấu Không thấy, không bị xoá, để giữ cấu hình PDF model.
- Máy in được định danh bằng Printer ID, gắn với thông tin thiết bị mà Connect đọc từ Windows (mã thiết bị với máy USB/WSD, địa chỉ IP và cổng với máy in mạng), không dựa theo tên. Đổi tên không làm đổi định danh; khi thông tin thiết bị thay đổi (cài lại, đổi cổng), Leaneo yêu cầu quản trị viên xác nhận để tránh in nhầm máy.

### B4. Cấu hình in của PDF model

Mỗi PDF model in ra đúng một máy in, cấu hình trong dialog Impression (Edition → Workflow → PDF → Impression).

- **Tự động in:** công tắc Bật / Tắt, mặc định Tắt.
- **Máy in:** dropdown thay ô nhập tên, bắt buộc khi Tự động in Bật. Chỉ hiện máy in đang bật của khách hàng, nhóm theo site, kèm nhãn Online / Offline và ô tìm kiếm.
- Máy in của model không còn dùng được: dialog hiện cảnh báo để chọn máy khác.
- Model có tên máy in nhập tay từ trước: ô Máy in để trống để chọn lại.

### B5. Tự in trong workflow

Khi một bước workflow sinh PDF và model bật Tự động in, Leaneo tạo print job gửi tới Connect. Hành vi giống nhau với web, app mobile, chữ ký điện tử và auto-validation.

- Người kích hoạt thấy thông báo "Đã gửi tới máy in {tên}"; nếu thất bại, "In thất bại trên {tên}" kèm link tới job (B7).
- Trình duyệt không còn mở tab in. Mỗi lần sinh PDF thì in một lần.
- Tự động in Tắt: giữ nguyên như hiện nay.
- In lỗi không chặn và không làm chậm workflow; cấu hình máy in không hợp lệ thì không tạo job.

### B6. Print job

Mỗi yêu cầu in được lưu thành một print job trong 90 ngày, phục vụ theo dõi, xử lý lỗi và in lại.

**Trạng thái**

| Trạng thái | Ý nghĩa | Thao tác được phép |
| --- | --- | --- |
| Đang chờ | Đã tạo; Connect chưa nhận | Huỷ |
| Đang in | Connect đã nhận và đang gửi tới máy in | — |
| Đã in | Hàng đợi in của Windows đã nhận tài liệu | In lại |
| Thất bại | Ba lần thử đều lỗi | Thử lại, Huỷ |
| Đã huỷ | Bị huỷ bằng tay, hoặc Connect bị huỷ ghép nối | In lại |

"Đã in" dừng ở việc Windows nhận tài liệu; Leaneo không xác nhận việc in ra giấy.

**Tự thử lại** — khi một lần in lỗi, job được thử lại ngay, rồi sau 30 giây, rồi sau 2 phút. Connect offline tại thời điểm thử cũng tính là một lần lỗi. Sau lần lỗi thứ ba, job chuyển sang Thất bại và người kích hoạt được báo (B7).

**Danh sách** (tab Print jobs) — mới nhất trước, tự cập nhật không cần tải lại trang:

| Cột | Nội dung |
| --- | --- |
| Ngày | Thời điểm tạo job |
| Tài liệu | Tên file PDF, có link để mở |
| Process | Process và bước đã sinh PDF, có link |
| Máy in / Site | Nơi job được gửi tới |
| Trạng thái | Một trong các trạng thái ở trên |
| Số lần thử | Số lần đã thử / số lần tối đa |
| Lỗi | Mô tả lỗi gần nhất |
| Người kích hoạt | Tên người dùng, hoặc "Chữ ký" / "Auto-validation" |

**Bộ lọc** — trạng thái, site, máy in, khoảng thời gian. Tab hiện số job Thất bại trong 24 giờ gần nhất.

**Thao tác**

- **Thử lại** job Thất bại: bắt đầu ba lần thử mới.
- **In lại** job Đã in hoặc Đã huỷ: tạo job mới cho cùng PDF.
- **Huỷ** job Đang chờ hoặc Thất bại.
- **Xem chi tiết job**: dòng thời gian từng lần thử, kèm thời điểm và lỗi.

### B7. Thông báo

Phiên bản 1 chỉ thông báo trong Leaneo bằng thông báo tức thì (toast).

| Tình huống | Người nhận | Vị trí | Nội dung |
| --- | --- | --- | --- |
| Job đã được tạo | Người kích hoạt bước | Toast trên màn process | "Đã gửi tới máy in {tên máy in}" |
| Job thất bại sau 3 lần thử | Người kích hoạt bước | Toast, link tới job | "In thất bại trên {tên máy in}: {lỗi}" |

## 4. Yêu cầu phi chức năng

- **Tự động hoàn toàn:** PDF được in không cần hộp thoại in hay thao tác tay.
- **Nhất quán:** hành vi in giống nhau với mọi nguồn sinh PDF: web, app mobile, chữ ký điện tử, auto-validation.
- **Không ảnh hưởng workflow:** in lỗi không chặn và không làm chậm bước workflow.
- **Triển khai đơn giản:** Connect chỉ kết nối ra ngoài qua HTTPS (port 443), chạy được sau proxy; không mở port, không sửa firewall, không nhập tay máy in.
- **Bảo mật:** Connect chỉ có quyền in; mỗi máy có thông tin xác thực riêng, thu hồi được từng máy (chi tiết ở 4.1).
- **Tin cậy:** tự kết nối lại và không bỏ sót job khi mạng không ổn định.
- **Truy vết:** mọi lệnh in có trạng thái và lý do lỗi, lưu 90 ngày.

### 4.1 Ghép nối và bảo mật

Ghép nối chia làm hai giai đoạn.&#32;

Giai đoạn 1 chỉ bắt tay và xác định khách hàng và site;&#32;

Giai đoạn 2 đăng ký thiết bị và cấp thông tin xác thực, dùng chung cho cả hai cách ghép nối.

**Giai đoạn 1 — Bắt tay kết nối**

Cả hai cách đều cho ra một *phiếu ghép nối*: giá trị ngẫu nhiên, dùng một lần, hiệu lực ngắn, gắn với một khách hàng và một site, và không mang quyền in.

- **Mã ghép nối**
  - 9 ký tự ngẫu nhiên từ bộ Crockford Base32, bỏ I, L, O, U để tránh đọc nhầm; sinh bằng bộ sinh số ngẫu nhiên an toàn (CSPRNG), khoảng 45 bit.
  - Server chỉ lưu giá trị băm SHA-256 của mã, kèm khách hàng, site, người tạo và thời điểm hết hạn.
  - Hiệu lực 15 phút, dùng một lần.
  - Giới hạn thử: tối đa 5 lần sai trong 15 phút cho mỗi địa chỉ IP; vượt quá thì khoá tạm và ghi nhận.
- **Đăng nhập qua trình duyệt**
  - OAuth 2.0 Authorization Code kèm PKCE ([RFC 7636](https://www.rfc-editor.org/rfc/rfc7636)), mở bằng trình duyệt mặc định của Windows và quay về Connect qua deep link (URI scheme riêng của Connect, cấu hình ở 4.3), đăng ký khi cài đặt; PKCE và tham số state bảo đảm ứng dụng khác chặn deep link cũng không dùng được mã uỷ quyền ([RFC 8252](https://www.rfc-editor.org/rfc/rfc8252));
  - Tham số `state` chống giả mạo yêu cầu. Khi người dùng chọn site và bấm Kết nối, Leaneo trả một mã uỷ quyền dùng một lần; Connect đổi mã này lấy phiếu ghép nối.

**Giai đoạn 2 — Đăng ký thiết bị (dùng chung)**

1. Connect tạo cặp khoá ECDSA P-256 ngay trên máy. Khoá bí mật nằm trong kho khoá của Windows (CNG, ưu tiên TPM nếu máy có), đánh dấu không xuất được.
2. Connect gửi phiếu ghép nối, khoá công khai và thông tin máy (tên máy, phiên bản Windows, phiên bản Connect) lên Leaneo.
3. Leaneo kiểm tra phiếu còn hạn và chưa dùng, huỷ phiếu, tạo bản ghi thiết bị gắn với khách hàng và site, lưu khoá công khai, rồi trả về mã thiết bị.
4. Từ đây Connect xác thực bằng chữ ký của khoá bí mật; không có mật khẩu hay token dài hạn nào được truyền đi hoặc lưu trên máy.

**Xác thực khi hoạt động**

- Mỗi lần kết nối, Connect ký một JWT ngắn hạn (private\_key\_jwt, [RFC 7523](https://www.rfc-editor.org/rfc/rfc7523)) để lấy access token hạn 15 phút. Request theo chuẩn OAuth 2.0: form `grant_type=client_credentials`, `client_id` = `connectId`, `client_assertion_type`, `client_assertion`.
- Cùng lúc, Leaneo cấp `mercure_token`: JWT ký bằng khoá của hub Mercure, chỉ cho phép subscribe topic của chính Connect.
- Token chỉ cho phép: nhận job của chính thiết bị, tải PDF của các job đó, báo kết quả in và đồng bộ máy in. Không đọc được dữ liệu khác trong Leaneo.
- Token hết hạn thì xin token mới bằng chữ ký; không dùng refresh token.
- Huỷ ghép nối: Leaneo đánh dấu thiết bị bị thu hồi, từ chối cấp token và đóng ngay kết nối đang mở.

**Truyền tải và dữ liệu**

- Job chỉ mang mã job, máy in đích, link tải PDF có chữ ký và SHA-256 của PDF; Connect kiểm tra giá trị băm trước khi in.
- Trên máy: cấu hình được bảo vệ bằng DPAPI; PDF tạm bị xoá ngay sau khi in; log không chứa nội dung tài liệu hay token. Gỡ cài đặt xoá khoá và cấu hình.

**Ghi nhận**

- Tạo mã, ghép nối thành công hoặc thất bại, nhập mã sai, thu hồi thiết bị đều được ghi vào lịch sử kết nối (B2).

### 4.2 Nhận job và báo trạng thái

**Giải pháp gửi job từ server tới Connect**

- **Kênh kết nối:** Connect tự mở và giữ một kết nối Mercure (Server-Sent Events qua HTTPS, cổng 443) tới hub Mercure của Leaneo, xác thực bằng `mercure_token` cấp cùng access token (4.1). Kết nối đi ra từ máy tính nên không cần mở port. Không dùng polling.
- **Luồng gửi job:**
  1. Leaneo tạo job ở trạng thái Đang chờ.
  2. Leaneo đẩy thông báo có job mới (chỉ mã job) lên hub Mercure, vào topic riêng của Connect quản lý máy in đích.
  3. Connect gọi API lấy chi tiết job và xác nhận đã nhận; job chuyển sang Đang in.
  4. Connect tải PDF qua link có chữ ký, kiểm tra SHA-256, in, rồi gọi API báo kết quả.
- **Giữ kết nối:** mất kết nối thì Connect tự nối lại, gửi kèm Last-Event-ID để hub gửi bù thông báo bị lỡ; khi nối lại, Connect lấy các job còn chờ.
- **Phía server:** backend Symfony gửi thông báo job lên hub Mercure; hub giữ kết nối với các Connect và được cấu hình lưu lịch sử sự kiện để gửi bù.

### 4.3 Cấu hình

File cấu hình chỉ chứa những giá trị khác nhau giữa các môi trường. Hợp đồng API (đường dẫn, topic, tên sự kiện, định dạng mã) giống nhau ở mọi môi trường nên được khai báo tập trung trong code, dùng chung với Leaneo và mock. Đổi backend chỉ cần sửa cấu hình và build lại.

**Các mục trong file cấu hình**

- `SERVER_API_URL`: địa chỉ gốc của API Connect, gồm cả prefix (ví dụ `https://www.leaneo.com/api/connect`). Hệ thống khác có thể đặt API ở prefix bất kỳ.
- `SERVER_CONNECT_PAGE_URL`: địa chỉ đầy đủ của trang kết nối và cài đặt trên web, cùng server với `SERVER_API_URL`.
- `MERCURE_HUB_URL`: địa chỉ hub Mercure (thường `<host>/.well-known/mercure`, có thể ở domain riêng).
- `OAUTH_CLIENT_ID`: định danh Leaneo cấp cho Connect khi ghép nối qua trình duyệt, mỗi môi trường hoặc hệ thống có thể khác nhau.

**Hợp đồng API (khai báo trong code)**

- **Endpoint** (tương đối với `SERVER_API_URL`; `connectId`, `jobId` là UUID do server tạo, `printerId` là SHA-256 dạng hex do Connect tạo)
  - `POST /pair`: ghép nối bằng mã hoặc bằng mã OAuth.
  - `POST /token`: lấy access token và `mercure_token` (OAuth 2.0 client credentials, gửi dạng form).
  - `POST /unpair`: huỷ ghép nối.
  - `GET /jobs?status=pending`: danh sách job còn chờ.
  - `GET /jobs/{jobId}`: chi tiết job.
  - `POST /jobs/{jobId}/status`: báo trạng thái job.
  - `POST /printers/sync`: đồng bộ danh sách và cấu hình máy in.
- **Mercure**: topic `/connect/{connectId}` (job và máy in); sự kiện `job.created` (có job mới) và `printer.config_changed` (cấu hình máy in thay đổi trên Leaneo).
- **Mã và định dạng**: mã ghép nối 9 ký tự Crockford Base32 (bỏ I, L, O, U), hiển thị theo nhóm 3; phiên bản định dạng dữ liệu `1` (header `X-Api-Data-Version`); bảng mã lỗi và thông báo hiển thị tương ứng.
- **Ứng dụng**: deep link `leaneo-connect:/auth`; OAuth scope `print` (chỉ quyền in); chờ tối đa 30 giây khi gọi API hoặc mở kết nối; tối đa 60 giây giữa các lần tự nối lại.

**Quy tắc**

- Mỗi môi trường (dev, staging, production) có một file cấu hình riêng, chọn khi build bằng tham số `--dart-define-from-file`.
- Lõi .NET không tự giữ cấu hình máy chủ; phần Flutter truyền các giá trị cần thiết khi khởi tạo.
- File cấu hình không chứa bí mật (khoá, token); khoá được sinh trên máy khi ghép nối (4.1).
- Người dùng cuối không sửa được cấu hình trong ứng dụng.

## 5. Ngôn ngữ, công nghệ sử dụng

- **Backend Leaneo:** PHP / Symfony.
- **Kênh gửi job thời gian thực:** Mercure — hub Mercure.rocks; backend gửi thông báo qua Symfony Mercure component; Connect báo trạng thái qua REST API.
- **Ứng dụng Leaneo Connect:** đang lựa chọn giữa ba phương án dưới đây.

**Phương án chính: Flutter + lõi .NET**

- **Flutter (Dart):** giao diện và hành vi chính — khay hệ thống, ghép nối và deep link, kết nối Mercure, gọi REST API, điều phối nhận và in job.
- **.NET (DLL Native AOT):** lõi giao tiếp với API Windows — đọc và định danh máy in, theo dõi máy in thay đổi, in âm thầm, khoá CNG/TPM và ký JWT, DPAPI. DLL xuất hàm chuẩn C; Dart gọi qua dart:ffi.
- **Cách build:**
  1. Build lõi: `dotnet publish -c Release -r win-x64 -p:PublishAot=true` → `leaneo_core.dll`.
  2. Bọc DLL bằng một package FFI tạo từ `flutter create --template=package_ffi`; ffigen sinh code Dart từ file header C; build hook chạy bước 1 và đưa DLL vào app.
  3. `flutter build windows`, rồi đóng gói MSIX để phát hành qua Microsoft Store.
  4. CI: runner Windows có Flutter SDK, .NET SDK và bộ công cụ C++ của Visual Studio.
- **Ưu điểm:** đội ngũ đã có kinh nghiệm và đang vận hành dự án Flutter; phát triển giao diện nhanh; phần gắn với Windows gọi trực tiếp API qua .NET, không phụ thuộc plugin Flutter nhỏ; lõi .NET dùng lại được nếu chuyển sang WinUI 3.
- **Nhược điểm:** hai ngôn ngữ và hai bộ công cụ build; thêm lớp FFI (quản lý bộ nhớ, callback từ C# về Dart); lõi phải tương thích Native AOT; client Mercure viết bằng Dart; gỡ lỗi tại ranh giới Dart và .NET phức tạp hơn.
- **Cần thử sớm:** in âm thầm PDF qua DLL trong bản cài MSIX; callback sự kiện máy in từ C# về Dart; client Mercure tự nối lại khi mất mạng và qua proxy.

**Phương án 2: Flutter thuần**

- Ưu điểm: một ngôn ngữ; tận dụng kinh nghiệm Flutter của đội ngũ; quy trình build Flutter tiêu chuẩn.
- Nhược điểm: phần gắn với Windows (in âm thầm, định danh và sự kiện máy in, khoá CNG/TPM) phụ thuộc package cộng đồng nhỏ, hoặc phải tự gọi Win32 qua FFI hay viết plugin C++; client Mercure phải tự xây.

**Phương án 3: .NET WinUI 3**

- Ưu điểm: một ngôn ngữ (C#), gọi trực tiếp API Windows; client Mercure dùng HttpClient của .NET; dùng chung lõi .NET với phương án chính; đóng gói MSIX và phát hành qua Microsoft Store sẵn có.
- Nhược điểm: không tận dụng kinh nghiệm Flutter của đội; chỉ chạy trên Windows; WinUI 3 không có sẵn icon khay hệ thống (cần thư viện ngoài).

## 6. Tài liệu tham khảo

**Kết nối thời gian thực (gửi job từ server tới Connect)**

- [Mercure](https://mercure.rocks/docs) — giao thức realtime trên HTTP và Server-Sent Events, hub mã nguồn mở; hỗ trợ gửi bù sự kiện qua Last-Event-ID. Đặc tả: [The Mercure Protocol (IETF draft)](https://datatracker.ietf.org/doc/draft-dunglas-mercure/).
- [Symfony Mercure component](https://symfony.com/doc/current/mercure.html) — gửi thông báo từ backend Symfony lên hub Mercure.
- [Flutter — Windows desktop](https://docs.flutter.dev/platform-integration/windows/building) — xây dựng ứng dụng Windows bằng Flutter.
- [WinUI 3](https://learn.microsoft.com/windows/apps/winui/winui3/) — framework giao diện Windows của Microsoft cho ứng dụng .NET.

**Xác thực và ghép nối**

- [RFC 7636 — PKCE](https://www.rfc-editor.org/rfc/rfc7636) — bảo vệ mã uỷ quyền OAuth của ứng dụng cài trên máy.
- [RFC 8252 — OAuth 2.0 for Native Apps](https://www.rfc-editor.org/rfc/rfc8252) — đăng nhập qua trình duyệt hệ thống và quay về app qua deep link.
- [RFC 7523 — JWT client authentication](https://www.rfc-editor.org/rfc/rfc7523) — Connect ký JWT bằng khoá riêng để lấy access token.

**Bảo mật trên Windows**

- [DPAPI / ProtectedData (.NET)](https://learn.microsoft.com/dotnet/standard/security/how-to-use-data-protection) — mã hoá cấu hình lưu trên máy mà không phải tự quản lý khoá.
