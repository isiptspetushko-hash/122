class BandMemberQuery {
  const BandMemberQuery({
    this.search = '',
    this.role,
    this.yearsFrom,
    this.yearsTo,
    this.sortField = 'lastName',
    this.sortAscending = true,
    this.page = 1,
    this.size = 10,
    this.includeDeleted = false,
  });

  final String search;
  final String? role;
  final int? yearsFrom;
  final int? yearsTo;
  final String sortField;
  final bool sortAscending;
  final int page;
  final int size;
  final bool includeDeleted;
  static const _unset = Object();

  BandMemberQuery copyWith({
    String? search,
    Object? role = _unset,
    Object? yearsFrom = _unset,
    Object? yearsTo = _unset,
    String? sortField,
    bool? sortAscending,
    int? page,
    int? size,
    bool? includeDeleted,
  }) => BandMemberQuery(
    search: search ?? this.search,
    role: role == _unset ? this.role : role as String?,
    yearsFrom: yearsFrom == _unset ? this.yearsFrom : yearsFrom as int?,
    yearsTo: yearsTo == _unset ? this.yearsTo : yearsTo as int?,
    sortField: sortField ?? this.sortField,
    sortAscending: sortAscending ?? this.sortAscending,
    page: page ?? 1,
    size: size ?? this.size,
    includeDeleted: includeDeleted ?? this.includeDeleted,
  );

  factory BandMemberQuery.fromUri(Uri uri) {
    final p = uri.queryParameters;
    final sort = (p['sort'] ?? 'lastName,asc').split(',');
    return BandMemberQuery(
      search: p['search'] ?? '',
      role: p['role'],
      yearsFrom: int.tryParse(p['yearsFrom'] ?? ''),
      yearsTo: int.tryParse(p['yearsTo'] ?? ''),
      sortField: sort.first,
      sortAscending: sort.length < 2 || sort[1] != 'desc',
      page: int.tryParse(p['page'] ?? '') ?? 1,
      size: int.tryParse(p['size'] ?? '') ?? 10,
      includeDeleted: p['deleted'] == 'true',
    );
  }

  Map<String, String> toQueryParameters() => {
    if (search.trim().isNotEmpty) 'search': search.trim(),
    'role': ?role,
    if (yearsFrom != null) 'yearsFrom': '$yearsFrom',
    if (yearsTo != null) 'yearsTo': '$yearsTo',
    'sort': '$sortField,${sortAscending ? 'asc' : 'desc'}',
    'page': '$page',
    'size': '$size',
    if (includeDeleted) 'deleted': 'true',
  };
}
