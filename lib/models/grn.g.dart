// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'grn.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class GrnAdapter extends TypeAdapter<Grn> {
  @override
  final int typeId = 11;

  @override
  Grn read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return Grn(
      id: fields[0] as String,
      supplierId: fields[1] as String,
      date: fields[2] as DateTime,
      items: (fields[3] as List).cast<GrnItem>(),
      notes: fields[4] as String?,
      createdAt: fields[5] as DateTime,
      updatedAt: fields[6] as DateTime,
      synced: fields[7] as bool,
    );
  }

  @override
  void write(BinaryWriter writer, Grn obj) {
    writer
      ..writeByte(8)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.supplierId)
      ..writeByte(2)
      ..write(obj.date)
      ..writeByte(3)
      ..write(obj.items)
      ..writeByte(4)
      ..write(obj.notes)
      ..writeByte(5)
      ..write(obj.createdAt)
      ..writeByte(6)
      ..write(obj.updatedAt)
      ..writeByte(7)
      ..write(obj.synced);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GrnAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
