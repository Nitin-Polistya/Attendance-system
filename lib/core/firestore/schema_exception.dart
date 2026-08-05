class SchemaException implements Exception {
  const SchemaException({
    required this.collection,
    required this.documentId,
    required this.field,
    required this.message,
  });

  final String collection;
  final String documentId;
  final String field;
  final String message;

  @override
  String toString() =>
      'SchemaException($collection/$documentId.$field): $message';
}
