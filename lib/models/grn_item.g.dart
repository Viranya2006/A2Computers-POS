// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'grn_item.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class GrnItemAdapter extends TypeAdapter<GrnItem> {
  @override
  final int typeId = 10;

  @override
  GrnItem read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return GrnItem(
      productId: fields[0] as String,
      qty: fields[1] as double,
      costPrice: fields[2] as double,
    );
  }

  @override
  void write(BinaryWriter writer, GrnItem obj) {
    writer
      ..writeByte(3)
      ..writeByte(0)
      ..write(obj.productId)
      ..writeByte(1)
      ..write(obj.qty)
      ..writeByte(2)
      ..write(obj.costPrice);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GrnItemAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
