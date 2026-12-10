import '../../core/errors/error_codes.dart';

/// User message for an [ErrorCode] (spec A2, A6).
String errorMessage(String code) => switch (code) {
  ErrorCode.invalidPairingCode => 'Mã không hợp lệ hoặc đã được dùng. Hãy xin mã mới từ quản trị viên Leaneo.',
  ErrorCode.noNetwork => 'Không kết nối được Internet. Kiểm tra mạng hoặc proxy.',
  ErrorCode.proxyBlocked => 'Proxy đang chặn kết nối tới Leaneo.',
  ErrorCode.invalidServerUrl => 'Sai địa chỉ máy chủ Leaneo.',
  ErrorCode.deviceRevoked => 'Leaneo Connect đã bị huỷ ghép nối.',
  ErrorCode.printersUnavailable => 'Không đọc được danh sách máy in của Windows.',
  _ => 'Đã xảy ra lỗi không xác định.',
};
