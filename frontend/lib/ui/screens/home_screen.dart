import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sandbox/constants/sandbox_colors.dart';
import 'package:sandbox/constants/sandbox_paddings.dart';
import 'package:sandbox/constants/sandbox_text_style.dart';
import 'package:sandbox/data-layer/providers/account_provider.dart';
import 'package:sandbox/data-layer/providers/messages_provider.dart';
import 'package:sandbox/ui/routing/sandbox_router.dart';
import 'package:sandbox/ui/screens/login_screen.dart';
import 'package:sandbox/ui/widgets/action_dialog.dart';
import 'package:sandbox/ui/widgets/content_body_widget.dart';
import 'package:sandbox/ui/widgets/keboard_shortcuts_tooltip.dart';
import 'package:sandbox/ui/widgets/message_tile.dart';
import 'package:sandbox/ui/widgets/sandbox_button.dart';
import 'package:sandbox/ui/widgets/sandbox_icon_button.dart';
import 'package:sandbox/ui/widgets/sandbox_text_field.dart';

class HomeScreen extends StatefulWidget {
  static const String routeName = 'home';
  static const String routePath = '/home';

  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final ScrollController _scrollController;
  late final Timer _timer;
  Timer? _searchDebounce;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await context.read<MessagesProvider>().getMessages();
    });
    _timer = Timer.periodic(const Duration(seconds: 20), (timer) {
      context.read<MessagesProvider>().getNewMessages();
    });
    _scrollController = ScrollController();
    _scrollController.addListener(() {
      if (!_scrollController.hasClients) {
        return;
      }
      final ScrollPosition position = _scrollController.position;

      // Load the next page when near the bottom. Exact equality
      // (pixels == maxScrollExtent) is unreliable: scroll positions are
      // fractional with browser zoom / high-DPI screens, so "the bottom" was
      // often never hit exactly.
      if (position.pixels >= position.maxScrollExtent - _loadMoreThreshold) {
        final MessagesProvider provider = context.read<MessagesProvider>();
        if (provider.hasNextPage) {
          provider.getMessages();
        }
      }
    });
  }

  /// Pixels from the bottom at which the next page starts loading.
  static const double _loadMoreThreshold = 150;

  /// If the loaded tiles don't even fill the list (tall window, few results on
  /// the first page) there is nothing to scroll, so no scroll event would ever
  /// load more. Keep loading until the list overflows or the pages run out.
  void _loadMoreIfListDoesNotFillViewport() {
    if (!mounted || !_scrollController.hasClients) {
      return;
    }
    final MessagesProvider provider = context.read<MessagesProvider>();
    if (provider.messages.isEmpty || !provider.hasNextPage || provider.isLoading || provider.loadError != null) {
      return;
    }
    if (_scrollController.position.maxScrollExtent <= 0) {
      provider.getMessages();
    }
  }

  @override
  void dispose() {
    _timer.cancel();
    _searchDebounce?.cancel();
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SelectionArea(
      child: Scaffold(
        backgroundColor: SandboxColors.white,
        body: Row(
          children: [
            _buildMenuSection(),
            _buildBodySection(),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuSection() {
    return Container(
      width: 350,
      decoration: BoxDecoration(
        border: Border(
          right: BorderSide(
            width: 1,
            color: SandboxColors.grey2,
          ),
        ),
      ),
      child: Column(
        children: [
          _buildSearchSection(),
          _buildMessagesListSection(),
          _buildFooterSection(),
        ],
      ),
    );
  }

  Widget _buildSearchSection() {
    return Container(
      height: 60,
      padding: const EdgeInsets.only(
        left: SandboxPaddings.s,
        right: SandboxPaddings.s,
      ),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            width: 1,
            color: SandboxColors.grey2,
          ),
        ),
      ),
      child: Row(
        children: [
          Image.asset(
            'assets/images/logos/logo.png',
            width: 30,
          ),
          const SizedBox(
            width: SandboxPaddings.s,
          ),
          Expanded(
            child: SandboxTextField(
              controller: _searchController,
              trailing: Icon(
                Icons.search_rounded,
                size: 20,
              ),
              hint: 'Search...',
              onChanged: (value) {
                // Debounce: one request per pause in typing, not per keystroke.
                _searchDebounce?.cancel();
                _searchDebounce = Timer(const Duration(milliseconds: 300), () {
                  if (!mounted) return;
                  context.read<MessagesProvider>().setQuery(
                        currentQuery: value,
                      );
                });
              },
            ),
          ),
          const SizedBox(
            width: SandboxPaddings.s,
          ),
          SandboxTooltip(
            label: 'Refresh messages',
            child: SandboxIconButton(
              icon: Icons.refresh_rounded,
              onTap: () async {
                // clear() also resets the query, so reset the search box too;
                // otherwise it keeps showing a filter that is no longer applied.
                _searchDebounce?.cancel();
                _searchController.clear();
                context.read<MessagesProvider>().clear();
                await context.read<MessagesProvider>().getMessages();
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessagesListSection() {
    final MessagesProvider messagesProvider = context.watch<MessagesProvider>();
    if (messagesProvider.messages.isEmpty) {
      return Expanded(
        child: Column(
          children: [
            const SizedBox(
              height: SandboxPaddings.xm,
            ),
            Center(
              child: _buildEmptyListMessage(messagesProvider),
            ),
            const Spacer(),
          ],
        ),
      );
    } else {
      // After layout: does the list overflow? If not, fetch the next page.
      WidgetsBinding.instance.addPostFrameCallback((_) => _loadMoreIfListDoesNotFillViewport());

      return Expanded(
        child: ScrollConfiguration(
          behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
          child: ListView.builder(
            controller: _scrollController,
            itemBuilder: (context, index) {
              return MessageTile(
                index: index,
                message: context.read<MessagesProvider>().messages[index],
              );
            },
            itemCount: context.watch<MessagesProvider>().messages.length,
          ),
        ),
      );
    }
  }

  /// What to show in place of the list when there are no messages: an error
  /// with a Retry button, a loading hint, or the plain "nothing found".
  Widget _buildEmptyListMessage(MessagesProvider provider) {
    if (provider.loadError != null) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            provider.loadError!,
            style: SandboxTextStyle.bodyMedium.copyWith(
              color: SandboxColors.red,
            ),
          ),
          const SizedBox(
            height: SandboxPaddings.s,
          ),
          SandboxButton(
            label: 'Retry',
            fillColor: SandboxColors.blue,
            labelColor: SandboxColors.white,
            onTap: () async {
              final MessagesProvider messages = context.read<MessagesProvider>();
              messages.clear(clearQuery: false);
              await messages.getMessages();
            },
          ),
        ],
      );
    }

    return Text(
      provider.isLoading ? 'Loading...' : 'Nothing found...',
      style: SandboxTextStyle.bodyMedium,
    );
  }

  Widget _buildFooterSection() {
    return Container(
      height: 60,
      padding: const EdgeInsets.only(
        left: SandboxPaddings.s,
        right: SandboxPaddings.s,
      ),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(
            width: 1,
            color: SandboxColors.grey2,
          ),
        ),
      ),
      child: Row(
        children: [
          SandboxButton(
            fillColor: SandboxColors.red,
            labelColor: SandboxColors.white,
            label: 'Logout',
            onTap: () async {
              final bool? isConfirmed = await ActionDialog().show(
                title: 'Logout?',
                subTitle: 'Logout ok?',
                dismissAction: 'No',
                confirmAction: 'Yes',
                negativeButtonColor: SandboxColors.red,
                negativeTitleColor: SandboxColors.white,
              );
              if (isConfirmed ?? false) {
                // Unfocus + one frame first, so SelectionArea doesn't throw
                // while the focused search field is torn down (see sandbox_app.dart).
                FocusManager.instance.primaryFocus?.unfocus();
                await WidgetsBinding.instance.endOfFrame;
                if (!mounted) return;
                await context.read<AccountProvider>().logout();
                sandboxRouter.goNamed(LoginScreen.routeName);
              }
            },
          ),
          const Spacer(),
          SandboxTooltip(
            label: 'Open documentation',
            child: SandboxIconButton(
              icon: Icons.help_outline_rounded,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBodySection() {
    return Expanded(
      child: Column(
        children: [
          _buildHeaderSection(),
          _buildContentSection(),
        ],
      ),
    );
  }

  Widget _buildHeaderSection() {
    return Container(
      height: 60,
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            width: 1,
            color: SandboxColors.grey2,
          ),
        ),
      ),
      padding: const EdgeInsets.only(
        left: SandboxPaddings.m,
        right: SandboxPaddings.m,
      ),
      child: Stack(
        children: [
          _buildViewTypeSelectorSection(),
          if (context.watch<MessagesProvider>().selectedMessageIndex != null) _buildMessageSelectorSection(),
          Align(
            alignment: Alignment.centerRight,
            child: SandboxIconButton(
              enabled: context.watch<MessagesProvider>().selectedMessage != null,
              icon: Icons.delete_rounded,
              iconColor: SandboxColors.red,
              onTap: () async {
                final bool? confirmed = await ActionDialog().show(
                  title: 'Delete this email?',
                  subTitle: 'Do you really want to delete this email?',
                  dismissAction: 'No',
                  confirmAction: 'Yes',
                  negativeButtonColor: SandboxColors.red,
                  negativeTitleColor: SandboxColors.white,
                );
                if (confirmed ?? false) {
                  await context.read<MessagesProvider>().deleteMessage(
                        messageId: context.read<MessagesProvider>().selectedMessage!.id,
                      );
                  context.read<MessagesProvider>().clear(clearQuery: false);
                  await context.read<MessagesProvider>().getMessages();
                  _scrollController.animateTo(
                    0,
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeIn,
                  );
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildViewTypeSelectorSection() {
    return Align(
      alignment: Alignment.centerLeft,
      child: Row(
        children: [
          SandboxTooltip(
            label: 'View rendered email',
            child: SandboxIconButton(
              icon: Icons.newspaper,
              iconColor: context.watch<MessagesProvider>().messageViewType == MessageViewType.rendered ? SandboxColors.blue : SandboxColors.grey3,
              onTap: () {
                context.read<MessagesProvider>().setMessageViewType(currentMessageviewType: MessageViewType.rendered);
              },
            ),
          ),
          SandboxTooltip(
            label: 'View email in plain text',
            child: SandboxIconButton(
              icon: Icons.text_format,
              iconColor: context.watch<MessagesProvider>().messageViewType == MessageViewType.text ? SandboxColors.blue : SandboxColors.grey3,
              onTap: () {
                context.read<MessagesProvider>().setMessageViewType(currentMessageviewType: MessageViewType.text);
              },
            ),
          ),
          SandboxTooltip(
            label: 'View email code',
            child: SandboxIconButton(
              icon: Icons.code,
              iconColor: context.watch<MessagesProvider>().messageViewType == MessageViewType.code ? SandboxColors.blue : SandboxColors.grey3,
              onTap: () {
                context.read<MessagesProvider>().setMessageViewType(currentMessageviewType: MessageViewType.code);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageSelectorSection() {
    return Center(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SandboxIconButton(
            enabled: context.watch<MessagesProvider>().selectedMessageIndex != 0,
            icon: Icons.arrow_back_ios_rounded,
            iconSize: 18,
            onTap: () {
              context.read<MessagesProvider>().setSelectedMessage(
                    currentSelectedMessageIndex: context.read<MessagesProvider>().selectedMessageIndex! - 1,
                  );
              _scrollController.animateTo(
                (context.read<MessagesProvider>().selectedMessageIndex!) * MessageTile.height,
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeIn,
              );
            },
          ),
          const SizedBox(
            width: SandboxPaddings.s,
          ),
          SizedBox(
            width: 80,
            child: Center(
              child: Text(
                '${(context.watch<MessagesProvider>().selectedMessageIndex ?? 0) + 1} of ${context.watch<MessagesProvider>().totalMessages}',
                style: SandboxTextStyle.labelLarge,
              ),
            ),
          ),
          const SizedBox(
            width: SandboxPaddings.s,
          ),
          SandboxIconButton(
            enabled: context.watch<MessagesProvider>().selectedMessageIndex != context.watch<MessagesProvider>().messages.length - 1,
            icon: Icons.arrow_forward_ios_rounded,
            iconSize: 18,
            onTap: () {
              context.read<MessagesProvider>().setSelectedMessage(
                    currentSelectedMessageIndex: context.read<MessagesProvider>().selectedMessageIndex! + 1,
                  );
              _scrollController.animateTo(
                (context.read<MessagesProvider>().selectedMessageIndex!) * MessageTile.height,
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeIn,
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildContentSection() {
    return Expanded(
      child: ContentBodyWidget(),
    );
  }
}
