class CardModel {
  final int? id;
  final String name;
  final String suit;
  final String? imageUrl;   // asset path
  final String? imageBytes; // optional base64
  final int? folderId;      // null => unassigned
  final DateTime createdAt;

  CardModel({
    this.id,
    required this.name,
    required this.suit,
    this.imageUrl,
    this.imageBytes,
    this.folderId,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'suit': suit,
    'imageUrl': imageUrl,
    'imageBytes': imageBytes,
    'folderId': folderId,
    'createdAt': createdAt.toIso8601String(),
  };

  factory CardModel.fromMap(Map<String, dynamic> map) => CardModel(
    id: map['id'] as int?,
    name: map['name'] as String,
    suit: map['suit'] as String,
    imageUrl: map['imageUrl'] as String?,
    imageBytes: map['imageBytes'] as String?,
    folderId: map['folderId'] as int?,
    createdAt: DateTime.parse(map['createdAt'] as String),
  );

  CardModel copyWith({
    int? id,
    String? name,
    String? suit,
    String? imageUrl,
    String? imageBytes,
    int? folderId,
    DateTime? createdAt,
  }) {
    return CardModel(
      id: id ?? this.id,
      name: name ?? this.name,
      suit: suit ?? this.suit,
      imageUrl: imageUrl ?? this.imageUrl,
      imageBytes: imageBytes ?? this.imageBytes,
      folderId: folderId ?? this.folderId,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
