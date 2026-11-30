// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'messages_response.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

MessagesResponse _$MessagesResponseFromJson(Map<String, dynamic> json) =>
    MessagesResponse(
      messages: (json['messages'] as List<dynamic>)
          .map((e) => Message.fromJson(e as Map<String, dynamic>))
          .toList(),
      hasNextPage: json['has_next_page'] as bool,
      total: (json['total'] as num).toInt(),
      serverTime: json['server_time'] == null
          ? null
          : DateTime.parse(json['server_time'] as String),
    );

Map<String, dynamic> _$MessagesResponseToJson(MessagesResponse instance) =>
    <String, dynamic>{
      'messages': instance.messages,
      'has_next_page': instance.hasNextPage,
      'total': instance.total,
      'server_time': instance.serverTime?.toIso8601String(),
    };
