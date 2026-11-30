import 'package:json_annotation/json_annotation.dart';
import 'package:sandbox/data-layer/models/message.dart';

part 'new_messages_response.g.dart';

@JsonSerializable()
class NewMessagesResponse {
  final List<Message> messages;
  final int total;

  /// Server clock at query time (polling cursor). Null for an older server.
  @JsonKey(name: 'server_time')
  final DateTime? serverTime;

  NewMessagesResponse({
    required this.messages,
    required this.total,
    this.serverTime,
  });

  factory NewMessagesResponse.fromJson(Map<String, dynamic> json) => _$NewMessagesResponseFromJson(json);

  Map<String, dynamic> toJson() => _$NewMessagesResponseToJson(this);
}
