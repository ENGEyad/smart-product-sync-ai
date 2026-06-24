import 'package:hive/hive.dart';
import 'ai_template.dart';

class AiTemplateAdapter extends TypeAdapter<AiTemplate> {
  @override
  final int typeId = 1;

  @override
  AiTemplate read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return AiTemplate(
      id: fields[0] as String? ?? '',
      name: fields[1] as String? ?? '',
      description: fields[2] as String? ?? '',
      prompt: fields[3] as String? ?? '',
      type: fields[4] as String? ?? 'image',
    );
  }

  @override
  void write(BinaryWriter writer, AiTemplate obj) {
    writer.writeByte(5);
    
    writer.writeByte(0);
    writer.write(obj.id);
    
    writer.writeByte(1);
    writer.write(obj.name);
    
    writer.writeByte(2);
    writer.write(obj.description);
    
    writer.writeByte(3);
    writer.write(obj.prompt);
    
    writer.writeByte(4);
    writer.write(obj.type);
  }
}
