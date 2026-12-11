import 'package:equatable/equatable.dart';

/// Identity of this Connect after pairing (spec §4.1). The private key stays in CNG.
class Credentials extends Equatable {
  const Credentials({
    required this.connectId,
    required this.connectName,
    required this.siteName,
    required this.customerName,
  });

  factory Credentials.fromJson(Map<String, Object?> json) => switch (json) {
    {
      'connectId': final String connectId,
      'connectName': final String connectName,
      'siteName': final String siteName,
      'customerName': final String customerName,
    } =>
      Credentials(connectId: connectId, connectName: connectName, siteName: siteName, customerName: customerName),
    _ => throw const FormatException('Invalid credentials'),
  };

  final String connectId;
  final String connectName;
  final String siteName;
  final String customerName;

  Map<String, Object?> toJson() => {
    'connectId': connectId,
    'connectName': connectName,
    'siteName': siteName,
    'customerName': customerName,
  };

  @override
  List<Object?> get props => [connectId, connectName, siteName, customerName];
}
