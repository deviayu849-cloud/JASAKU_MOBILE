import 'service_item.dart';

class AiChatTurn {
  const AiChatTurn({
    required this.requestId,
    required this.message,
    required this.status,
    this.reply,
    this.services = const [],
  });

  final String requestId;
  final String message;
  final String status;
  final String? reply;
  final List<ServiceItem> services;

  factory AiChatTurn.fromJson(Map<String, dynamic> json) => AiChatTurn(
        requestId: json['request_id'] as String,
        message: json['message'] as String,
        status: json['status'] as String,
        reply: json['reply'] as String?,
        services: (json['services'] as List? ?? [])
            .map((item) => ServiceItem.fromJson(item as Map<String, dynamic>))
            .toList(),
      );
}
