class AiTemplate {
  final String id;
  final String name;
  final String description;
  final String prompt;
  final String type; // e.g. 'image', 'text', 'workflow'

  AiTemplate({
    required this.id,
    required this.name,
    required this.description,
    required this.prompt,
    required this.type,
  });

  AiTemplate copyWith({
    String? id,
    String? name,
    String? description,
    String? prompt,
    String? type,
  }) {
    return AiTemplate(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      prompt: prompt ?? this.prompt,
      type: type ?? this.type,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'prompt': prompt,
      'type': type,
    };
  }

  factory AiTemplate.fromJson(Map<String, dynamic> json) {
    return AiTemplate(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      description: json['description'] as String? ?? '',
      prompt: json['prompt'] as String? ?? '',
      type: json['type'] as String? ?? 'image',
    );
  }
}
