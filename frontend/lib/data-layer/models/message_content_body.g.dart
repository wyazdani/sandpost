// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'message_content_body.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

MessageContentBody _$MessageContentBodyFromJson(Map<String, dynamic> json) =>
    MessageContentBody(
      textBody: _stringOrEmpty(json['text_body']),
      textHtml: _stringOrEmpty(json['text_html']),
    );

Map<String, dynamic> _$MessageContentBodyToJson(MessageContentBody instance) =>
    <String, dynamic>{
      'text_body': instance.textBody,
      'text_html': instance.textHtml,
    };
