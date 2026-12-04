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

abstract class OrderConversation
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  OrderConversation._({
    this.id,
    required this.orderId,
    String? status,
    DateTime? createdAt,
    this.closeAt,
    this.closedAt,
    this.lastMessageAt,
  }) : status = status ?? 'open',
       createdAt = createdAt ?? DateTime.now();

  factory OrderConversation({
    int? id,
    required int orderId,
    String? status,
    DateTime? createdAt,
    DateTime? closeAt,
    DateTime? closedAt,
    DateTime? lastMessageAt,
  }) = _OrderConversationImpl;

  factory OrderConversation.fromJson(Map<String, dynamic> jsonSerialization) {
    return OrderConversation(
      id: jsonSerialization['id'] as int?,
      orderId: jsonSerialization['orderId'] as int,
      status: jsonSerialization['status'] as String?,
      createdAt: jsonSerialization['createdAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['createdAt']),
      closeAt: jsonSerialization['closeAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['closeAt']),
      closedAt: jsonSerialization['closedAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['closedAt']),
      lastMessageAt: jsonSerialization['lastMessageAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(
              jsonSerialization['lastMessageAt'],
            ),
    );
  }

  static final t = OrderConversationTable();

  static const db = OrderConversationRepository._();

  @override
  int? id;

  int orderId;

  String status;

  DateTime createdAt;

  DateTime? closeAt;

  DateTime? closedAt;

  DateTime? lastMessageAt;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [OrderConversation]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  OrderConversation copyWith({
    int? id,
    int? orderId,
    String? status,
    DateTime? createdAt,
    DateTime? closeAt,
    DateTime? closedAt,
    DateTime? lastMessageAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'OrderConversation',
      if (id != null) 'id': id,
      'orderId': orderId,
      'status': status,
      'createdAt': createdAt.toJson(),
      if (closeAt != null) 'closeAt': closeAt?.toJson(),
      if (closedAt != null) 'closedAt': closedAt?.toJson(),
      if (lastMessageAt != null) 'lastMessageAt': lastMessageAt?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'OrderConversation',
      if (id != null) 'id': id,
      'orderId': orderId,
      'status': status,
      'createdAt': createdAt.toJson(),
      if (closeAt != null) 'closeAt': closeAt?.toJson(),
      if (closedAt != null) 'closedAt': closedAt?.toJson(),
      if (lastMessageAt != null) 'lastMessageAt': lastMessageAt?.toJson(),
    };
  }

  static OrderConversationInclude include() {
    return OrderConversationInclude._();
  }

  static OrderConversationIncludeList includeList({
    _is.WhereExpressionBuilder<OrderConversationTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<OrderConversationTable>? orderBy,
    _is.OrderByListBuilder<OrderConversationTable>? orderByList,
    OrderConversationInclude? include,
  }) {
    return OrderConversationIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(OrderConversation.t),
      orderByList: orderByList?.call(OrderConversation.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _OrderConversationImpl extends OrderConversation {
  _OrderConversationImpl({
    int? id,
    required int orderId,
    String? status,
    DateTime? createdAt,
    DateTime? closeAt,
    DateTime? closedAt,
    DateTime? lastMessageAt,
  }) : super._(
         id: id,
         orderId: orderId,
         status: status,
         createdAt: createdAt,
         closeAt: closeAt,
         closedAt: closedAt,
         lastMessageAt: lastMessageAt,
       );

  /// Returns a shallow copy of this [OrderConversation]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  OrderConversation copyWith({
    Object? id = _Undefined,
    int? orderId,
    String? status,
    DateTime? createdAt,
    Object? closeAt = _Undefined,
    Object? closedAt = _Undefined,
    Object? lastMessageAt = _Undefined,
  }) {
    return OrderConversation(
      id: id is int? ? id : this.id,
      orderId: orderId ?? this.orderId,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      closeAt: closeAt is DateTime? ? closeAt : this.closeAt,
      closedAt: closedAt is DateTime? ? closedAt : this.closedAt,
      lastMessageAt: lastMessageAt is DateTime?
          ? lastMessageAt
          : this.lastMessageAt,
    );
  }
}

class OrderConversationUpdateTable
    extends _is.UpdateTable<OrderConversationTable> {
  OrderConversationUpdateTable(super.table);

  _is.ColumnValue<int, int> orderId(int value) => _is.ColumnValue(
    table.orderId,
    value,
  );

  _is.ColumnValue<String, String> status(String value) => _is.ColumnValue(
    table.status,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> createdAt(DateTime value) =>
      _is.ColumnValue(
        table.createdAt,
        value,
      );

  _is.ColumnValue<DateTime, DateTime> closeAt(DateTime? value) =>
      _is.ColumnValue(
        table.closeAt,
        value,
      );

  _is.ColumnValue<DateTime, DateTime> closedAt(DateTime? value) =>
      _is.ColumnValue(
        table.closedAt,
        value,
      );

  _is.ColumnValue<DateTime, DateTime> lastMessageAt(DateTime? value) =>
      _is.ColumnValue(
        table.lastMessageAt,
        value,
      );
}

class OrderConversationTable extends _is.Table<int?> {
  OrderConversationTable({super.tableRelation})
    : super(tableName: 'order_conversation') {
    updateTable = OrderConversationUpdateTable(this);
    orderId = _is.ColumnInt(
      'orderId',
      this,
    );
    status = _is.ColumnString(
      'status',
      this,
      hasDefault: true,
    );
    createdAt = _is.ColumnDateTime(
      'createdAt',
      this,
      hasDefault: true,
    );
    closeAt = _is.ColumnDateTime(
      'closeAt',
      this,
    );
    closedAt = _is.ColumnDateTime(
      'closedAt',
      this,
    );
    lastMessageAt = _is.ColumnDateTime(
      'lastMessageAt',
      this,
    );
  }

  late final OrderConversationUpdateTable updateTable;

  late final _is.ColumnInt orderId;

  late final _is.ColumnString status;

  late final _is.ColumnDateTime createdAt;

  late final _is.ColumnDateTime closeAt;

  late final _is.ColumnDateTime closedAt;

  late final _is.ColumnDateTime lastMessageAt;

  @override
  List<_is.Column> get columns => [
    id,
    orderId,
    status,
    createdAt,
    closeAt,
    closedAt,
    lastMessageAt,
  ];
}

class OrderConversationInclude extends _is.IncludeObject {
  OrderConversationInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => OrderConversation.t;
}

class OrderConversationIncludeList extends _is.IncludeList {
  OrderConversationIncludeList._({
    _is.WhereExpressionBuilder<OrderConversationTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(OrderConversation.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => OrderConversation.t;
}

class OrderConversationRepository {
  const OrderConversationRepository._();

  /// Returns a list of [OrderConversation]s matching the given query parameters.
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
  Future<List<OrderConversation>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<OrderConversationTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<OrderConversationTable>? orderBy,
    _is.OrderByListBuilder<OrderConversationTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<OrderConversation>(
      where: where?.call(OrderConversation.t),
      orderBy: orderBy?.call(OrderConversation.t),
      orderByList: orderByList?.call(OrderConversation.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Returns the first matching [OrderConversation] matching the given query parameters.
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
  Future<OrderConversation?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<OrderConversationTable>? where,
    int? offset,
    _is.OrderByBuilder<OrderConversationTable>? orderBy,
    _is.OrderByListBuilder<OrderConversationTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<OrderConversation>(
      where: where?.call(OrderConversation.t),
      orderBy: orderBy?.call(OrderConversation.t),
      orderByList: orderByList?.call(OrderConversation.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [OrderConversation] by its [id] or null if no such row exists.
  Future<OrderConversation?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<OrderConversation>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [OrderConversation]s in the list and returns the inserted rows.
  ///
  /// The returned [OrderConversation]s will have their `id` fields set.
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
  Future<List<OrderConversation>> insert(
    _is.DatabaseSession session,
    List<OrderConversation> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<OrderConversation>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [OrderConversation] and returns the inserted row.
  ///
  /// The returned [OrderConversation] will have its `id` field set.
  Future<OrderConversation> insertRow(
    _is.DatabaseSession session,
    OrderConversation row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<OrderConversation>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [OrderConversation]s in the list and returns the resulting rows.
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
  /// The returned [OrderConversation]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<OrderConversation>> upsert(
    _is.DatabaseSession session,
    List<OrderConversation> rows, {
    required _is.ColumnSelections<OrderConversationTable> conflictColumns,
    _is.ColumnSelections<OrderConversationTable>? updateColumns,
    _is.WhereExpressionBuilder<OrderConversationTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<OrderConversation>(
      rows,
      conflictColumns: conflictColumns(OrderConversation.t),
      updateColumns: updateColumns?.call(OrderConversation.t),
      updateWhere: updateWhere?.call(OrderConversation.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [OrderConversation] and returns the resulting row.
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
  /// The returned [OrderConversation] will have its `id` field set.
  Future<OrderConversation?> upsertRow(
    _is.DatabaseSession session,
    OrderConversation row, {
    required _is.ColumnSelections<OrderConversationTable> conflictColumns,
    _is.ColumnSelections<OrderConversationTable>? updateColumns,
    _is.WhereExpressionBuilder<OrderConversationTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<OrderConversation>(
      row,
      conflictColumns: conflictColumns(OrderConversation.t),
      updateColumns: updateColumns?.call(OrderConversation.t),
      updateWhere: updateWhere?.call(OrderConversation.t),
      transaction: transaction,
    );
  }

  /// Updates all [OrderConversation]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<OrderConversation>> update(
    _is.DatabaseSession session,
    List<OrderConversation> rows, {
    _is.ColumnSelections<OrderConversationTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<OrderConversation>(
      rows,
      columns: columns?.call(OrderConversation.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [OrderConversation]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<OrderConversation> updateRow(
    _is.DatabaseSession session,
    OrderConversation row, {
    _is.ColumnSelections<OrderConversationTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<OrderConversation>(
      row,
      columns: columns?.call(OrderConversation.t),
      transaction: transaction,
    );
  }

  /// Updates a single [OrderConversation] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<OrderConversation?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<OrderConversationUpdateTable>
    columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<OrderConversation>(
      id,
      columnValues: columnValues(OrderConversation.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [OrderConversation]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<OrderConversation>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<OrderConversationUpdateTable>
    columnValues,
    required _is.WhereExpressionBuilder<OrderConversationTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<OrderConversationTable>? orderBy,
    _is.OrderByListBuilder<OrderConversationTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<OrderConversation>(
      columnValues: columnValues(OrderConversation.t.updateTable),
      where: where(OrderConversation.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(OrderConversation.t),
      orderByList: orderByList?.call(OrderConversation.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [OrderConversation]s in the list and returns the deleted rows.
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
  Future<List<OrderConversation>> delete(
    _is.DatabaseSession session,
    List<OrderConversation> rows, {
    _is.OrderByBuilder<OrderConversationTable>? orderBy,
    _is.OrderByListBuilder<OrderConversationTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<OrderConversation>(
      rows,
      orderBy: orderBy?.call(OrderConversation.t),
      orderByList: orderByList?.call(OrderConversation.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [OrderConversation].
  Future<OrderConversation> deleteRow(
    _is.DatabaseSession session,
    OrderConversation row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<OrderConversation>(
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
  Future<List<OrderConversation>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<OrderConversationTable> where,
    _is.OrderByBuilder<OrderConversationTable>? orderBy,
    _is.OrderByListBuilder<OrderConversationTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<OrderConversation>(
      where: where(OrderConversation.t),
      orderBy: orderBy?.call(OrderConversation.t),
      orderByList: orderByList?.call(OrderConversation.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<OrderConversationTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<OrderConversation>(
      where: where?.call(OrderConversation.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [OrderConversation] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<OrderConversationTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<OrderConversation>(
      where: where(OrderConversation.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
