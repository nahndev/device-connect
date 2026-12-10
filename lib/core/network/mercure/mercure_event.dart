import 'package:equatable/equatable.dart';

/// A Server-Sent Event received from the Mercure hub (§4.2).
class MercureEvent extends Equatable {
  const MercureEvent({required this.id, required this.type, required this.data});

  /// Sent back as `Last-Event-ID` on reconnect so the hub replays missed events.
  final String id;
  final String type;
  final String data;

  @override
  List<Object?> get props => [id, type, data];
}
