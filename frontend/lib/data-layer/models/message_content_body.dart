import 'package:json_annotation/json_annotation.dart';

part 'message_content_body.g.dart';

/// Older stored messages (and mailparser for plain-text mails) can carry
/// `false` / `null` instead of a string. Treat anything that is not a String
/// as empty so one odd message never blanks the whole viewer.
String _stringOrEmpty(Object? value) => value is String ? value : '';

@JsonSerializable()
class MessageContentBody {
  @JsonKey(name: 'text_body', fromJson: _stringOrEmpty)
  final String textBody;
  @JsonKey(name: 'text_html', fromJson: _stringOrEmpty)
  final String textHtml;

  MessageContentBody({
    required this.textBody,
    required this.textHtml,
  });

  factory MessageContentBody.fromJson(Map<String, dynamic> json) => _$MessageContentBodyFromJson(json);

  Map<String, dynamic> toJson() => _$MessageContentBodyToJson(this);
}
