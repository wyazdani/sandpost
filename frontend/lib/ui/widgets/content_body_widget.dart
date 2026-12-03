import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sandbox/constants/sandbox_colors.dart';
import 'package:sandbox/constants/sandbox_paddings.dart';
import 'package:sandbox/constants/sandbox_text_style.dart';
import 'package:sandbox/data-layer/providers/messages_provider.dart';
import 'package:sandbox/ui/widgets/attachment_tile.dart';
import 'package:sandbox/ui/widgets/device_preview_bar.dart';
import 'package:sandbox/ui/widgets/email_html_view.dart';
import 'package:sandbox/utils/date_time_utils.dart';

/// Longest line length of the plain-text / source views, in logical px.
const double _readingMaxWidth = 820;

/// Margin around a device frame, so it never touches the pane edges.
const double _previewMargin = SandboxPaddings.lm;

/// Hosts the email frame. For Desktop it is just the full-width frame; for
/// Tablet/Mobile the mail sits in a centred, bordered "device" of that width on
/// a grey canvas (shrinking when the pane is narrower than the device).
class _PreviewCanvas extends StatelessWidget {
  final double? deviceWidth;
  final Widget child;

  const _PreviewCanvas({
    required this.deviceWidth,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final bool framed = deviceWidth != null;

    return Container(
      width: double.infinity,
      color: framed ? SandboxColors.grey1.withOpacity(0.35) : null,
      padding: framed ? const EdgeInsets.all(_previewMargin) : EdgeInsets.zero,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final double available = constraints.maxWidth;
          // +2 for the 1px border on each side, so the mail itself is exactly
          // [deviceWidth] wide (media queries then see the real device width).
          final double wanted = framed ? deviceWidth! + 2 : available;
          final double width = wanted < available ? wanted : available;
          // The pane is narrower than the device: the preview is shrunk, which
          // would silently misreport the layout, so say so.
          final bool shrunk = framed && width < wanted;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Always the first slot (empty when not shrunk) so the frame below
              // keeps its position, and with it the iframe's state.
              shrunk
                  ? Padding(
                      padding: const EdgeInsets.only(bottom: SandboxPaddings.xm),
                      child: Text(
                        'Window too narrow for ${deviceWidth!.round()} px: previewing at ${(width - 2).round()} px',
                        textAlign: TextAlign.center,
                        style: SandboxTextStyle.bodySmall.copyWith(color: SandboxColors.red),
                      ),
                    )
                  : const SizedBox.shrink(),
              Container(
                width: width,
                clipBehavior: framed ? Clip.antiAlias : Clip.none,
                decoration: framed
                    ? BoxDecoration(
                        color: SandboxColors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: SandboxColors.grey2),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x14000000),
                            blurRadius: 18,
                            offset: Offset(0, 6),
                          ),
                        ],
                      )
                    : null,
                child: child,
              ),
            ],
          );
        },
      ),
    );
  }
}

class ContentBodyWidget extends StatefulWidget {
  const ContentBodyWidget({super.key});

  @override
  State<ContentBodyWidget> createState() => _ContentBodyWidgetState();
}

class _ContentBodyWidgetState extends State<ContentBodyWidget> {
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  /// The email iframe receives mouse-wheel events itself; it forwards them here
  /// so scrolling over the mail body still scrolls the whole pane.
  void _scrollBy(double delta) {
    if (!_scrollController.hasClients) {
      return;
    }
    final ScrollPosition position = _scrollController.position;
    _scrollController.jumpTo(
      (position.pixels + delta).clamp(position.minScrollExtent, position.maxScrollExtent),
    );
  }

  /// The Desktop/Tablet/Mobile switch only makes sense for a rendered HTML mail.
  bool get _showsDevicePreview {
    final provider = context.read<MessagesProvider>();
    return provider.messageViewType == MessageViewType.rendered &&
        provider.contentError == null &&
        (provider.messageContentBody?.textHtml.trim().isNotEmpty ?? false);
  }

  @override
  Widget build(BuildContext context) {
    // Watched here so the bar appears/disappears with the view type.
    context.watch<MessagesProvider>();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_showsDevicePreview) const DevicePreviewBar(),
        Expanded(
          child: SingleChildScrollView(
            controller: _scrollController,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildContentBodyHeaderSection(),
                SelectionArea(child: _buildContentBodySection()),
                if (context.read<MessagesProvider>().messageContent?.attachments.isNotEmpty ?? false) _buildAttachmentsSection(),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildContentBodyHeaderSection() {
    return Container(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            width: 1,
            color: SandboxColors.grey2,
          ),
        ),
      ),
      padding: const EdgeInsets.all(SandboxPaddings.m),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Expanded + ellipsis: a long sender no longer runs into the date.
              Expanded(
                child: Text(
                  context.read<MessagesProvider>().selectedMessage?.senderFull ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: SandboxTextStyle.bodyMedium.copyWith(
                    color: SandboxColors.grey3,
                  ),
                ),
              ),
              const SizedBox(width: SandboxPaddings.m),
              Text(
                DateTimeUtils.localizeDateTime(
                  context: context,
                  dateTime: context.read<MessagesProvider>().selectedMessage?.createdAt,
                ),
                style: SandboxTextStyle.bodySmall.copyWith(
                  color: SandboxColors.grey3,
                ),
              ),
            ],
          ),
          const SizedBox(
            height: SandboxPaddings.xs,
          ),
          Text(
            context.read<MessagesProvider>().selectedMessage?.subject ?? '',
            style: SandboxTextStyle.titleLarge,
          ),
        ],
      ),
    );
  }

  Widget _buildContentBodySection() {
    final String? contentError = context.watch<MessagesProvider>().contentError;
    if (contentError != null) {
      return Padding(
        padding: const EdgeInsets.all(SandboxPaddings.m),
        child: Text(
          contentError,
          style: SandboxTextStyle.bodyMedium.copyWith(
            color: SandboxColors.red,
          ),
        ),
      );
    }

    switch (context.watch<MessagesProvider>().messageViewType) {
      case MessageViewType.rendered:
        return _buildContentBodyHtmlSection();
      case MessageViewType.text:
        return _buildContentBodyTextSection();
      case MessageViewType.code:
        return _buildContentBodyCodeSection();
    }
  }

  Widget _buildContentBodyHtmlSection() {
    final provider = context.read<MessagesProvider>();
    final body = provider.messageContentBody;

    if (body == null) {
      return const SizedBox.shrink();
    }

    // Plain-text mails have no HTML part: show the text instead of a blank pane.
    if (body.textHtml.trim().isEmpty) {
      return _buildContentBodyTextSection();
    }

    final PreviewDevice device = context.watch<MessagesProvider>().previewDevice;

    return _PreviewCanvas(
      deviceWidth: device.width,
      child: EmailHtmlView(
        // A fresh frame per message (the document is set once when it is created).
        // The same widget (not a new one) is reused when only the device changes.
        key: ValueKey(provider.selectedMessage?.id),
        html: body.textHtml,
        attachments: provider.messageContent?.attachments ?? const [],
        onWheelScroll: _scrollBy,
      ),
    );
  }

  /// Plain text / source views: left-aligned, with a line length that stays
  /// readable on wide panes, and the same side margin as the header above.
  Widget _buildReadingColumn(Widget child) {
    return Align(
      alignment: Alignment.topLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _readingMaxWidth),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: SandboxPaddings.m,
            vertical: SandboxPaddings.lm,
          ),
          child: child,
        ),
      ),
    );
  }

  Widget _buildContentBodyTextSection() {
    return _buildReadingColumn(
      Text(
        context.read<MessagesProvider>().messageContentBody?.textBody ?? '',
        style: SandboxTextStyle.bodyMedium,
      ),
    );
  }

  Widget _buildContentBodyCodeSection() {
    return _buildReadingColumn(
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(SandboxPaddings.m),
        decoration: BoxDecoration(
          color: SandboxColors.grey1.withOpacity(0.35),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: SandboxColors.grey2),
        ),
        child: Text(
          context.read<MessagesProvider>().messageContentBody?.textHtml ?? '',
          style: SandboxTextStyle.bodySmall,
        ),
      ),
    );
  }

  Widget _buildAttachmentsSection() {
    return Container(
      padding: const EdgeInsets.all(SandboxPaddings.m),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(
            width: 1,
            color: SandboxColors.grey2,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Attachments',
                style: SandboxTextStyle.titleLarge,
              ),
            ],
          ),
          const SizedBox(
            height: SandboxPaddings.s,
          ),
          Wrap(
            children: (context.read<MessagesProvider>().messageContent?.attachments ?? [])
                .map(
                  (attachment) => AttachmentTile(
                    attachment: attachment,
                  ),
                )
                .toList(),
          )
        ],
      ),
    );
  }
}
