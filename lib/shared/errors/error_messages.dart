import '../../core/errors/error_codes.dart';

/// User message for an [ErrorCode] (spec A2, A6).
String errorMessage(String code) => switch (code) {
  ErrorCode.invalidPairingCode => 'Mã không hợp lệ hoặc đã được dùng. Hãy xin mã mới từ quản trị viên Leaneo.',
  ErrorCode.pairingRateLimited => 'Bạn đã thử quá nhiều lần. Vui lòng đợi một lát rồi thử lại.',
  ErrorCode.browserPairingFailed => 'Không ghép nối được qua trình duyệt. Hãy thử lại hoặc dùng mã ghép nối.',
  ErrorCode.pairingCancelled => 'Đã huỷ ghép nối qua trình duyệt.',
  ErrorCode.noNetwork => 'Không kết nối được Internet. Kiểm tra mạng hoặc proxy.',
  ErrorCode.proxyBlocked => 'Proxy đang chặn kết nối tới Leaneo.',
  ErrorCode.invalidServerUrl => 'Sai địa chỉ máy chủ Leaneo.',
  ErrorCode.serverError => 'Máy chủ Leaneo đang gặp sự cố. Vui lòng thử lại sau.',
  ErrorCode.unauthorized => 'Leaneo từ chối kết nối, đang thử lại.',
  ErrorCode.deviceRevoked => 'Leaneo Connect đã bị huỷ ghép nối.',
  ErrorCode.printersUnavailable => 'Không đọc được danh sách máy in của Windows.',
  ErrorCode.printerNotFound => 'Không tìm thấy máy in trên máy này.',
  ErrorCode.printerDisabled => 'Máy in đang bị tắt trong Leaneo Connect.',
  ErrorCode.downloadFailed => 'Không tải được tài liệu cần in.',
  ErrorCode.checksumMismatch => 'Tài liệu tải về không khớp, đã huỷ in.',
  ErrorCode.jobCancelled => 'Lệnh in đã bị huỷ trong Leaneo.',
  ErrorCode.jobNotCancellable => 'Lệnh in đã bắt đầu in lại, không huỷ được nữa.',
  ErrorCode.printFailed => 'Windows không in được tài liệu.',
  ErrorCode.storageFailed => 'Không lưu được thông tin ghép nối trên máy này.',
  ErrorCode.deviceKeyFailed => 'Không tạo được khoá bảo mật trên máy này.',
  ErrorCode.startupFailed => 'Không đổi được cài đặt khởi động cùng Windows.',
  ErrorCode.notImplemented => 'Chức năng này chưa được hỗ trợ.',
  _ => 'Đã xảy ra lỗi không xác định.',
};
