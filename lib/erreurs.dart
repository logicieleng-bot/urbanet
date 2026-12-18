class ErreurMetier implements Exception {
  final String message;
  ErreurMetier(this.message);

  @override
  String toString() => message;
}
