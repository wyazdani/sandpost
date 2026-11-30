import 'package:json_annotation/json_annotation.dart';

part 'message.g.dart';

@JsonSerializable()
class Message {
  final String id;
  @JsonKey(name: 'email_id')
  final String emailId;
  final String recipients;
  final String sender; // Original sender field
  final String subject;
  @JsonKey(name: 'short_text')
  final String shortText;
  @JsonKey(name: 'created_at')
  final DateTime createdAt;

  Message({
    required this.id,
    required this.emailId,
    required this.recipients,
    required this.sender,
    required this.subject,
    required this.shortText,
    required this.createdAt,
  });

  factory Message.fromJson(Map<String, dynamic> json) => _$MessageFromJson(json);

  Map<String, dynamic> toJson() => _$MessageToJson(this);

  /// Display name from `"Name" <a@b.c>` or `Name <a@b.c>`; empty for a bare
  /// address such as `a@b.c`.
  String get senderName {
    final quoted = RegExp(r'^\s*"([^"]+)"').firstMatch(sender);
    if (quoted != null) {
      return quoted.group(1)!.trim();
    }
    final unquoted = RegExp(r'^\s*([^<]+?)\s*<[^>]+>').firstMatch(sender);
    return unquoted != null ? unquoted.group(1)!.trim() : '';
  }

  /// Address from `<a@b.c>`, or the whole field when it is a bare address.
  String get senderEmail {
    final bracketed = RegExp(r'<([^>]+)>').firstMatch(sender);
    return bracketed != null ? bracketed.group(1)!.trim() : sender.trim();
  }

  /// Best single label for lists: the name when there is one, else the address.
  String get senderLabel => senderName.isNotEmpty ? senderName : senderEmail;

  /// `Name <a@b.c>` or just `a@b.c` when there is no display name.
  String get senderFull => senderName.isNotEmpty ? '$senderName <$senderEmail>' : senderEmail;
}
