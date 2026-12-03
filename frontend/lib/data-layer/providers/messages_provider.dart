import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:sandbox/data-layer/models/message.dart';
import 'package:sandbox/data-layer/models/message_attachment.dart';
import 'package:sandbox/data-layer/models/message_content.dart';
import 'package:sandbox/data-layer/models/message_content_body.dart';
import 'package:sandbox/data-layer/models/messages_response.dart';
import 'package:sandbox/data-layer/models/new_messages_response.dart';
import 'package:sandbox/data-layer/models/standard_response.dart';
import 'package:sandbox/data-layer/services/messages_service.dart';
import 'package:sandbox/utils/message_list_utils.dart';
import 'package:sandbox/utils/web_files.dart';

enum MessageViewType { rendered, text, code }

/// Width the rendered email is previewed at. [width] is null for "use the whole pane".
enum PreviewDevice {
  desktop('Desktop', null),
  tablet('Tablet', 768),
  mobile('Mobile', 375);

  const PreviewDevice(this.label, this.width);

  final String label;
  final double? width;
}

class MessagesProvider extends ChangeNotifier {
  bool isLoading = false;

  List<Message> messages = [];
  int totalMessages = 0;

  /// Polling cursor: the SERVER's clock from the last successful list/poll
  /// response (never the browser clock, which can be skewed).
  DateTime? lastRequest;

  MessageViewType messageViewType = MessageViewType.rendered;

  /// A viewing preference: it stays the same while moving between messages.
  PreviewDevice previewDevice = PreviewDevice.desktop;

  String? query;

  int? selectedMessageIndex;
  Message? selectedMessage;

  MessageContent? messageContent;
  MessageContentBody? messageContentBody;

  /// Set when the message list could not be loaded (shown when the list is empty).
  String? loadError;

  /// Set when the selected message's content could not be loaded.
  String? contentError;

  int page = 1;
  bool hasNextPage = true;

  /// Version (see [_requestVersion]) of the in-flight list request, if any.
  /// Keyed by version rather than a plain bool so a request for a NEW query or
  /// refresh is never dropped just because an older one is still running.
  int? _messagesInFlightVersion;
  bool _newMessagesRequestInProgress = false;

  int _requestVersion = 0;

  void setMessageViewType({
    required MessageViewType currentMessageviewType,
  }) {
    messageViewType = currentMessageviewType;
    notifyListeners();
  }

  void setPreviewDevice(PreviewDevice device) {
    if (previewDevice == device) {
      return;
    }
    previewDevice = device;
    notifyListeners();
  }

  void setQuery({
    String? currentQuery,
  }) {
    final newQuery = currentQuery ?? '';

    if (query == newQuery) {
      return;
    }

    query = newQuery;

    page = 1;
    hasNextPage = true;

    selectedMessageIndex = null;
    selectedMessage = null;
    messageContent = null;
    messageContentBody = null;
    contentError = null;

    _requestVersion++;

    getMessages();
  }

  /// Keeps [selectedMessageIndex] pointing at [selectedMessage] after the list
  /// changed (e.g. new mail was added above it).
  void _syncSelectionIndex() {
    selectedMessageIndex = indexOfMessageId(messages, selectedMessage?.id);
  }

  Future<void> setSelectedMessage({
    required int currentSelectedMessageIndex,
  }) async {
    if (currentSelectedMessageIndex < 0 ||
        currentSelectedMessageIndex >= messages.length) {
      return;
    }

    selectedMessageIndex = currentSelectedMessageIndex;
    selectedMessage = messages[currentSelectedMessageIndex];

    // Don't keep showing the previous mail's body while the new one loads.
    messageContent = null;
    messageContentBody = null;
    contentError = null;

    notifyListeners();

    await getMessageContent(
      messageId: selectedMessage!.id,
    );

    await getMessageContentBody();
  }

  Future<void> getNewMessages() async {
    if (_newMessagesRequestInProgress) {
      return;
    }

    if (_messagesInFlightVersion != null) {
      return;
    }

    // No baseline from the server yet (nothing loaded / just cleared).
    final DateTime? cursor = lastRequest;
    if (cursor == null) {
      return;
    }

    _newMessagesRequestInProgress = true;

    final int requestVersion = _requestVersion;

    try {
      isLoading = true;
      notifyListeners();

      final NewMessagesResponse? response =
          await MessagesService.getNewMessages(
        query: query ?? '',
        from: cursor,
      );

      // Query changed / list was refreshed while polling: drop this result.
      if (requestVersion != _requestVersion) {
        return;
      }

      if (response != null) {
        if (response.messages.isNotEmpty) {
          // De-duplicated: the cursor is inclusive, so the boundary message can
          // come back again. New rows go above the selection, so re-find it.
          messages = prependNewMessages(messages, response.messages);
          _syncSelectionIndex();
        }

        totalMessages = response.total;

        // Advance the cursor ONLY on success, using the server's clock, so a
        // failed poll can never skip over mail.
        lastRequest = response.serverTime ?? DateTime.now().toUtc();
      }

      if (selectedMessage == null && messages.isNotEmpty) {
        await setSelectedMessage(
          currentSelectedMessageIndex: 0,
        );
      }

      notifyListeners();
    } catch (e, s) {
      debugPrint('getNewMessages error: $e');
      debugPrint('$s');

      // IMPORTANT:
      // Never clear existing messages when polling fails.
    } finally {
      _newMessagesRequestInProgress = false;
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> getMessages() async {
    final int requestVersion = _requestVersion;

    // Same version already loading (e.g. repeated scroll events): skip.
    // A different version means the query/refresh changed: start a new request;
    // the older one will discard its own result when it finishes.
    if (_messagesInFlightVersion == requestVersion) {
      return;
    }

    _messagesInFlightVersion = requestVersion;

    final int requestedPage = page;
    final String requestedQuery = query ?? '';

    try {
      isLoading = true;
      notifyListeners();

      final MessagesResponse? response =
          await MessagesService.getMessages(
        page: requestedPage,
        query: requestedQuery,
      );

      // Request became stale while another search/request was started.
      if (requestVersion != _requestVersion) {
        return;
      }

      if (response == null) {
        debugPrint(
          'getMessages returned null. Existing messages will NOT be cleared.',
        );

        loadError = 'Could not load messages.';

        return;
      }

      loadError = null;

      totalMessages = response.total;
      hasNextPage = response.hasNextPage;

      if (requestedPage == 1) {
        messages = response.messages;

        selectedMessageIndex = null;
        selectedMessage = null;
        messageContent = null;
        messageContentBody = null;
        contentError = null;
      } else {
        // Rows can repeat when new mail shifted the server's paging offset.
        messages = appendMessagePage(messages, response.messages);
        _syncSelectionIndex();
      }

      page = requestedPage + 1;

      // Server clock = the cursor for the next poll.
      lastRequest = response.serverTime ?? DateTime.now().toUtc();

      if (selectedMessage == null && messages.isNotEmpty) {
        await setSelectedMessage(
          currentSelectedMessageIndex: 0,
        );
      }

      notifyListeners();
    } catch (e, s) {
      debugPrint('getMessages error: $e');
      debugPrint('$s');

      loadError = 'Could not load messages.';

      // IMPORTANT:
      // Never replace messages with [] because of a failed request.
    } finally {
      // Only the request that still owns the slot may release it; a stale one
      // must not clear the flag of the newer request that replaced it.
      if (_messagesInFlightVersion == requestVersion) {
        _messagesInFlightVersion = null;
        isLoading = false;
      }
      notifyListeners();
    }
  }

  Future<void> getMessageContent({
    required String messageId,
  }) async {
    try {
      isLoading = true;
      notifyListeners();

      final MessageContent? content = await MessagesService.getMessage(
        messageId: messageId,
      );

      // The user moved on to another message while this was loading.
      if (selectedMessage?.id != messageId) {
        return;
      }

      messageContent = content;

      if (content == null) {
        contentError = 'Could not load this message.';
      }

      notifyListeners();
    } catch (e, s) {
      debugPrint('getMessageContent error: $e');
      debugPrint('$s');
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> getMessageContentBody() async {
    final String messageId = selectedMessage?.id ?? '';

    try {
      isLoading = true;
      notifyListeners();

      final MessageContentBody? body =
          await MessagesService.getMessageContentBody(
        messageId: messageId,
      );

      // The user moved on to another message while this was loading.
      if (selectedMessage?.id != messageId) {
        return;
      }

      messageContentBody = body;

      if (body == null) {
        contentError = 'Could not load this message.';
      }

      notifyListeners();
    } catch (e, s) {
      debugPrint('getMessageContentBody error: $e');
      debugPrint('$s');
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  /// Saves the attachment through the browser. Returns false when it could not
  /// be fetched or saved, so the caller can tell the user.
  Future<bool> downloadMessageAttachment(
    MessageAttachment attachment,
  ) async {
    try {
      final Uint8List? bytes =
          await MessagesService.getMessageAttachmentContentBody(
        messageAttachmentId: attachment.id,
      );

      if (bytes == null) {
        return false;
      }

      saveBytesAsFile(
        bytes,
        attachment.filename.isEmpty ? 'attachment' : attachment.filename,
        attachment.contentType,
      );

      return true;
    } catch (e, s) {
      debugPrint('downloadMessageAttachment error: $e');
      debugPrint('$s');
      return false;
    }
  }

  Future<void> deleteMessage({
    required String messageId,
  }) async {
    try {
      isLoading = true;
      notifyListeners();

      final StandardResponse? response =
          await MessagesService.deleteMessage(
        messageId: messageId,
      );

      if (response?.success ?? false) {
        messages.removeWhere(
          (message) => message.id == messageId,
        );

        if (selectedMessage?.id == messageId) {
          selectedMessageIndex = null;
          selectedMessage = null;
          messageContent = null;
          messageContentBody = null;
          contentError = null;
        }

        if (messages.isNotEmpty) {
          selectedMessageIndex = 0;
          selectedMessage = messages.first;

          await getMessageContent(
            messageId: selectedMessage!.id,
          );

          await getMessageContentBody();
        }
      }

      notifyListeners();
    } catch (e, s) {
      debugPrint('deleteMessage error: $e');
      debugPrint('$s');
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  void clear({
    bool clearQuery = true,
  }) {
    _requestVersion++;

    isLoading = false;

    messages = [];

    totalMessages = 0;

    lastRequest = null;

    messageViewType =
        MessageViewType.rendered;

    if (clearQuery) {
      query = null;
    }

    selectedMessageIndex = null;
    selectedMessage = null;

    messageContent = null;
    messageContentBody = null;

    loadError = null;
    contentError = null;

    page = 1;
    hasNextPage = true;

    notifyListeners();
  }
}
