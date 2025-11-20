// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'return_item.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class ReturnItemAdapter extends TypeAdapter<ReturnItem> {
  @override
  final int typeId = 7;

  @override
  ReturnItem read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return ReturnItem(
      productId: fields[0] as String,
      name: fields[1] as String,
      qty: fields[2] as double,
      refundAmountPerItem: fields[3] as double,
    );
  }

  @override
  void write(BinaryWriter writer, ReturnItem obj) {
    writer
      ..writeByte(4)
      ..writeByte(0)
      ..write(obj.productId)
      ..writeByte(1)
      ..write(obj.name)
      ..writeByte(2)
      ..write(obj.qty)
      ..writeByte(3)
      ..write(obj.refundAmountPerItem);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ReturnItemAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
