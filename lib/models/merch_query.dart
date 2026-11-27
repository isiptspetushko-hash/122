class MerchQuery {
  const MerchQuery({
    this.search = '',
    this.category,
    this.stockFrom,
    this.stockTo,
    this.priceFrom,
    this.priceTo,
    this.sortField = 'name',
    this.sortAscending = true,
    this.page = 1,
    this.size = 10,
    this.includeDeleted = false,
  });

  final String search;
  final String? category;
  final int? stockFrom;
  final int? stockTo;
  final int? priceFrom;
  final int? priceTo;
  final String sortField;
  final bool sortAscending;
  final int page;
  final int size;
  final bool includeDeleted;
  static const _unset = Object();

  MerchQuery copyWith({
    String? search,
    Object? category = _unset,
    Object? stockFrom = _unset,
    Object? stockTo = _unset,
    Object? priceFrom = _unset,
    Object? priceTo = _unset,
    String? sortField,
    bool? sortAscending,
    int? page,
    int? size,
    bool? includeDeleted,
  }) => MerchQuery(
    search: search ?? this.search,
    category: category == _unset ? this.category : category as String?,
    stockFrom: stockFrom == _unset ? this.stockFrom : stockFrom as int?,
    stockTo: stockTo == _unset ? this.stockTo : stockTo as int?,
    priceFrom: priceFrom == _unset ? this.priceFrom : priceFrom as int?,
    priceTo: priceTo == _unset ? this.priceTo : priceTo as int?,
    sortField: sortField ?? this.sortField,
    sortAscending: sortAscending ?? this.sortAscending,
    page: page ?? 1,
    size: size ?? this.size,
    includeDeleted: includeDeleted ?? this.includeDeleted,
  );

  factory MerchQuery.fromUri(Uri uri) {
    final p = uri.queryParameters;
    final sort = (p['sort'] ?? 'name,asc').split(',');
    return MerchQuery(
      search: p['search'] ?? '',
      category: p['category'],
      stockFrom: int.tryParse(p['stockFrom'] ?? ''),
      stockTo: int.tryParse(p['stockTo'] ?? ''),
      priceFrom: int.tryParse(p['priceFrom'] ?? ''),
      priceTo: int.tryParse(p['priceTo'] ?? ''),
      sortField: sort.first,
      sortAscending: sort.length < 2 || sort[1] != 'desc',
      page: int.tryParse(p['page'] ?? '') ?? 1,
      size: int.tryParse(p['size'] ?? '') ?? 10,
      includeDeleted: p['deleted'] == 'true',
    );
  }

  Map<String, String> toQueryParameters() => {
    if (search.trim().isNotEmpty) 'search': search.trim(),
    'category': ?category,
    if (stockFrom != null) 'stockFrom': '$stockFrom',
    if (stockTo != null) 'stockTo': '$stockTo',
    if (priceFrom != null) 'priceFrom': '$priceFrom',
    if (priceTo != null) 'priceTo': '$priceTo',
    'sort': '$sortField,${sortAscending ? 'asc' : 'desc'}',
    'page': '$page',
    'size': '$size',
    if (includeDeleted) 'deleted': 'true',
  };
}
