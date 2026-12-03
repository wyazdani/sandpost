import 'dart:js_interop';

import 'package:flutter/widgets.dart';
import 'package:sandbox/data-layer/models/message_attachment.dart';
import 'package:sandbox/data-layer/services/messages_service.dart';
import 'package:sandbox/utils/email_html_utils.dart';
import 'package:sandbox/utils/web_files.dart';
import 'package:web/web.dart' as web;

/// Shows an email's HTML in a sandboxed `<iframe>`, so the mail renders like it
/// does in a real mail client (full CSS, `<style>` blocks, tables, `cid:` inline
/// images) without ever being able to run script or touch the app:
///  * `sandbox="allow-same-origin allow-popups ..."` with NO `allow-scripts`:
///    nothing in the mail can execute. `allow-same-origin` is only there so we
///    can measure the content height; it is safe because scripts are off.
///  * a Content-Security-Policy `<meta>` inside the document as a second layer.
///  * `cid:` images are fetched with the user's credentials and handed to the
///    frame as `blob:` URLs (an `<img>` tag cannot send the Authorization header).
class EmailHtmlView extends StatefulWidget {
  final String html;
  final List<MessageAttachment> attachments;

  /// Called with a vertical scroll amount (px) when the mouse wheel is used over
  /// the frame, so the surrounding Flutter scroll view can scroll (the browser
  /// delivers those events to the iframe, not to Flutter).
  final ValueChanged<double>? onWheelScroll;

  const EmailHtmlView({
    super.key,
    required this.html,
    this.attachments = const [],
    this.onWheelScroll,
  });

  @override
  State<EmailHtmlView> createState() => _EmailHtmlViewState();
}

class _EmailHtmlViewState extends State<EmailHtmlView> {
  static const double _minHeight = 48;

  String? _srcdoc;
  double _height = _minHeight;
  bool _disposed = false;

  final List<String> _objectUrls = [];
  web.ResizeObserver? _resizeObserver;

  @override
  void initState() {
    super.initState();
    _prepare();
  }

  /// Resolves `cid:` references, then builds the final document.
  Future<void> _prepare() async {
    final Set<String> wanted = referencedCids(widget.html);
    final Map<String, String> cidToUrl = {};

    for (final MessageAttachment attachment in widget.attachments) {
      final String key = normalizeCid(attachment.cid);
      if (key.isEmpty || !wanted.contains(key) || cidToUrl.containsKey(key)) {
        continue;
      }

      final bytes = await MessagesService.getMessageAttachmentContentBody(
        messageAttachmentId: attachment.id,
      );

      if (_disposed) {
        return;
      }

      if (bytes == null) {
        continue; // leave that image broken rather than failing the whole mail
      }

      final String url = createObjectUrl(bytes, attachment.contentType);
      _objectUrls.add(url);
      cidToUrl[key] = url;
    }

    if (_disposed) {
      return;
    }

    setState(() {
      _srcdoc = buildEmailDocument(replaceCidReferences(widget.html, cidToUrl));
    });
  }

  void _onElementCreated(Object element) {
    final web.HTMLIFrameElement iframe = element as web.HTMLIFrameElement;

    iframe.style
      ..border = '0'
      ..width = '100%'
      ..height = '100%'
      ..display = 'block'
      ..background = 'transparent';

    iframe.setAttribute('title', 'Email content');
    iframe.setAttribute('referrerpolicy', 'no-referrer');
    // No allow-scripts, no allow-forms, no allow-top-navigation.
    iframe.setAttribute(
      'sandbox',
      'allow-same-origin allow-popups allow-popups-to-escape-sandbox',
    );

    iframe.addEventListener(
      'load',
      ((web.Event _) => _onFrameLoaded(iframe)).toJS,
    );

    iframe.srcdoc = (_srcdoc ?? '').toJS;
  }

  void _onFrameLoaded(web.HTMLIFrameElement iframe) {
    if (_disposed) {
      return;
    }

    final web.Document? document = iframe.contentDocument;
    final web.HTMLElement? body = document?.body;
    if (document == null || body == null) {
      return;
    }

    void measure() {
      if (_disposed) {
        return;
      }
      final web.HTMLElement? root = document.documentElement as web.HTMLElement?;
      // A mail wider than the frame (e.g. a 700px newsletter on the "Mobile"
      // preview) gets a horizontal scrollbar inside the frame; reserve its
      // height so the frame does not also grow a vertical scrollbar.
      final double scrollbar = (root != null && root.scrollWidth > root.clientWidth) ? 17 : 0;
      final double height = (root?.scrollHeight ?? 0).toDouble() + scrollbar;
      if (height >= _minHeight && (height - _height).abs() > 1) {
        setState(() => _height = height);
      }
    }

    measure();

    // Images and fonts finish loading after `load`; keep the frame sized to its content.
    _resizeObserver?.disconnect();
    _resizeObserver = web.ResizeObserver(
      ((JSArray<web.ResizeObserverEntry> entries, web.ResizeObserver observer) => measure()).toJS,
    )..observe(body);

    // The frame swallows wheel events; pass them on so the page still scrolls.
    document.addEventListener(
      'wheel',
      ((web.WheelEvent event) {
        final double unit = event.deltaMode == 1 ? 16 : 1; // 1 = lines
        widget.onWheelScroll?.call(event.deltaY * unit);
      }).toJS,
      web.AddEventListenerOptions(passive: true),
    );
  }

  @override
  void dispose() {
    _disposed = true;
    _resizeObserver?.disconnect();
    for (final String url in _objectUrls) {
      revokeObjectUrl(url);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_srcdoc == null) {
      return const SizedBox(height: _minHeight);
    }

    return SizedBox(
      height: _height,
      child: HtmlElementView.fromTagName(
        tagName: 'iframe',
        onElementCreated: _onElementCreated,
      ),
    );
  }
}
