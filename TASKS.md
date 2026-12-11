# Tasks — Leaneo Connect (Phần A) + mock API

Đã có: khung UI và bloc cho pairing, connection, printers, print_jobs, tray, diagnostics. Còn thiếu: API thật, token, Mercure, đồng bộ máy in, nhận và in job, ghép nối qua trình duyệt, toàn bộ native `windows_core` (đang là stub).

Mỗi bước làm thành một commit, gồm code app, endpoint mock tương ứng, test và docs. Sau mỗi bước chạy:

```bash
flutter analyze && flutter test && dart format --page-width 120 --set-exit-if-changed lib test
node --check mock/server.js
```

Mock không cần bảo mật hay hành vi chính xác, chỉ dùng để test app và làm ví dụ cho phía Leaneo.

## Hợp đồng API (mock và Leaneo dùng chung)

Lỗi luôn có dạng `{error, message}`. `connectId`, `jobId` là UUID do server tạo; `printerId` là SHA-256 (hex) do app tạo. Đường dẫn tương đối với `SERVER_API_URL` (đã gồm prefix, ví dụ `https://www.leaneo.com/api/connect`), gọi qua service theo nhóm (`DeviceService`, `PrintJobsService`, `PrintersService`); topic và event trong `MercureContract`.

| Endpoint | Request | Response |
| --- | --- | --- |
| `DeviceService.pair` POST `/pair` | `{code}` hoặc `{authorizationCode, codeVerifier, redirectUri}`, cùng `publicKey` và `device:{name, windowsVersion, appVersion}` | 201 `{connectId, connectName, customerName, siteName, pairedAt}`. Lỗi: 400/404/409/410 cho mã sai, 429 khi thử quá nhiều |
| `DeviceService.requestToken` POST `/token` | `{connectId, client_assertion_type, client_assertion: JWT}` | `{access_token, token_type, expires_in}`. 401 `DEVICE_REVOKED` nếu đã bị thu hồi |
| `DeviceService.unpair` POST `/unpair` (**mới**) | Bearer | 204 |
| `PrintJobsService.pendingJobIds` GET `/jobs?status=pending` (**mới**) | Bearer | `{jobs:[{id}]}` |
| `PrintJobsService.jobDetail` GET `/jobs/{jobId}` | Bearer | `{id, documentName, printerId, printerName, fileUrl, sha256, attempt, maxAttempts}` |
| `PrintJobsService.reportStatus` POST `/jobs/{jobId}/status` | `{status: printing\|printed\|failed, errorCode?, message?}` | 204. 409 nếu job đã bị huỷ |
| `PrintersService.sync` POST `/printers/sync` | `{full, printers:[{id, windowsName, status, displayName?, enabled?}]}`. Chỉ gửi `displayName`/`enabled` khi đổi ở máy | `{printers:[{id, displayName, enabled}]}`. Server giữ thay đổi sau cùng |
| Mercure `MERCURE_HUB_URL` GET SSE | `?topic=/connect/{connectId}/jobs`, Bearer, `Last-Event-ID` | `job.created` mang `{jobId}`; `printer.config_changed` mang `{printers:[...]}` hoặc `{command: refresh\|testPage, printerId}` |
| `SERVER_CONNECT_PAGE_URL` (web) | `?client_id&redirect_uri&scope&state&code_challenge&code_challenge_method=S256` | Trang chọn site, rồi chuyển về `leaneo-connect:/auth?code&state` |

- [x] Gom hợp đồng API vào code (service theo nhóm API, `MercureContract`, `pairing_constants.dart`); `config/*.env` chỉ còn `ENV`, `SERVER_API_URL` (gồm prefix `/api/connect`), `SERVER_CONNECT_PAGE_URL`, `MERCURE_HUB_URL`, `OAUTH_CLIENT_ID`. Thêm `unpair`, `pendingJobs`.
- [x] Thêm mã lỗi vào `lib/core/errors/error_codes.dart` và thông báo tương ứng trong `lib/shared/errors/error_messages.dart`: `pairingRateLimited`, `printerNotFound`, `printerDisabled`, `downloadFailed`, `checksumMismatch`, `printFailed`, `notImplemented`, `serverError`.
- [x] `ApiClient` (`lib/core/network/api_client.dart`) bọc dio: base URL, header, timeout, map lỗi sang `AppError` (lỗi riêng của endpoint truyền qua `errors`), kiểm tra body JSON; service theo nhóm và `DiagnosticsRepositoryImpl` dùng nó.
- [x] Tạo `lib/core/storage/credentials.dart` (connectId, connectName, siteName, customerName) và `credentials_store.dart`:
  - lưu file JSON trong thư mục app support (package `path_provider`);
  - mã hoá DPAPI qua `windows_core` (bước 2), có interface để test giả được.
. Native `windows_core` (C#, chỉ build và test được trên Windows)

Làm theo skill `/native`: header `src/<area>.h`, `<Area>Exports.cs`, chạy ffigen, Dart API trong `lib/src/<area>/`, cập nhật bảng Spec trong README.

- [x] **printer**: `wc_list_printers` dùng `EnumPrinters`, trả JSON `{id, name, status, isDefault}`; `id` là SHA-256 của tên driver cộng cổng hoặc mã thiết bị, không dựa theo tên. Chưa build và test trên Windows.
- [x] **printer**: `wc_wait_printer_change(timeout_ms)` dùng `FindFirstPrinterChangeNotification` (giữ handle giữa các lần gọi); Dart `WindowsPrinters.waitForChange`, app gọi trong một isolate chạy vòng lặp (bước 6). Chưa build và test trên Windows.
- [x] **printer**: `wc_print_pdf`: render PDF bằng `Windows.Data.Pdf`, vẽ ra máy in bằng GDI (`CreateDC`, `StartDoc`, `StretchDIBits`), dùng cài đặt mặc định của máy in. Chưa build và test trên Windows.
- [x] **crypto**: `wc_key_ensure`: khoá ECDSA P-256 trong CNG, ưu tiên TPM (Platform Crypto Provider), không có thì dùng Software KSP; khoá không xuất được. Chưa build và test trên Windows.
- [x] **crypto**: `wc_key_public_jwk`, `wc_key_sign(data)` (ES256), `wc_key_delete`; Dart API `WindowsKeys`. Chưa build và test trên Windows.
- [x] **protection**: `wc_protect`, `wc_unprotect` (DPAPI, base64); app dùng qua `DpapiDataProtector`, `CredentialsStore` đã đăng ký trong `di.dart`. Chưa build và test trên Windows.
- [x] Bảng mã lỗi mới trong `NativeErrors.cs` (`-2`…`-8`: tham số sai, DPAPI, khoá, máy in không tìm thấy, PDF lỗi, spooler); `NativeCall` gom try/catch của các export.
- [x] File `.csproj`: TargetFramework `net10.0-windows10.0.19041.0` (projection CsWinRT cho `Windows.Data.Pdf`). Cần kiểm tra `dotnet publish` Native AOT trên Windows.

## 3. Ghép nối bằng mã (A2, §4.1)

- [ ] `features/pairing/domain/pairing_repository.dart` và `data/pairing_repository_impl.dart`:
  - lấy khoá công khai (native) và thông tin máy, gọi `DeviceService.pair`;
  - map lỗi sang `invalidPairingCode`, `pairingRateLimited`, `noNetwork`;
  - lưu credentials.
- [ ] `PairingBloc`: trạng thái `submitting` chuyển sang `success` hoặc `failure`.
- [ ] `ConnectionBloc`: thêm `ConnectionPaired(credentials)`; lúc khởi động đọc credentials đã lưu để vào thẳng `HomePage`.
- [ ] Mock: `/api/connect/pair` trả thêm `connectName`.
- [ ] Test: repository (adapter dio giả), `bloc_test`, widget test `PairingPage`.

## 4. Token và interceptor (§4.1)

- [ ] `lib/core/auth/token_provider.dart`: ký JWT `private_key_jwt` bằng native, gọi `DeviceService.requestToken`, cache token tới khi hết hạn.
- [ ] `lib/core/network/auth_interceptor.dart`:
  - gắn Bearer vào request;
  - 401 hết hạn thì xin token mới và thử lại 1 lần;
  - `DEVICE_REVOKED` thì throw `AppError(deviceRevoked)` và phát stream `revocations`.
- [ ] Gắn interceptor vào `ApiClient` (`lib/core/network/api_client.dart`) và đăng ký trong `lib/app/di.dart`; các service không đổi.
- [ ] Test: token cache và refresh, retry khi 401.

## 5. Kết nối Mercure (A3, A7, §4.2)

- [ ] `lib/core/network/mercure/sse_parser.dart` (parser SSE thuần Dart) và `mercure_client.dart` (dio stream, header `Last-Event-ID`).
- [ ] `features/connection/domain/connection_repository.dart` và `data/connection_repository_impl.dart`:
  - vòng lặp: lấy token, subscribe topic;
  - trạng thái `connected`, `reconnecting` (backoff tăng dần, tối đa 60 s, hằng số private trong `connection_repository_impl.dart`), hoặc `failed` / `unpaired` khi bị thu hồi;
  - phát stream `events` và `reconnected`.
- [ ] `ConnectionBloc`:
  - thêm `ConnectionStarted`;
  - **Kết nối lại** khởi động lại vòng lặp;
  - **Huỷ ghép nối** gọi `DeviceService.unpair`, xoá credentials và khoá, quay về màn ghép nối.
- [ ] Mock:
  - hub SSE ở cổng 51338 (và `/.well-known/mercure` ở 8000), replay theo `Last-Event-ID`;
  - revoke thì đóng stream;
  - thêm `/api/connect/unpair`.
- [ ] Test: SSE parser, vòng lặp reconnect và backoff, `bloc_test`.

## 6. Máy in: đồng bộ và thao tác (A4, A6, B3)

- [ ] `PrintersRepositoryImpl`: lấy danh sách từ native, theo dõi thay đổi bằng `wc_wait_printer_change`.
- [ ] Đồng bộ bằng `PrintersService.sync`: thay đổi khi mất mạng được đưa vào hàng đợi; khi kết nối lại thì gửi đồng bộ toàn bộ (`full`).
- [ ] Áp dụng `printer.config_changed`; lệnh `refresh` và `testPage` từ Leaneo được thực hiện trên máy.
- [ ] **In thử**: chép `assets/print/test_page.pdf` ra thư mục tạm, in bằng `WindowsPrinting.printPdf` trong isolate, rồi xoá file tạm.
- [ ] **Xem log**: log riêng từng máy in, lưu trong bộ nhớ, tối đa N dòng (job, kết quả, lỗi, lần in thử); mở bằng dialog từ menu; bật hai mục menu đang disable.
- [ ] Mock:
  - sync merge theo nguyên tắc thay đổi sau cùng thắng;
  - `/mock/printers/:id` đổi tên / bật tắt rồi đẩy `config_changed`;
  - `/mock/printers/:id/command`.
- [ ] Test: hàng đợi sync, áp dụng config từ server, `bloc_test`.

## 7. Nhận và in job (A5, §4.2)

- [ ] `features/print_jobs/domain/print_jobs_repository.dart` và `data/print_jobs_repository_impl.dart`, lần lượt:
  1. lấy chi tiết job;
  2. báo `printing`;
  3. kiểm tra máy in tồn tại và đang bật;
  4. tải PDF vào thư mục tạm;
  5. kiểm tra SHA-256 (package `crypto`);
  6. in bằng `wc_print_pdf` trong isolate;
  7. luôn xoá file tạm;
  8. báo `printed` hoặc `failed` kèm `errorCode`.
- [ ] `PrintJobsBloc`:
  - nghe `job.created`; mỗi lần kết nối lại thì lấy job còn chờ bằng `PrintJobsService.pendingJobIds`;
  - xử lý tuần tự từng job;
  - cập nhật danh sách 20 job gần nhất và log của máy in.
- [ ] Mock:
  - `/mock/jobs` đẩy event `job.created` qua hub;
  - `GET /api/connect/jobs?status=pending`;
  - tự thử lại khi job lỗi (sau 30 s, rồi 2 phút, tối đa 3 lần; rút ngắn được bằng `MOCK_FAST_RETRY`);
  - huỷ job.
- [ ] Test: luồng in (SHA sai, máy in tắt, xoá file tạm khi lỗi), `bloc_test`.

## 8. Ghép nối qua trình duyệt (OAuth + PKCE, §4.1)

- [ ] `features/pairing/data/oauth_flow.dart`:
  - tạo PKCE S256 và `state`;
  - mở trình duyệt bằng `url_launcher`;
  - nhận deep link bằng `app_links`, kiểm tra `state`;
  - gọi `DeviceService.pair` với `authorizationCode` và `codeVerifier`.
- [ ] Bật nút **Kết nối với Leaneo qua trình duyệt** trên `PairingPage`.
- [ ] Windows: đăng ký scheme `leaneo-connect` trong HKCU khi chạy dev (`win32_registry`); thêm `protocol_activation` vào `msix_config`.
- [ ] `windows/runner/main.cpp`: nếu app đã chạy thì chuyển link sang instance đó (đoạn code mẫu của app_links, tìm theo tiêu đề cửa sổ "Leaneo Connect").
- [ ] Mock: trang `/settings/printing/connect` (chọn site, nút Kết nối, redirect kèm code); `/api/connect/pair` kiểm tra PKCE.
- [ ] Test: PKCE, kiểm tra `state`.

## 9. Tự khởi động (A7)

- [ ] Thêm `startup_task` vào `msix_config`, khởi động với tham số `--autostart`.
- [ ] `main.dart` và `TrayRepositoryImpl`: chạy với `--autostart` thì mở ẩn trong khay, không gọi `windowManager.show()`.

## 10. Dashboard mock và tài liệu

- [ ] `mock/public/index.html`: xem thiết bị, máy in, job; tạo job; đổi tên / bật tắt máy in; gửi lệnh in thử / làm mới; revoke; reset.
- [ ] `mock/README.md`: thêm hợp đồng API ở trên.
- [ ] Cập nhật mục **Current state** trong `docs/*.md`.

## Kiểm tra end-to-end (trên Windows)

Chạy `pnpm install && pnpm start` trong `mock/`, rồi chạy cấu hình launch **App: local + Mock server**. Lần lượt thử:

1. Ghép nối bằng mã hiện trên dashboard.
2. Ghép nối qua trình duyệt.
3. Thấy danh sách máy in thật.
4. Tạo job trên dashboard: máy in ra giấy, trạng thái `printed`.
5. Revoke trên dashboard: app quay về màn ghép nối.
6. Tắt mock rồi bật lại: icon chuyển cam rồi xanh, các job đang chờ được lấy bù.

Không chạy được trên macOS: build .NET, `flutter build windows`, MSIX.
