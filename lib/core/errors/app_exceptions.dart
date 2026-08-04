/// Thrown when a bundled asset (JSON or text) fails to load.
class AssetLoadException implements Exception {
  const AssetLoadException(this.assetPath, this.cause);

  final String assetPath;
  final Object cause;

  @override
  String toString() => 'No se pudo leer el recurso "$assetPath": $cause';
}

/// Thrown when bundled content cannot be parsed into a domain entity.
class ContentParseException implements Exception {
  const ContentParseException(this.context, this.cause);

  final String context;
  final Object cause;

  @override
  String toString() => 'No se pudo interpretar el contenido de "$context": $cause';
}
