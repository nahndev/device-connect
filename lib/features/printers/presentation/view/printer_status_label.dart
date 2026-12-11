import '../../domain/printer_status.dart';

String printerStatusLabel(PrinterStatus status) => switch (status) {
  PrinterStatus.ready => 'Sẵn sàng',
  PrinterStatus.busy => 'Đang in',
  PrinterStatus.offline => 'Ngoại tuyến',
  PrinterStatus.error => 'Lỗi',
  PrinterStatus.notFound => 'Không tìm thấy',
};
