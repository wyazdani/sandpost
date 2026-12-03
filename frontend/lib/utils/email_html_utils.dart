// Pure helpers for showing an email's HTML inside a sandboxed iframe.
// No web APIs here so they can be unit-tested.

/// Normalises a Content-ID for comparison: strips angle brackets and
/// whitespace, URL-decodes, lower-cases. `<Logo%40x>` == `logo@x`.
String normalizeCid(String cid) {
  var value = cid.trim();
  if (value.startsWith('<') && value.endsWith('>')) {
    value = value.substring(1, value.length - 1);
  }
  try {
    value = Uri.decodeComponent(value);
  } catch (_) {
    // keep as-is if it is not valid percent-encoding
  }
  return value.trim().toLowerCase();
}

// `cid:` followed by anything up to a quote, whitespace, `)`, `<`, `>` or `\`.
final RegExp _cidReference = RegExp(r'''cid:([^\s"'<>)\\]+)''', caseSensitive: false);

/// The (normalised) Content-IDs the HTML refers to as `cid:...`.
Set<String> referencedCids(String html) {
  return _cidReference.allMatches(html).map((match) => normalizeCid(match.group(1)!)).toSet();
}

/// Replaces `cid:` references with the URLs in [cidToUrl] (keys normalised).
/// References with no entry are left untouched.
String replaceCidReferences(String html, Map<String, String> cidToUrl) {
  if (cidToUrl.isEmpty) {
    return html;
  }
  return html.replaceAllMapped(_cidReference, (match) {
    final String? url = cidToUrl[normalizeCid(match.group(1)!)];
    return url ?? match.group(0)!;
  });
}

// <meta http-equiv="refresh" ...> would let a mail redirect its own frame.
final RegExp _metaRefresh = RegExp(
  r'''<meta\b[^>]*http-equiv\s*=\s*["']?\s*refresh[^>]*>''',
  caseSensitive: false,
);

/// Content-Security-Policy placed inside the document: scripts, plugins,
/// nested frames and form posts are all off. (The iframe `sandbox` attribute
/// enforces the same from the outside; this is a second layer.)
const String emailContentSecurityPolicy = "script-src 'none'; object-src 'none'; frame-src 'none'; form-action 'none'";

final RegExp _ownLayout = RegExp(
  r'<(table|body|style|center)\b',
  caseSensitive: false,
);

/// True when the mail brings its own layout (a table, `<body>`, `<style>` or
/// `<center>` wrapper). Such a mail positions itself edge to edge, so wrapping
/// it in extra padding leaves an unwanted gap above/around its header band.
bool hasOwnLayout(String emailHtml) => _ownLayout.hasMatch(emailHtml);

/// Wraps an email's HTML in a complete document for `iframe.srcdoc`: security
/// meta tags, links opening in a new tab, and light default typography that
/// the email's own styles can override. Bare HTML (no layout of its own) gets
/// a page padding so text does not touch the edges; designed mails do not.
String buildEmailDocument(String emailHtml) {
  final String body = emailHtml.replaceAll(_metaRefresh, '');
  final String padding = hasOwnLayout(emailHtml) ? '0' : '16px';
  return '<!doctype html><html><head><meta charset="utf-8">'
      '<meta http-equiv="Content-Security-Policy" content="$emailContentSecurityPolicy">'
      '<meta name="referrer" content="no-referrer">'
      '<base target="_blank">'
      '<style>'
      'html,body{margin:0;padding:0;}'
      'body{padding:$padding;font:14px/1.5 Inter,system-ui,-apple-system,Segoe UI,Roboto,sans-serif;'
      'color:#111;overflow-wrap:anywhere;}'
      'img{max-width:100%;height:auto;}'
      '</style></head><body>$body</body></html>';
}
