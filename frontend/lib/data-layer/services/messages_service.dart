import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:sandbox/constants/sandbox_network.dart';
import 'package:sandbox/data-layer/models/message_content.dart';
import 'package:sandbox/data-layer/models/message_content_body.dart';
import 'package:sandbox/data-layer/models/messages_response.dart';
import 'package:sandbox/data-layer/models/new_messages_response.dart';
import 'package:sandbox/data-layer/models/standard_response.dart';
import 'package:sandbox/data-layer/services/_network_service.dart';

class MessagesService {
  static dynamic _decodeJsonResponse(http.Response response) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        'HTTP ${response.statusCode}: ${response.reasonPhrase ?? 'Request failed'}',
      );
    }

    if (response.body.isEmpty) {
      throw Exception(
        'HTTP ${response.statusCode}: response body is empty',
      );
    }

    return jsonDecode(response.body);
  }

  static Future<NewMessagesResponse?> getNewMessages({
    String query = '',
    DateTime? from,
  }) async {
    try {
      final http.Response response = await NetworkService.get(
        '${SandboxNetwork.baseUrl}/messages/new'
        '?query=${Uri.encodeQueryComponent(query)}'
        '${from != null ? '&from=${Uri.encodeQueryComponent(from.toIso8601String())}' : ''}',
      );

      return NewMessagesResponse.fromJson(
        _decodeJsonResponse(response),
      );
    } catch (e, s) {
      print('MessagesService.getNewMessages error: $e');
      print(s);
    }

    return null;
  }

  static Future<MessagesResponse?> getMessages({
    required int page,
    String query = '',
    DateTime? from,
  }) async {
    try {
      final http.Response response = await NetworkService.get(
        '${SandboxNetwork.baseUrl}/messages'
        '?page=$page'
        '&query=${Uri.encodeQueryComponent(query)}'
        '${from != null ? '&from=${Uri.encodeQueryComponent(from.toIso8601String())}' : ''}',
      );

      return MessagesResponse.fromJson(
        _decodeJsonResponse(response),
      );
    } catch (e, s) {
      print('MessagesService.getMessages error: $e');
      print(s);
    }

    return null;
  }

  static Future<MessageContent?> getMessage({
    required String messageId,
  }) async {
    try {
      final http.Response response = await NetworkService.get(
        '${SandboxNetwork.baseUrl}/messages/$messageId',
      );

      return MessageContent.fromJson(
        _decodeJsonResponse(response),
      );
    } catch (e, s) {
      print('MessagesService.getMessage error: $e');
      print(s);
    }

    return null;
  }

  static Future<MessageContentBody?> getMessageContentBody({
    required String messageId,
  }) async {
    try {
      final http.Response response = await NetworkService.get(
        '${SandboxNetwork.baseUrl}/messages/$messageId/content',
      );

      return MessageContentBody.fromJson(
        _decodeJsonResponse(response),
      );
    } catch (e, s) {
      print('MessagesService.getMessageContentBody error: $e');
      print(s);
    }

    return null;
  }

  static Future<Uint8List?> getMessageAttachmentContentBody({
    required String messageAttachmentId,
  }) async {
    try {
      final http.Response response = await NetworkService.get(
        '${SandboxNetwork.baseUrl}/attachments/$messageAttachmentId/content',
      );

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception(
          'HTTP ${response.statusCode}: '
          '${response.reasonPhrase ?? 'Request failed'}',
        );
      }

      return response.bodyBytes;
    } catch (e, s) {
      print(
        'MessagesService.getMessageAttachmentContentBody error: $e',
      );
      print(s);
    }

    return null;
  }

  static Future<StandardResponse?> deleteMessage({
    required String messageId,
  }) async {
    try {
      final http.Response response = await NetworkService.delete(
        '${SandboxNetwork.baseUrl}/messages/$messageId',
      );

      return StandardResponse.fromJson(
        _decodeJsonResponse(response),
      );
    } catch (e, s) {
      print('MessagesService.deleteMessage error: $e');
      print(s);
    }

    return null;
  }
}
