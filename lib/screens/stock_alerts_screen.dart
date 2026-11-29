
List<Product> get _filteredProducts {
  switch (_filter) {
    case 'out':
      return _outOfStock;
    case 'low':
      return _lowStock;
    case 'healthy':
      return _healthyStock;
    default:
      return [..._outOfStock, ..._lowStock]
        ..sort((a, b) => a.stock.compareTo(b.stock));
  }
}
