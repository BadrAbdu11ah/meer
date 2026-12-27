/* AUTOMATICALLY GENERATED CODE DO NOT MODIFY */
/*   To generate run: "serverpod generate"    */

// ignore_for_file: implementation_imports
// ignore_for_file: library_private_types_in_public_api
// ignore_for_file: non_constant_identifier_names
// ignore_for_file: public_member_api_docs
// ignore_for_file: type_literal_in_constant_pattern
// ignore_for_file: use_super_parameters
// ignore_for_file: invalid_use_of_internal_member

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'package:serverpod/serverpod.dart' as _is;

abstract class GoogleAccountMergeRequest
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  GoogleAccountMergeRequest._({
    this.id,
    required this.requestTokenHash,
    required this.userToKeepId,
    required this.userToRemoveId,
    required this.googleUserIdentifierHash,
    required this.expiresAt,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  factory GoogleAccountMergeRequest({
    int? id,
    required String requestTokenHash,
    required _is.UuidValue userToKeepId,
    required _is.UuidValue userToRemoveId,
    required String googleUserIdentifierHash,
    required DateTime expiresAt,
    DateTime? createdAt,
  }) = _GoogleAccountMergeRequestImpl;

  factory GoogleAccountMergeRequest.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return GoogleAccountMergeRequest(
      id: jsonSerialization['id'] as int?,
      requestTokenHash: jsonSerialization['requestTokenHash'] as String,
      userToKeepId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['userToKeepId'],
      ),
      userToRemoveId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['userToRemoveId'],
      ),
      googleUserIdentifierHash:
          jsonSerialization['googleUserIdentifierHash'] as String,
      expiresAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['expiresAt'],
      ),
      createdAt: jsonSerialization['createdAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['createdAt']),
    );
  }

  static final t = GoogleAccountMergeRequestTable();

  static const db = GoogleAccountMergeRequestRepository._();

  @override
  int? id;

  String requestTokenHash;

  _is.UuidValue userToKeepId;

  _is.UuidValue userToRemoveId;

  String googleUserIdentifierHash;

  DateTime expiresAt;

  DateTime createdAt;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [GoogleAccountMergeRequest]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  GoogleAccountMergeRequest copyWith({
    int? id,
    String? requestTokenHash,
    _is.UuidValue? userToKeepId,
    _is.UuidValue? userToRemoveId,
    String? googleUserIdentifierHash,
    DateTime? expiresAt,
    DateTime? createdAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'GoogleAccountMergeRequest',
      if (id != null) 'id': id,
      'requestTokenHash': requestTokenHash,
      'userToKeepId': userToKeepId.toJson(),
      'userToRemoveId': userToRemoveId.toJson(),
      'googleUserIdentifierHash': googleUserIdentifierHash,
      'expiresAt': expiresAt.toJson(),
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static GoogleAccountMergeRequestInclude include() {
    return GoogleAccountMergeRequestInclude._();
  }

  static GoogleAccountMergeRequestIncludeList includeList({
    _is.WhereExpressionBuilder<GoogleAccountMergeRequestTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<GoogleAccountMergeRequestTable>? orderBy,
    _is.OrderByListBuilder<GoogleAccountMergeRequestTable>? orderByList,
    GoogleAccountMergeRequestInclude? include,
  }) {
    return GoogleAccountMergeRequestIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(GoogleAccountMergeRequest.t),
      orderByList: orderByList?.call(GoogleAccountMergeRequest.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _GoogleAccountMergeRequestImpl extends GoogleAccountMergeRequest {
  _GoogleAccountMergeRequestImpl({
    int? id,
    required String requestTokenHash,
    required _is.UuidValue userToKeepId,
    required _is.UuidValue userToRemoveId,
    required String googleUserIdentifierHash,
    required DateTime expiresAt,
    DateTime? createdAt,
  }) : super._(
         id: id,
         requestTokenHash: requestTokenHash,
         userToKeepId: userToKeepId,
         userToRemoveId: userToRemoveId,
         googleUserIdentifierHash: googleUserIdentifierHash,
         expiresAt: expiresAt,
         createdAt: createdAt,
       );

  /// Returns a shallow copy of this [GoogleAccountMergeRequest]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  GoogleAccountMergeRequest copyWith({
    Object? id = _Undefined,
    String? requestTokenHash,
    _is.UuidValue? userToKeepId,
    _is.UuidValue? userToRemoveId,
    String? googleUserIdentifierHash,
    DateTime? expiresAt,
    DateTime? createdAt,
  }) {
    return GoogleAccountMergeRequest(
      id: id is int? ? id : this.id,
      requestTokenHash: requestTokenHash ?? this.requestTokenHash,
      userToKeepId: userToKeepId ?? this.userToKeepId,
      userToRemoveId: userToRemoveId ?? this.userToRemoveId,
      googleUserIdentifierHash:
          googleUserIdentifierHash ?? this.googleUserIdentifierHash,
      expiresAt: expiresAt ?? this.expiresAt,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class GoogleAccountMergeRequestUpdateTable
    extends _is.UpdateTable<GoogleAccountMergeRequestTable> {
  GoogleAccountMergeRequestUpdateTable(super.table);

  _is.ColumnValue<String, String> requestTokenHash(String value) =>
      _is.ColumnValue(
        table.requestTokenHash,
        value,
      );

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> userToKeepId(
    _is.UuidValue value,
  ) => _is.ColumnValue(
    table.userToKeepId,
    value,
  );

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> userToRemoveId(
    _is.UuidValue value,
  ) => _is.ColumnValue(
    table.userToRemoveId,
    value,
  );

  _is.ColumnValue<String, String> googleUserIdentifierHash(String value) =>
      _is.ColumnValue(
        table.googleUserIdentifierHash,
        value,
      );

  _is.ColumnValue<DateTime, DateTime> expiresAt(DateTime value) =>
      _is.ColumnValue(
        table.expiresAt,
        value,
      );

  _is.ColumnValue<DateTime, DateTime> createdAt(DateTime value) =>
      _is.ColumnValue(
        table.createdAt,
        value,
      );
}

class GoogleAccountMergeRequestTable extends _is.Table<int?> {
  GoogleAccountMergeRequestTable({super.tableRelation})
    : super(tableName: 'google_account_merge_request') {
    updateTable = GoogleAccountMergeRequestUpdateTable(this);
    requestTokenHash = _is.ColumnString(
      'requestTokenHash',
      this,
    );
    userToKeepId = _is.ColumnUuid(
      'userToKeepId',
      this,
    );
    userToRemoveId = _is.ColumnUuid(
      'userToRemoveId',
      this,
    );
    googleUserIdentifierHash = _is.ColumnString(
      'googleUserIdentifierHash',
      this,
    );
    expiresAt = _is.ColumnDateTime(
      'expiresAt',
      this,
    );
    createdAt = _is.ColumnDateTime(
      'createdAt',
      this,
    );
  }

  late final GoogleAccountMergeRequestUpdateTable updateTable;

  late final _is.ColumnString requestTokenHash;

  late final _is.ColumnUuid userToKeepId;

  late final _is.ColumnUuid userToRemoveId;

  late final _is.ColumnString googleUserIdentifierHash;

  late final _is.ColumnDateTime expiresAt;

  late final _is.ColumnDateTime createdAt;

  @override
  List<_is.Column> get columns => [
    id,
    requestTokenHash,
    userToKeepId,
    userToRemoveId,
    googleUserIdentifierHash,
    expiresAt,
    createdAt,
  ];
}

class GoogleAccountMergeRequestInclude extends _is.IncludeObject {
  GoogleAccountMergeRequestInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => GoogleAccountMergeRequest.t;
}

class GoogleAccountMergeRequestIncludeList extends _is.IncludeList {
  GoogleAccountMergeRequestIncludeList._({
    _is.WhereExpressionBuilder<GoogleAccountMergeRequestTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(GoogleAccountMergeRequest.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => GoogleAccountMergeRequest.t;
}

class GoogleAccountMergeRequestRepository {
  const GoogleAccountMergeRequestRepository._();

  /// Returns a list of [GoogleAccountMergeRequest]s matching the given query parameters.
  ///
  /// Use [where] to specify which items to include in the return value.
  /// If none is specified, all items will be returned.
  ///
  /// To specify the order of the items use [orderBy] or [orderByList]
  /// when sorting by multiple columns.
  ///
  /// The maximum number of items can be set by [limit]. If no limit is set,
  /// all items matching the query will be returned.
  ///
  /// [offset] defines how many items to skip, after which [limit] (or all)
  /// items are read from the database.
  ///
  /// ```dart
  /// var persons = await Persons.db.find(
  ///   session,
  ///   where: (t) => t.lastName.equals('Jones'),
  ///   orderBy: (t) => t.firstName,
  ///   limit: 100,
  /// );
  /// ```
  Future<List<GoogleAccountMergeRequest>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<GoogleAccountMergeRequestTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<GoogleAccountMergeRequestTable>? orderBy,
    _is.OrderByListBuilder<GoogleAccountMergeRequestTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<GoogleAccountMergeRequest>(
      where: where?.call(GoogleAccountMergeRequest.t),
      orderBy: orderBy?.call(GoogleAccountMergeRequest.t),
      orderByList: orderByList?.call(GoogleAccountMergeRequest.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Returns the first matching [GoogleAccountMergeRequest] matching the given query parameters.
  ///
  /// Use [where] to specify which items to include in the return value.
  /// If none is specified, all items will be returned.
  ///
  /// To specify the order use [orderBy] or [orderByList]
  /// when sorting by multiple columns.
  ///
  /// [offset] defines how many items to skip, after which the next one will be picked.
  ///
  /// ```dart
  /// var youngestPerson = await Persons.db.findFirstRow(
  ///   session,
  ///   where: (t) => t.lastName.equals('Jones'),
  ///   orderBy: (t) => t.age,
  /// );
  /// ```
  Future<GoogleAccountMergeRequest?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<GoogleAccountMergeRequestTable>? where,
    int? offset,
    _is.OrderByBuilder<GoogleAccountMergeRequestTable>? orderBy,
    _is.OrderByListBuilder<GoogleAccountMergeRequestTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<GoogleAccountMergeRequest>(
      where: where?.call(GoogleAccountMergeRequest.t),
      orderBy: orderBy?.call(GoogleAccountMergeRequest.t),
      orderByList: orderByList?.call(GoogleAccountMergeRequest.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [GoogleAccountMergeRequest] by its [id] or null if no such row exists.
  Future<GoogleAccountMergeRequest?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<GoogleAccountMergeRequest>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [GoogleAccountMergeRequest]s in the list and returns the inserted rows.
  ///
  /// The returned [GoogleAccountMergeRequest]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// insert, none of the rows will be inserted.
  ///
  /// If [ignoreConflicts] is set to `true`, rows that conflict with existing
  /// rows are silently skipped, and only the successfully inserted rows are
  /// returned.
  ///
  /// If [noReturn] is set to `true`, the inserted rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<GoogleAccountMergeRequest>> insert(
    _is.DatabaseSession session,
    List<GoogleAccountMergeRequest> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<GoogleAccountMergeRequest>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [GoogleAccountMergeRequest] and returns the inserted row.
  ///
  /// The returned [GoogleAccountMergeRequest] will have its `id` field set.
  Future<GoogleAccountMergeRequest> insertRow(
    _is.DatabaseSession session,
    GoogleAccountMergeRequest row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<GoogleAccountMergeRequest>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [GoogleAccountMergeRequest]s in the list and returns the resulting rows.
  ///
  /// If a row conflicts on the given [conflictColumns], the existing row is
  /// updated with the new values. Otherwise, a new row is inserted.
  ///
  /// If [updateColumns] is provided, only those columns will be updated on
  /// conflict. If null, all non-conflict, non-id columns are updated.
  ///
  /// If [updateWhere] is provided, the update only applies to rows matching the
  /// given expression. Conflicting rows that don't match are skipped and not
  /// returned, so the resulting list may be shorter than [rows].
  ///
  /// The returned [GoogleAccountMergeRequest]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<GoogleAccountMergeRequest>> upsert(
    _is.DatabaseSession session,
    List<GoogleAccountMergeRequest> rows, {
    required _is.ColumnSelections<GoogleAccountMergeRequestTable>
    conflictColumns,
    _is.ColumnSelections<GoogleAccountMergeRequestTable>? updateColumns,
    _is.WhereExpressionBuilder<GoogleAccountMergeRequestTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<GoogleAccountMergeRequest>(
      rows,
      conflictColumns: conflictColumns(GoogleAccountMergeRequest.t),
      updateColumns: updateColumns?.call(GoogleAccountMergeRequest.t),
      updateWhere: updateWhere?.call(GoogleAccountMergeRequest.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [GoogleAccountMergeRequest] and returns the resulting row.
  ///
  /// If the row conflicts on the given [conflictColumns], the existing row is
  /// updated. Otherwise, a new row is inserted.
  ///
  /// If [updateColumns] is provided, only those columns will be updated on
  /// conflict. If null, all non-conflict, non-id columns are updated.
  ///
  /// If [updateWhere] is provided, the update only applies when the existing
  /// row matches the expression. Returns `null` if no row was affected — for
  /// example when [updateWhere] does not match the conflicting row.
  ///
  /// The returned [GoogleAccountMergeRequest] will have its `id` field set.
  Future<GoogleAccountMergeRequest?> upsertRow(
    _is.DatabaseSession session,
    GoogleAccountMergeRequest row, {
    required _is.ColumnSelections<GoogleAccountMergeRequestTable>
    conflictColumns,
    _is.ColumnSelections<GoogleAccountMergeRequestTable>? updateColumns,
    _is.WhereExpressionBuilder<GoogleAccountMergeRequestTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<GoogleAccountMergeRequest>(
      row,
      conflictColumns: conflictColumns(GoogleAccountMergeRequest.t),
      updateColumns: updateColumns?.call(GoogleAccountMergeRequest.t),
      updateWhere: updateWhere?.call(GoogleAccountMergeRequest.t),
      transaction: transaction,
    );
  }

  /// Updates all [GoogleAccountMergeRequest]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<GoogleAccountMergeRequest>> update(
    _is.DatabaseSession session,
    List<GoogleAccountMergeRequest> rows, {
    _is.ColumnSelections<GoogleAccountMergeRequestTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<GoogleAccountMergeRequest>(
      rows,
      columns: columns?.call(GoogleAccountMergeRequest.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [GoogleAccountMergeRequest]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<GoogleAccountMergeRequest> updateRow(
    _is.DatabaseSession session,
    GoogleAccountMergeRequest row, {
    _is.ColumnSelections<GoogleAccountMergeRequestTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<GoogleAccountMergeRequest>(
      row,
      columns: columns?.call(GoogleAccountMergeRequest.t),
      transaction: transaction,
    );
  }

  /// Updates a single [GoogleAccountMergeRequest] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<GoogleAccountMergeRequest?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<GoogleAccountMergeRequestUpdateTable>
    columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<GoogleAccountMergeRequest>(
      id,
      columnValues: columnValues(GoogleAccountMergeRequest.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [GoogleAccountMergeRequest]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<GoogleAccountMergeRequest>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<GoogleAccountMergeRequestUpdateTable>
    columnValues,
    required _is.WhereExpressionBuilder<GoogleAccountMergeRequestTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<GoogleAccountMergeRequestTable>? orderBy,
    _is.OrderByListBuilder<GoogleAccountMergeRequestTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<GoogleAccountMergeRequest>(
      columnValues: columnValues(GoogleAccountMergeRequest.t.updateTable),
      where: where(GoogleAccountMergeRequest.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(GoogleAccountMergeRequest.t),
      orderByList: orderByList?.call(GoogleAccountMergeRequest.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [GoogleAccountMergeRequest]s in the list and returns the deleted rows.
  ///
  /// To specify the order of the returned rows use [orderBy] or [orderByList]
  /// when sorting by multiple columns.
  ///
  /// This is an atomic operation, meaning that if one of the rows fail to
  /// be deleted, none of the rows will be deleted.
  ///
  /// If [noReturn] is set to `true`, the deleted rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<GoogleAccountMergeRequest>> delete(
    _is.DatabaseSession session,
    List<GoogleAccountMergeRequest> rows, {
    _is.OrderByBuilder<GoogleAccountMergeRequestTable>? orderBy,
    _is.OrderByListBuilder<GoogleAccountMergeRequestTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<GoogleAccountMergeRequest>(
      rows,
      orderBy: orderBy?.call(GoogleAccountMergeRequest.t),
      orderByList: orderByList?.call(GoogleAccountMergeRequest.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [GoogleAccountMergeRequest].
  Future<GoogleAccountMergeRequest> deleteRow(
    _is.DatabaseSession session,
    GoogleAccountMergeRequest row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<GoogleAccountMergeRequest>(
      row,
      transaction: transaction,
    );
  }

  /// Deletes all rows matching the [where] expression.
  ///
  /// To specify the order of the returned rows use [orderBy] or [orderByList]
  /// when sorting by multiple columns.
  ///
  /// If [noReturn] is set to `true`, the deleted rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<GoogleAccountMergeRequest>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<GoogleAccountMergeRequestTable> where,
    _is.OrderByBuilder<GoogleAccountMergeRequestTable>? orderBy,
    _is.OrderByListBuilder<GoogleAccountMergeRequestTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<GoogleAccountMergeRequest>(
      where: where(GoogleAccountMergeRequest.t),
      orderBy: orderBy?.call(GoogleAccountMergeRequest.t),
      orderByList: orderByList?.call(GoogleAccountMergeRequest.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<GoogleAccountMergeRequestTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<GoogleAccountMergeRequest>(
      where: where?.call(GoogleAccountMergeRequest.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [GoogleAccountMergeRequest] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<GoogleAccountMergeRequestTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<GoogleAccountMergeRequest>(
      where: where(GoogleAccountMergeRequest.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
