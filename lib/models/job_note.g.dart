// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'job_note.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class JobNoteAdapter extends TypeAdapter<JobNote> {
  @override
  final int typeId = 12;

  @override
  JobNote read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return JobNote(
      id: fields[0] as String,
      date: fields[1] as DateTime,
      title: fields[2] as String,
      details: fields[3] as String,
      status: fields[4] as String,
      customerId: fields[5] as String?,
      createdAt: fields[6] as DateTime,
      updatedAt: fields[7] as DateTime,
      synced: fields[8] as bool,
    );
  }

  @override
  void write(BinaryWriter writer, JobNote obj) {
    writer
      ..writeByte(9)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.date)
      ..writeByte(2)
      ..write(obj.title)
      ..writeByte(3)
      ..write(obj.details)
      ..writeByte(4)
      ..write(obj.status)
      ..writeByte(5)
      ..write(obj.customerId)
      ..writeByte(6)
      ..write(obj.createdAt)
      ..writeByte(7)
      ..write(obj.updatedAt)
      ..writeByte(8)
      ..write(obj.synced);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is JobNoteAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
