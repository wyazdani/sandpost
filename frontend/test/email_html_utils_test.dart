import 'package:flutter_test/flutter_test.dart';
import 'package:sandbox/utils/email_html_utils.dart';

void main() {
  group('normalizeCid', () {
    test('strips angle brackets, url-decodes and lower-cases', () {
      expect(normalizeCid('<Logo%40Sandpost>'), 'logo@sandpost');
      expect(normalizeCid('  logo@x  '), 'logo@x');
    });

    test('keeps invalid percent-encoding as-is instead of throwing', () {
      expect(normalizeCid('100%zz'), '100%zz');
    });
  });

  group('referencedCids', () {
    test('finds cid: references in src, background and css url()', () {
      const html = '<img src="cid:a@x"><td background=\'cid:B@x\'></td>'
          '<div style="background:url(cid:c@x)"></div><a href="https://e.com/cid:no">x</a>';
      // the last one is also "cid:" text inside a URL path; harmless extra, it just has no attachment
      expect(referencedCids(html), containsAll(['a@x', 'b@x', 'c@x']));
    });

    test('returns an empty set when there are none', () {
      expect(referencedCids('<p>hello</p>'), isEmpty);
    });
  });

  group('replaceCidReferences', () {
    test('replaces known cids case-insensitively and leaves unknown ones alone', () {
      const html = '<img src="cid:Logo@x"><img src="cid:other@x">';
      final result = replaceCidReferences(html, {'logo@x': 'blob:http://h/abc'});
      expect(result, '<img src="blob:http://h/abc"><img src="cid:other@x">');
    });

    test('works inside css url() and with url-encoded ids', () {
      final result = replaceCidReferences(
        '<div style="background:url(cid:logo%40x)"></div>',
        {'logo@x': 'blob:u'},
      );
      expect(result, '<div style="background:url(blob:u)"></div>');
    });

    test('is a no-op for an empty map', () {
      const html = '<img src="cid:a">';
      expect(replaceCidReferences(html, {}), html);
    });
  });

  group('buildEmailDocument', () {
    test('wraps the mail in a full document with the security meta tags', () {
      final doc = buildEmailDocument('<p>hi</p>');
      expect(doc, startsWith('<!doctype html>'));
      expect(doc, contains('Content-Security-Policy'));
      expect(doc, contains("script-src 'none'"));
      expect(doc, contains('<base target="_blank">'));
      expect(doc, contains('<body'));
      expect(doc, contains('<p>hi</p></body></html>'));
    });

    test('strips meta refresh redirects (any quoting/case)', () {
      for (final tag in [
        '<meta http-equiv="refresh" content="0;url=https://evil.example">',
        "<meta content='0;url=x' HTTP-EQUIV='Refresh'>",
        '<META http-equiv=refresh content="1">',
      ]) {
        final doc = buildEmailDocument('$tag<p>x</p>');
        expect(doc.toLowerCase(), isNot(contains('http-equiv="refresh"')), reason: tag);
        expect(doc.toLowerCase(), isNot(contains('refresh')), reason: tag);
        expect(doc, contains('<p>x</p>'));
      }
    });

    test('keeps other meta tags and the mail content intact', () {
      final doc = buildEmailDocument('<meta name="viewport" content="width=device-width"><h1>T</h1>');
      expect(doc, contains('name="viewport"'));
      expect(doc, contains('<h1>T</h1>'));
    });

    test('bare HTML gets page padding, a mail with its own layout does not', () {
      expect(buildEmailDocument('<p>hi</p>'), contains('body{padding:16px;'));
      expect(
        buildEmailDocument('<table width="600"><tr><td>x</td></tr></table>'),
        contains('body{padding:0;'),
      );
    });
  });

  group('hasOwnLayout', () {
    test('detects table / body / style / center wrappers (any case)', () {
      expect(hasOwnLayout('<TABLE><tr><td>x</td></tr></TABLE>'), isTrue);
      expect(hasOwnLayout('<body bgcolor="#eee"><p>x</p></body>'), isTrue);
      expect(hasOwnLayout('<style>p{color:red}</style><p>x</p>'), isTrue);
      expect(hasOwnLayout('<center><p>x</p></center>'), isTrue);
    });

    test('is false for simple fragments', () {
      expect(hasOwnLayout('<p>Hello <b>there</b></p><ul><li>a</li></ul>'), isFalse);
      expect(hasOwnLayout('<div style="color:red">x</div>'), isFalse);
      expect(hasOwnLayout('<span>tablet</span>'), isFalse);
    });
  });
}
