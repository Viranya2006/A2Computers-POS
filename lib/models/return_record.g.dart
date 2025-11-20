// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'return_record.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class ReturnRecordAdapter extends TypeAdapter<ReturnRecord> {
  @override
  final int typeId = 8;

  @override
  ReturnRecord read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return ReturnRecord(
      id: fields[0] as String,
      invoiceId: fields[1] as String,
      customerId: fields[2] as String,
      date: fields[3] as DateTime,
      itemsReturned: (fields[4] as List).cast<ReturnItem>(),
      refundType: fields[5] as String,
      refundAmount: fields[6] as double,
      creditNoteId: fields[7] as String?,
      notes: fields[8] as String?,
      createdAt: fields[9] as DateTime,
      updatedAt: fields[10] as DateTime,
      synced: fields[11] as bool,
    );
  }

  @override
  void write(BinaryWriter writer, ReturnRecord obj) {
    writer
      ..writeByte(12)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.invoiceId)
      ..writeByte(2)
      ..write(obj.customerId)
      ..writeByte(3)
      ..write(obj.date)
      ..writeByte(4)
      ..write(obj.itemsReturned)
      ..writeByte(5)
      ..write(obj.refundType)
      ..writeByte(6)
      ..write(obj.refundAmount)
      ..writeByte(7)
      ..write(obj.creditNoteId)
      ..writeByte(8)
      ..write(obj.notes)
      ..writeByte(9)
      ..write(obj.createdAt)
      ..writeByte(10)
      ..write(obj.updatedAt)
      ..writeByte(11)
      ..write(obj.synced);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ReturnRecordAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
