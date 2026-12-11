# Tasks — Leaneo Connect (Phần A) + mock API

Trạng thái: đã xong code các bước 1 đến 10 và mock. Còn lại các phần chỉ chạy được trên Windows: bước 2b, các mục "Kiểm tra trên Windows" ở bước 8 và 9, và phần kiểm tra end-to-end bên dưới.

Mỗi bước làm thành một commit, gồm code app, endpoint mock tương ứng, test và docs. Sau mỗi bước chạy:

```bash
flutter analyze && flutter test && dart format --page-width 120 --set-exit-if-changed lib test
node --check mock/server.js
```

Mock không cần bảo mật hay hành vi chính xác, chỉ dùng để test app và làm ví dụ cho phía Leaneo.

## Hợp đồng API (mock và Leaneo dùng chung)

Lỗi luôn có dạng `{error, message}` (riêng `/token` theo OAuth: `error` là mã như `invalid_client`, `DEVICE_REVOKED`). `connectId`, `jobId` là UUID do server tạo; `printerId` là SHA-256 (hex) do app tạo. Đường dẫn tương đối với `SERVER_API_URL` (đã gồm prefix, ví dụ `https://www.leaneo.com/api/connect`), gọi qua service theo nhóm (`DeviceService`, `PrintJobsService`, `PrintersService`); topic và event trong `MercureContract`.

| Endpoint | Request | Response |
| --- | --- | --- |
| `DeviceService.pair` POST `/pair` | `{code}` hoặc `{authorizationCode, codeVerifier, redirectUri}`, cùng `publicKey` và `device:{name, windowsVersion, appVersion}` | 201 `{connectId, connectName, customerName, siteName, pairedAt}`. Lỗi: 400/404/409/410 cho mã sai, 429 khi thử quá nhiều |
| `DeviceService.requestToken` POST `/token` | Form OAuth 2.0: `grant_type=client_credentials`, `client_id=<connectId>`, `client_assertion_type=urn:ietf:params:oauth:client-assertion-type:jwt-bearer`, `client_assertion=<JWT ES256>` | `{access_token, token_type, expires_in, mercure_token}`. 401 `invalid_client`, hoặc `DEVICE_REVOKED` nếu đã bị thu hồi |
| `DeviceService.unpair` POST `/unpair` (**mới**) | Bearer | 204 |
| `PrintJobsService.pendingJobIds` GET `/jobs?status=pending` (**mới**) | Bearer | `{jobs:[{id}]}` |
| `PrintJobsService.jobDetail` GET `/jobs/{jobId}` | Bearer | `{id, documentName, printerId, printerName, fileUrl, sha256, attempt, maxAttempts}` |
| `PrintJobsService.reportStatus` POST `/jobs/{jobId}/status` | `{status: printing\|printed\|failed, errorCode?, message?}` | 204; riêng `failed` trả 200 `{nextAttemptAt}` (ISO, `null` sau lần thử cuối). 409 nếu job đã bị huỷ |
| `PrintJobsService.cancel` POST `/jobs/{jobId}/cancel` (**mới**) | Bearer | 204, Leaneo không in lại job nữa. 409 `JOB_NOT_CANCELLABLE` khi job đang in hoặc đã in |
| `PrintersService.sync` POST `/printers/sync` | `{full, printers:[{id, windowsName, status, displayName?, enabled?}]}`. Chỉ gửi `displayName`/`enabled` khi đổi ở máy | `{printers:[{id, displayName, enabled}]}`. Server giữ thay đổi sau cùng |
| Mercure `MERCURE_HUB_URL` GET SSE | `?topic=/connect/{connectId}`, Bearer `mercure_token`, `Last-Event-ID` | `job.created` mang `{jobId}`; `printer.config_changed` mang `{printers:[...]}` hoặc `{command: refresh\|testPage, printerId}` |
| `SERVER_CONNECT_PAGE_URL` (web) | `?client_id&redirect_uri&scope&state&code_challenge&code_challenge_method=S256` | Trang chọn site, rồi chuyển về `leaneo-connect:/auth?code&state` |

JWT `client_assertion`: header `{alg: ES256, typ: JWT}`, claims `iss` = `sub` = `connectId`, `aud` = URL `/token`, `iat`, `exp` (60 s), `jti` (ngẫu nhiên, server từ chối khi dùng lại). `mercure_token` do Leaneo ký bằng khoá của hub, claim `mercure.subscribe = ['/connect/<connectId>']`.

## 1. Nền tảng (core)

- [x] Gom hợp đồng API vào code (service theo nhóm API, `MercureContract`, `pairing_constants.dart`); `config/*.env` chỉ còn `ENV`, `SERVER_API_URL` (gồm prefix `/api/connect`), `SERVER_CONNECT_PAGE_URL`, `MERCURE_HUB_URL`, `OAUTH_CLIENT_ID`. Thêm `unpair`, `pendingJobs`.
- [x] Thêm mã lỗi vào `lib/core/errors/error_codes.dart` và thông báo tương ứng trong `lib/shared/errors/error_messages.dart`: `pairingRateLimited`, `printerNotFound`, `printerDisabled`, `downloadFailed`, `checksumMismatch`, `printFailed`, `notImplemented`, `serverError`.
- [x] `ApiClient` (`lib/core/network/api_client.dart`) bọc dio: base URL, header, timeout, map lỗi sang `AppError` (lỗi riêng của endpoint truyền qua `errors`), kiểm tra body JSON; service theo nhóm và `DiagnosticsRepositoryImpl` dùng nó.
- [x] Tạo `lib/core/storage/credentials.dart` (connectId, connectName, siteName, customerName) và `credentials_store.dart`:
  - lưu file JSON trong thư mục app support (package `path_provider`);
  - mã hoá DPAPI qua `windows_core` (bước 2), có interface để test giả được.

## 2. Native `windows_core` (C#, chỉ build và test được trên Windows)

Làm theo skill `/native`: header `src/<area>.h`, `<Area>Exports.cs`, chạy ffigen, Dart API trong `lib/src/<area>/`, cập nhật bảng Spec trong README.

- [x] **printer**: `wc_list_printers` dùng `EnumPrinters`, trả JSON `{id, name, status, isDefault}`; `id` là SHA-256 của tên driver cộng cổng hoặc mã thiết bị, không dựa theo tên. Chưa build và test trên Windows.
- [x] **printer**: `wc_wait_printer_change(timeout_ms)` dùng `FindFirstPrinterChangeNotification` (giữ handle giữa các lần gọi); Dart `WindowsPrinters.waitForChange`, app gọi trong một isolate chạy vòng lặp (bước 6). Chưa build và test trên Windows.
- [x] **printer**: `wc_print_pdf`: render PDF bằng `Windows.Data.Pdf`, vẽ ra máy in bằng GDI (`CreateDC`, `StartDoc`, `StretchDIBits`), dùng cài đặt mặc định của máy in. Chưa build và test trên Windows.
- [x] **crypto**: `wc_key_ensure`: khoá ECDSA P-256 trong CNG, ưu tiên TPM (Platform Crypto Provider), không có thì dùng Software KSP; khoá không xuất được. Chưa build và test trên Windows.
- [x] **crypto**: `wc_key_public_jwk`, `wc_key_sign(data)` (ES256), `wc_key_delete`; Dart API `WindowsKeys`. Chưa build và test trên Windows.
- [x] **protection**: `wc_protect`, `wc_unprotect` (DPAPI, base64); app dùng qua `DpapiDataProtector`, `CredentialsStore` đã đăng ký trong `di.dart`. Chưa build và test trên Windows.
- [x] Bảng mã lỗi mới trong `NativeErrors.cs` (`-2`…`-8`: tham số sai, DPAPI, khoá, máy in không tìm thấy, PDF lỗi, spooler); `NativeCall` gom try/catch của các export.
- [x] File `.csproj`: TargetFramework `net10.0-windows10.0.19041.0` (projection CsWinRT cho `Windows.Data.Pdf`). Cần kiểm tra `dotnet publish` Native AOT trên Windows.

## 2b. Kiểm tra native trên Windows (làm khi chuyển sang máy Windows)

- [ ] `dotnet publish packages/windows_core/native/WindowsCore -c Release -r win-x64`: Native AOT build được, nhất là projection CsWinRT của `Windows.Data.Pdf` (`net10.0-windows10.0.19041.0`).
- [ ] `cd packages/windows_core && dart test`: các test `@TestOn('windows')` (common, crypto, protection, printer).
- [ ] Kiểm tra tay: khoá nằm trong TPM trên máy có TPM; in `assets/print/test_page.pdf` ra máy in thật; `waitForChange` báo khi thêm / gỡ / tắt máy in.
- [ ] `flutter run -d windows`: hook build gói DLL vào app.

## 3. Ghép nối bằng mã (A2, §4.1)

- [x] `lib/core/auth/device_key.dart` (interface: `ensure`, `publicJwk`, `sign`, `delete`) và `windows_device_key.dart` (gọi `WindowsKeys` trong `Isolate.run`, đổi `WindowsCoreException` sang `AppError`); tên khoá là hằng số; dùng chung cho bước 3 và 4, có bản giả để test.
- [x] `features/pairing/domain/pairing_repository.dart` và `data/pairing_repository_impl.dart`:
  - `DeviceKey.ensure` rồi `publicJwk`; thông tin máy: `Platform.localHostname`, `Platform.operatingSystemVersion`, `AppConfig.appVersion`;
  - gọi `DeviceService.pair` (lỗi đã là `AppError`: `invalidPairingCode`, `pairingRateLimited`, `noNetwork`…);
  - lưu credentials bằng `CredentialsStore`.
- [x] Đăng ký `DeviceService`, `DeviceKey` và repository trong `lib/app/di.dart`.
- [x] `PairingBloc`: trạng thái `submitting` chuyển sang `success` hoặc `failure`.
- [x] `ConnectionBloc`: thêm `ConnectionStarted`, `ConnectionPaired(credentials)`; `ConnectionState` thêm `customerName`; lúc khởi động đọc credentials đã lưu để vào thẳng `HomePage`.
- [x] Mock: `/api/connect/pair` trả thêm `connectName`.
- [x] Test: repository (`FakeHttpAdapter`, `DeviceKey` và `CredentialsStore` giả), `bloc_test`, widget test `PairingPage`.
- [x] Thêm `ErrorCode.deviceKeyFailed`; huỷ ghép nối tạm thời chỉ xoá credentials (gọi API và xoá khoá ở bước 5). `WindowsDeviceKey` chưa chạy thử trên Windows (bước 2b).

## 4. Token và interceptor (§4.1)

- [x] `DeviceService.requestToken` gửi form OAuth 2.0 (`grant_type=client_credentials`, `client_id`); mock `/token` nhận form và trả `mercure_token`.
- [x] `lib/core/auth/token_provider.dart`: tạo JWT (claims ở mục hợp đồng), ký bằng `DeviceKey.sign`, gọi `DeviceService.requestToken`, cache `access_token` và `mercure_token` tới 60 s trước khi hết hạn; các lời gọi đồng thời dùng chung một request; stream `revocations`.
- [x] `lib/core/network/auth_interceptor.dart` (`Interceptor` thường, không dùng `QueuedInterceptor` vì `/token` đi qua cùng Dio sẽ bị kẹt):
  - gắn Bearer vào request;
  - 401 hết hạn thì xin token mới và thử lại 1 lần;
  - `ApiClient` đã báo `AppError(deviceRevoked)`; interceptor chỉ gọi `TokenProvider.reportRevoked` (stream `revocations`).
- [x] `ApiClient.authenticate(tokens)` gắn interceptor; `TokenProvider` đăng ký trong `lib/app/di.dart` (`lazy: false`). `/pair`, `/token` và HEAD chẩn đoán gọi với `isPublic: true` nên không đi qua auth.
- [x] Test: JWT và claims, cache và refresh, dùng chung request, thu hồi; Bearer, request public, retry 1 lần khi 401, `DEVICE_REVOKED` không retry, lỗi khi lấy token giữ đúng mã.

## 5. Kết nối Mercure (A3, A7, §4.2)

- [x] `lib/core/network/mercure/sse_parser.dart` (parser SSE thuần Dart) và `mercure_client.dart` (dio stream, header `Last-Event-ID`).
- [x] `features/connection/domain/connection_repository.dart` và `data/connection_repository_impl.dart`:
  - vòng lặp: lấy `mercure_token`, subscribe `MercureContract.topic(connectId)`;
  - trạng thái `connected`, `reconnecting` (backoff tăng dần, tối đa 60 s, hằng số private trong `connection_repository_impl.dart`), hoặc `failed` / `unpaired` khi bị thu hồi;
  - phát stream `changes`, `events` và `connected` (sau mỗi lần kết nối lại);
  - không nhận byte nào trong 90 s (kể cả heartbeat) thì coi là mất kết nối (`MercureClient`);
  - `unauthorized` (hub trả 401/403) thì xin `mercure_token` mới.
- [x] `ConnectionBloc`:
  - `ConnectionStarted` đọc credentials qua repository rồi `start()`;
  - **Kết nối lại** khởi động lại vòng lặp;
  - **Huỷ ghép nối** gọi `DeviceService.unpair` (best effort), xoá credentials và khoá, quay về màn ghép nối;
  - bị thu hồi thì `PairingPage` hiện lý do.
- [x] Mock:
  - hub SSE ở cổng 51338 (và `/.well-known/mercure` ở 8000), replay theo `Last-Event-ID`;
  - revoke thì đóng stream;
  - thêm `/api/connect/unpair` và `/mock/publish`.
- [x] Test: SSE parser, vòng lặp reconnect và backoff, `bloc_test`.

## 6. Máy in: đồng bộ và thao tác (A4, A6, B3)

- [x] `PrintersRepositoryImpl`: lấy danh sách từ `WindowsPrinters.listJson`, theo dõi thay đổi bằng `WindowsPrinters.waitForChange` qua `PrinterPlatform` (mỗi lần gọi một `Isolate.run`, chờ tối đa 5 s); đổi `WindowsCoreException` sang `AppError`.
- [x] Đồng bộ bằng `PrintersService.sync`: thay đổi khi mất mạng được giữ lại (trong bộ nhớ); khi kết nối lại thì gửi đồng bộ toàn bộ (`full`), danh sách hoặc trạng thái đổi cũng gửi `full`. Cài đặt chưa lưu xuống máy: sau khi khởi động lại, hiện tên Windows tới lần sync đầu.
- [x] Áp dụng `printer.config_changed`; lệnh `refresh` và `testPage` từ Leaneo được thực hiện trên máy.
- [x] **In thử**: chép `assets/print/test_page.pdf` ra thư mục tạm, in bằng `WindowsPrinting.printPdf` trong isolate, rồi xoá file tạm.
- [x] **Xem log**: log riêng từng máy in, lưu trong bộ nhớ, tối đa `maxPrinterLogLines` dòng (hằng số trong `printers_constants.dart`) (job, kết quả, lỗi, lần in thử); mở bằng dialog từ menu (`PrinterLogBloc`); bật hai mục menu đang disable.
- [x] Mock:
  - sync merge theo nguyên tắc thay đổi sau cùng thắng;
  - `/mock/printers/:id` đổi tên / bật tắt rồi đẩy `config_changed` (body có `connectId`);
  - `/mock/printers/:id/command`;
  - sync trả `{printers}`, `full` đánh dấu máy in thiếu là `notFound`.
- [x] Test: hàng đợi sync, áp dụng config từ server, `bloc_test`.

## 7. Nhận và in job (A5, §4.2)

- [x] `features/print_jobs/domain/print_jobs_repository.dart` và `data/print_jobs_repository_impl.dart`, lần lượt:
  1. lấy chi tiết job;
  2. báo `printing`;
  3. kiểm tra máy in tồn tại và đang bật;
  4. tải PDF từ `fileUrl` vào thư mục tạm bằng một `Dio` riêng (link có chữ ký, có thể khác host: không gửi Bearer, không qua `ApiClient`);
  5. kiểm tra SHA-256 (package `crypto`);
  6. in bằng `PdfPrinter` (`lib/core/printing/`, dùng chung với in thử) trong isolate, đổi `WindowsCoreException` sang `AppError` (`printerNotFound`, `printFailed`…);
  7. luôn xoá file tạm;
  8. báo `printed` hoặc `failed` kèm `errorCode`; 409 (job đã bị huỷ) thì dừng, không báo `failed` (thêm `ErrorCode.jobCancelled`).
- [x] Hàng đợi trong `PrintJobsRepositoryImpl` (không nằm trong bloc):
  - nghe `job.created`; mỗi lần kết nối lại thì lấy job còn chờ bằng `PrintJobsService.pendingJobIds`;
  - xử lý tuần tự từng job, một id chỉ vào hàng đợi một lần khi đang chờ / đang in;
  - ghi log của máy in; `PrintJobsBloc` hiện 20 job gần nhất (thêm trạng thái *Đã huỷ*).
- [x] `PrintersRepository.current` để kiểm tra máy in; job bị huỷ hiện `PrintJobStatus.cancelled`.
- [x] Mock:
  - `/mock/jobs` đẩy event `job.created` qua hub (mặc định chọn máy in đầu tiên đã sync);
  - `jobDetail` đủ trường hợp đồng;
  - `GET /api/connect/jobs?status=pending`;
  - tự thử lại khi job lỗi (sau 30 s, rồi 2 phút, tối đa 3 lần; rút ngắn được bằng `MOCK_FAST_RETRY`);
  - huỷ job (`/mock/jobs/:id/cancel`), sau đó báo trạng thái nhận 409.
- [x] Test: luồng in (SHA sai, máy in tắt, xoá file tạm khi lỗi), `bloc_test`.

## 8. Ghép nối qua trình duyệt (OAuth + PKCE, §4.1)

- [x] `features/pairing/data/oauth_flow.dart`:
  - tạo PKCE S256 và `state`;
  - mở trình duyệt bằng `url_launcher`;
  - nhận deep link bằng `app_links`, kiểm tra `state` (chờ tối đa 10 phút, có nút **Huỷ**);
  - gọi `DeviceService.pair` với `authorizationCode` và `codeVerifier`.
- [x] Bật nút **Kết nối với Leaneo qua trình duyệt** trên `PairingPage`.
- [x] Windows: đăng ký scheme `leaneo-connect` trong HKCU khi chạy dev (`win32_registry`); thêm `msix_config` (chưa có) với `protocol_activation`; identity của Store điền khi có tài khoản Partner Center.
- [x] `windows/runner/main.cpp`: `SendAppLinkToInstance()` của app_links 7.2 (tìm instance theo đường dẫn exe, không theo tiêu đề): lần chạy thứ hai chuyển link sang app đang chạy rồi thoát, nên app chỉ có một instance.
- [x] Mock: trang `/settings/printing/connect` (chọn site, nút Kết nối, redirect kèm code); `/api/connect/pair` kiểm tra PKCE.
- [x] Test: PKCE (ví dụ RFC 7636), URL mở trình duyệt, kiểm tra `state`, huỷ / lỗi, bloc, widget.
- [ ] Chạy thử trên Windows: đăng ký scheme HKCU, trình duyệt mở lại app đang chạy, ghép nối với mock (bước 2b).

## 9. Tự khởi động (A7)

- [x] Thêm `startup_task` vào `msix_config`, khởi động với tham số `--autostart`.
- [x] `main.dart` và `TrayBloc`: chạy với `--autostart` thì mở ẩn trong khay, không gọi `windowManager.show()`; chưa ghép nối thì vẫn hiện cửa sổ. Runner tạo cửa sổ ẩn (`flutter_window.cpp`), `main.dart` tự hiện khi chạy bình thường.
- [ ] Kiểm tra trên Windows: cài MSIX, đăng nhập lại thì app nằm trong khay; tắt được trong Settings > Apps > Startup; mở app lần nữa thì cửa sổ hiện lên.
- [x] Native `startup` (`windows_core`): `wc_get_startup_task_state`, `wc_set_startup_task_enabled` (MSIX `StartupTask`), lỗi `-9` khi không chạy từ gói MSIX.
- [x] Feature `startup`: công tắc **Khởi động cùng Windows** trên màn hình chính; bị khoá khi người dùng tắt trong Cài đặt Windows (kèm nút mở `ms-settings:startupapps`), khi bị policy quản lý hoặc khi chạy `flutter run`; đọc lại khi cửa sổ được mở lại.
- [x] Test: `StartupBloc`, `StartupSection`.
- [ ] Kiểm tra trên Windows: build DLL, bật / tắt công tắc rồi xem Settings > Apps > Startup; tắt trong Settings thì công tắc bị khoá.

## 10. Dashboard mock và tài liệu

- [x] `mock/public/index.html`: xem thiết bị (kèm số luồng Mercure), máy in, job; tạo / huỷ job; đổi tên / bật tắt máy in; gửi lệnh in thử / làm mới; revoke; reset.
- [x] `mock/README.md`: thêm hợp đồng API ở trên và phần dashboard.
- [x] Cập nhật mục **Current state** trong `docs/*.md`.

## Kiểm tra end-to-end (trên Windows)

Chạy `pnpm install && pnpm start` trong `mock/`, rồi chạy cấu hình launch **App: local + Mock server**. Lần lượt thử:

1. Ghép nối bằng mã hiện trên dashboard.
2. Ghép nối qua trình duyệt.
3. Thấy danh sách máy in thật.
4. Tạo job trên dashboard: máy in ra giấy, trạng thái `printed`.
5. Revoke trên dashboard: app quay về màn ghép nối.
6. Tắt mock rồi bật lại: icon chuyển cam rồi xanh, các job đang chờ được lấy bù.

Không chạy được trên macOS: build .NET, `flutter build windows`, MSIX.
