import 'package:flutter_test/flutter_test.dart';
import 'package:sandbox/data-layer/models/message.dart';
import 'package:sandbox/utils/message_list_utils.dart';

Message msg(String id) => Message(
      id: id,
      emailId: '<$id@example.com>',
      recipients: 'to@example.com',
      sender: 'from@example.com',
      subject: 'Subject $id',
      shortText: 'text $id',
      createdAt: DateTime.utc(2026, 11, 30),
    );

List<String> ids(List<Message> list) => list.map((m) => m.id).toList();

void main() {
  group('onlyNewMessages', () {
    test('drops messages that are already present, keeps order', () {
      final result = onlyNewMessages([msg('a'), msg('b')], [msg('c'), msg('b'), msg('d')]);
      expect(ids(result), ['c', 'd']);
    });

    test('drops duplicates inside the incoming list itself', () {
      final result = onlyNewMessages([], [msg('a'), msg('a'), msg('b')]);
      expect(ids(result), ['a', 'b']);
    });

    test('returns everything when nothing overlaps', () {
      expect(ids(onlyNewMessages([msg('a')], [msg('b'), msg('c')])), ['b', 'c']);
    });
  });

  group('prependNewMessages', () {
    test('puts new mail on top, newest first, without duplicating the overlap', () {
      // a poll whose cursor overlaps: "b" is already known
      final result = prependNewMessages([msg('b'), msg('a')], [msg('d'), msg('c'), msg('b')]);
      expect(ids(result), ['d', 'c', 'b', 'a']);
    });

    test('is a no-op when everything is already known', () {
      expect(ids(prependNewMessages([msg('a'), msg('b')], [msg('a')])), ['a', 'b']);
    });
  });

  group('appendMessagePage', () {
    test('page 2 after new mail shifted the offset: repeated rows are not added twice', () {
      // 3 loaded, then 2 new mails arrive (prepended); server page 2 now starts
      // 2 rows earlier than the client expects and repeats "y" and "z".
      final loaded = [msg('n2'), msg('n1'), msg('x'), msg('y'), msg('z')];
      final page2 = [msg('y'), msg('z'), msg('w'), msg('v')];
      expect(ids(appendMessagePage(loaded, page2)), ['n2', 'n1', 'x', 'y', 'z', 'w', 'v']);
    });
  });

  group('indexOfMessageId', () {
    test('follows the message when rows are added above it', () {
      var list = [msg('a'), msg('b'), msg('c')];
      expect(indexOfMessageId(list, 'b'), 1);
      list = prependNewMessages(list, [msg('new')]);
      expect(indexOfMessageId(list, 'b'), 2); // moved down by one
    });

    test('returns null for a missing id or a null id', () {
      expect(indexOfMessageId([msg('a')], 'zzz'), isNull);
      expect(indexOfMessageId([msg('a')], null), isNull);
    });
  });
}
