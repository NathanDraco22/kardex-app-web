/// Alcance de una característica configurable por producto en `AppSettings`.
enum ProductFeatureScope {
  none('none', 'Ninguno'),
  all('all', 'Todos'),
  some('some', 'Algunos');

  const ProductFeatureScope(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static ProductFeatureScope fromApi(String? value) {
    return switch (value) {
      'all' => ProductFeatureScope.all,
      'some' => ProductFeatureScope.some,
      _ => ProductFeatureScope.none,
    };
  }
}
