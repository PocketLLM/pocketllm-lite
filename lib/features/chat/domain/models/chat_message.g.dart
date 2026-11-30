// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'chat_message.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class ChatMessageAdapter extends TypeAdapter<ChatMessage> {
  @override
  final typeId = 0;

  @override
  ChatMessage read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return ChatMessage(
      role: fields[0] as String,
      content: fields[1] as String,
      timestamp: fields[2] as DateTime,
      images: (fields[3] as List?)?.cast<String>(),
      attachments: (fields[4] as List?)?.cast<TextFileAttachment>(),
      thinkingContent: fields[5] as String?,
      citations: (fields[6] as List?)?.cast<String>(),
      avatarSeed: fields[7] as String?,
      toolCalls: (fields[8] as List?)?.cast<String>(),
      isEdited: fields[9] as bool?,
      tokensPerSecond: (fields[10] as num?)?.toDouble(),
      ragCitations: (fields[11] as List?)
          ?.map((item) => Map<String, dynamic>.from(item as Map))
          .toList(),
      hasRetrievedSources: fields[12] as bool?,
    );
  }

  @override
  void write(BinaryWriter writer, ChatMessage obj) {
    writer
      ..writeByte(13)
      ..writeByte(0)
      ..write(obj.role)
      ..writeByte(1)
      ..write(obj.content)
      ..writeByte(2)
      ..write(obj.timestamp)
      ..writeByte(3)
      ..write(obj.images)
      ..writeByte(4)
      ..write(obj.attachments)
      ..writeByte(5)
      ..write(obj.thinkingContent)
      ..writeByte(6)
      ..write(obj.citations)
      ..writeByte(7)
      ..write(obj.avatarSeed)
      ..writeByte(8)
      ..write(obj.toolCalls)
      ..writeByte(9)
      ..write(obj.isEdited)
      ..writeByte(10)
      ..write(obj.tokensPerSecond)
      ..writeByte(11)
      ..write(obj.ragCitations)
      ..writeByte(12)
      ..write(obj.hasRetrievedSources);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ChatMessageAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
