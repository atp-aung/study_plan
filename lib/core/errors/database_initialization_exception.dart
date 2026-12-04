class DatabaseInitializationException implements Exception {
  const DatabaseInitializationException(this.databaseName, this.cause);

  final String databaseName;
  final Object cause;

  @override
  String toString() => 'Failed to initialize database "$databaseName": $cause';
}
