// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'new_messages_response.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

NewMessagesResponse _$NewMessagesResponseFromJson(Map<String, dynamic> json) =>
    NewMessagesResponse(
      messages: (json['messages'] as List<dynamic>)
          .map((e) => Message.fromJson(e as Map<String, dynamic>))
          .toList(),
      total: (json['total'] as num).toInt(),
      serverTime: json['server_time'] == null
          ? null
          : DateTime.parse(json['server_time'] as String),
    );

Map<String, dynamic> _$NewMessagesResponseToJson(
        NewMessagesResponse instance) =>
    <String, dynamic>{
      'messages': instance.messages,
      'total': instance.total,
      'server_time': instance.serverTime?.toIso8601String(),
    };
