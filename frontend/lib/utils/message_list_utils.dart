import 'package:sandbox/data-layer/models/message.dart';

/// The messages in [incoming] whose id is not already in [existing], in their
/// original order. Also drops duplicates inside [incoming] itself.
///
/// The API pages by offset and new mail shifts every row down, so a later page
/// (or a poll that overlaps its cursor) can legitimately repeat a message the
/// client already has.
List<Message> onlyNewMessages(List<Message> existing, List<Message> incoming) {
  final Set<String> known = existing.map((message) => message.id).toSet();
  return incoming.where((message) => known.add(message.id)).toList();
}

/// New mail goes on top (the list is newest first).
List<Message> prependNewMessages(List<Message> existing, List<Message> incoming) {
  return [...onlyNewMessages(existing, incoming), ...existing];
}

/// A further page goes at the bottom.
List<Message> appendMessagePage(List<Message> existing, List<Message> incoming) {
  return [...existing, ...onlyNewMessages(existing, incoming)];
}

/// Position of the message with [id] in [messages], or null when it is not
/// there (or [id] is null). Used to keep the selection index in step with the
/// list when rows are added above it.
int? indexOfMessageId(List<Message> messages, String? id) {
  if (id == null) {
    return null;
  }
  final int index = messages.indexWhere((message) => message.id == id);
  return index < 0 ? null : index;
}
