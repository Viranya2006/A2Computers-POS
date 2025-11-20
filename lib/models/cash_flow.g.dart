// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'cash_flow.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class CashFlowAdapter extends TypeAdapter<CashFlow> {
  @override
  final int typeId = 9;

  @override
  CashFlow read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return CashFlow(
      id: fields[0] as String,
      date: fields[1] as DateTime,
      type: fields[2] as String,
      amount: fields[3] as double,
      paymentMethod: fields[4] as String,
      invoiceId: fields[5] as String?,
      returnId: fields[6] as String?,
      description: fields[7] as String,
      createdAt: fields[8] as DateTime,
      updatedAt: fields[9] as DateTime,
      synced: fields[10] as bool,
    );
  }

  @override
  void write(BinaryWriter writer, CashFlow obj) {
    writer
      ..writeByte(11)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.date)
      ..writeByte(2)
      ..write(obj.type)
      ..writeByte(3)
      ..write(obj.amount)
      ..writeByte(4)
      ..write(obj.paymentMethod)
      ..writeByte(5)
      ..write(obj.invoiceId)
      ..writeByte(6)
      ..write(obj.returnId)
      ..writeByte(7)
      ..write(obj.description)
      ..writeByte(8)
      ..write(obj.createdAt)
      ..writeByte(9)
      ..write(obj.updatedAt)
      ..writeByte(10)
      ..write(obj.synced);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CashFlowAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
