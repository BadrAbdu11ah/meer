/* AUTOMATICALLY GENERATED CODE DO NOT MODIFY */
/*   To generate run: "serverpod generate"    */

// ignore_for_file: implementation_imports
// ignore_for_file: library_private_types_in_public_api
// ignore_for_file: non_constant_identifier_names
// ignore_for_file: public_member_api_docs
// ignore_for_file: type_literal_in_constant_pattern
// ignore_for_file: use_super_parameters
// ignore_for_file: invalid_use_of_internal_member
// ignore_for_file: dead_code, unnecessary_type_check

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'package:meer_server/src/generated/model/cart_item_presentation.dart'
    as _iud6fth6;
import 'package:meer_server/src/generated/model/chat_message.dart' as _ifpe7sex;
import 'package:meer_server/src/generated/model/conversation_presentation.dart'
    as _ilkgfc37;
import 'package:meer_server/src/generated/model/order_item_request.dart'
    as _i4g4bzck;
import 'package:meer_server/src/generated/model/order_presentation.dart'
    as _is56wy8u;
import 'package:meer_server/src/generated/model/product_presentation.dart'
    as _ik2srkvq;
import 'package:serverpod/protocol.dart' as _isp;
import 'package:serverpod/serverpod.dart' as _is;
import 'package:serverpod_auth_core_server/serverpod_auth_core_server.dart'
    as _iacs;
import 'package:serverpod_auth_idp_server/serverpod_auth_idp_server.dart'
    as _iais;
import 'package:serverpod_auth_server/serverpod_auth_server.dart' as _i1n3uhu0;
import 'future_calls_generated_models/conversation_closure_future_call_close_conversation_model.dart'
    as _irr9fep1;
import 'greetings/greeting.dart' as _izw8z7ou;
import 'model/cart_item_presentation.dart' as _iodaj5xe;
import 'model/cart_item_record.dart' as _ivirwujx;
import 'model/chat_message.dart' as _im0hjx7i;
import 'model/chat_stream_event.dart' as _imhydche;
import 'model/conversation_presentation.dart' as _i33a6to5;
import 'model/favorite_product.dart' as _i8l2y79r;
import 'model/google_account_merge_request.dart' as _i1987ehs;
import 'model/google_account_merge_request_info.dart' as _idqy10te;
import 'model/image_upload_description.dart' as _ir1pddjn;
import 'model/linked_auth_methods.dart' as _ieguotw7;
import 'model/meer_city.dart' as _idc5ggrx;
import 'model/meer_exception.dart' as _ixmkl8ss;
import 'model/MeerUserProfile.dart' as _ii0ycxhg;
import 'model/notification_outbox.dart' as _icptlhmq;
import 'model/order_conversation.dart' as _i4jr03bl;
import 'model/order_info.dart' as _ig93noqx;
import 'model/order_item.dart' as _iae72vfi;
import 'model/order_item_request.dart' as _i52izl0k;
import 'model/order_presentation.dart' as _ipeun42e;
import 'model/order_stream_event.dart' as _ikhbvwle;
import 'model/otp_attempt.dart' as _iqg2um0o;
import 'model/phone_account_merge_request.dart' as _i2xv71rz;
import 'model/phone_account_merge_request_info.dart' as _i5qy69x3;
import 'model/phone_auth_account.dart' as _iv7s17wm;
import 'model/phone_auth_result.dart' as _iu539ble;
import 'model/phone_link_status.dart' as _ituym4ed;
import 'model/phone_link_verification_result.dart' as _ispsuxb0;
import 'model/product.dart' as _igfqb4xa;
import 'model/product_page.dart' as _i2cwna2j;
import 'model/product_presentation.dart' as _i1kvhqyp;
import 'model/product_presentation_page.dart' as _ivfi51ga;
import 'model/seller_public_info.dart' as _iigi60b2;
import 'model/user_device_installation.dart' as _iavwcg9k;
export 'greetings/greeting.dart';
export 'model/MeerUserProfile.dart';
export 'model/cart_item_presentation.dart';
export 'model/cart_item_record.dart';
export 'model/chat_message.dart';
export 'model/chat_stream_event.dart';
export 'model/conversation_presentation.dart';
export 'model/favorite_product.dart';
export 'model/google_account_merge_request.dart';
export 'model/google_account_merge_request_info.dart';
export 'model/image_upload_description.dart';
export 'model/linked_auth_methods.dart';
export 'model/meer_city.dart';
export 'model/meer_exception.dart';
export 'model/notification_outbox.dart';
export 'model/order_conversation.dart';
export 'model/order_info.dart';
export 'model/order_item.dart';
export 'model/order_item_request.dart';
export 'model/order_presentation.dart';
export 'model/order_stream_event.dart';
export 'model/otp_attempt.dart';
export 'model/phone_account_merge_request.dart';
export 'model/phone_account_merge_request_info.dart';
export 'model/phone_auth_account.dart';
export 'model/phone_auth_result.dart';
export 'model/phone_link_status.dart';
export 'model/phone_link_verification_result.dart';
export 'model/product.dart';
export 'model/product_page.dart';
export 'model/product_presentation.dart';
export 'model/product_presentation_page.dart';
export 'model/seller_public_info.dart';
export 'model/user_device_installation.dart';

class Protocol extends _is.DatabaseSerializationManager {
  Protocol._();

  factory Protocol() => _instance;

  static final Protocol _instance = Protocol._().._registerHostProtocols();

  static List<_isp.TableDefinition> get targetTableDefinitions => [
    _isp.TableDefinition(
      name: 'cart_item',
      dartName: 'CartItemRecord',
      schema: 'public',
      module: 'meer',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'userId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'productId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'quantity',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'updatedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'cart_item_fk_0',
          columns: ['userId'],
          referenceTable: 'user',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'cart_item_fk_1',
          columns: ['productId'],
          referenceTable: 'product',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'cart_item_user_product_unique_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'userId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'productId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'chat_message',
      dartName: 'ChatMessage',
      schema: 'public',
      module: 'meer',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'conversationId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'senderId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'message',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
          columnDefault: 'now',
        ),
        _isp.ColumnDefinition(
          name: 'readAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'chat_message_fk_0',
          columns: ['conversationId'],
          referenceTable: 'order_conversation',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'chat_message_fk_1',
          columns: ['senderId'],
          referenceTable: 'user',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'chat_message_conversation_created_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'conversationId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'createdAt',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'chat_message_conversation_sender_read_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'conversationId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'senderId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'readAt',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'favorite_product',
      dartName: 'FavoriteProduct',
      schema: 'public',
      module: 'meer',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'userId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'productId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'favorite_product_fk_0',
          columns: ['userId'],
          referenceTable: 'user',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'favorite_product_fk_1',
          columns: ['productId'],
          referenceTable: 'product',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'favorite_product_user_product_unique_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'userId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'productId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'google_account_merge_request',
      dartName: 'GoogleAccountMergeRequest',
      schema: 'public',
      module: 'meer',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'requestTokenHash',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'userToKeepId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'userToRemoveId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'googleUserIdentifierHash',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'expiresAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'google_account_merge_request_token_hash_unique_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'requestTokenHash',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'google_account_merge_request_secondary_expiry_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'userToRemoveId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'expiresAt',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'google_account_merge_request_primary_expiry_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'userToKeepId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'expiresAt',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'google_account_merge_request_expiry_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'expiresAt',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'notification_outbox',
      dartName: 'NotificationOutbox',
      schema: 'public',
      module: 'meer',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'recipientProfileId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'installationId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'orderId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'event',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'title',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'body',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'data',
          columnType: _isp.ColumnType.json,
          isNullable: false,
          dartType: 'Map<String,String>',
        ),
        _isp.ColumnDefinition(
          name: 'status',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
          columnDefault: '\'pending\'',
        ),
        _isp.ColumnDefinition(
          name: 'attemptCount',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
          columnDefault: '0',
        ),
        _isp.ColumnDefinition(
          name: 'nextAttemptAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
          columnDefault: 'now',
        ),
        _isp.ColumnDefinition(
          name: 'lockedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'lastError',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
          columnDefault: 'now',
        ),
        _isp.ColumnDefinition(
          name: 'sentAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'dedupeKey',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'notification_outbox_dedupe_key_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'dedupeKey',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'notification_outbox_status_next_attempt_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'status',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'nextAttemptAt',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'order_conversation',
      dartName: 'OrderConversation',
      schema: 'public',
      module: 'meer',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'orderId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'status',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
          columnDefault: '\'open\'',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
          columnDefault: 'now',
        ),
        _isp.ColumnDefinition(
          name: 'closeAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'closedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'lastMessageAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'order_conversation_fk_0',
          columns: ['orderId'],
          referenceTable: 'order_info',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'order_conversation_order_id_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'orderId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'order_conversation_status_close_at_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'status',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'closeAt',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'order_info',
      dartName: 'OrderInfo',
      schema: 'public',
      module: 'meer',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'customerId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'sellerId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'driverId',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'status',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'totalAmount',
          columnType: _isp.ColumnType.doublePrecision,
          isNullable: false,
          dartType: 'double',
        ),
        _isp.ColumnDefinition(
          name: 'fulfillmentMethod',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
          columnDefault: '\'delivery\'',
        ),
        _isp.ColumnDefinition(
          name: 'productsSubtotal',
          columnType: _isp.ColumnType.doublePrecision,
          isNullable: true,
          dartType: 'double?',
        ),
        _isp.ColumnDefinition(
          name: 'deliveryFee',
          columnType: _isp.ColumnType.doublePrecision,
          isNullable: false,
          dartType: 'double',
          columnDefault: '0',
        ),
        _isp.ColumnDefinition(
          name: 'deliveryAddress',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'deliveryLatitude',
          columnType: _isp.ColumnType.doublePrecision,
          isNullable: true,
          dartType: 'double?',
        ),
        _isp.ColumnDefinition(
          name: 'deliveryLongitude',
          columnType: _isp.ColumnType.doublePrecision,
          isNullable: true,
          dartType: 'double?',
        ),
        _isp.ColumnDefinition(
          name: 'pickupAddress',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'commissionBaseAmount',
          columnType: _isp.ColumnType.doublePrecision,
          isNullable: true,
          dartType: 'double?',
        ),
        _isp.ColumnDefinition(
          name: 'commissionRate',
          columnType: _isp.ColumnType.doublePrecision,
          isNullable: true,
          dartType: 'double?',
        ),
        _isp.ColumnDefinition(
          name: 'commissionAmount',
          columnType: _isp.ColumnType.doublePrecision,
          isNullable: true,
          dartType: 'double?',
        ),
        _isp.ColumnDefinition(
          name: 'paymentMethod',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
          columnDefault: '\'manual\'',
        ),
        _isp.ColumnDefinition(
          name: 'paymentStatus',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
          columnDefault: '\'unpaid\'',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'order_info_fk_0',
          columns: ['customerId'],
          referenceTable: 'user',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'order_info_fk_1',
          columns: ['sellerId'],
          referenceTable: 'user',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'order_info_fk_2',
          columns: ['driverId'],
          referenceTable: 'user',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
      ],
      indexes: [],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'order_item',
      dartName: 'OrderItem',
      schema: 'public',
      module: 'meer',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'orderId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'productId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'quantity',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'price',
          columnType: _isp.ColumnType.doublePrecision,
          isNullable: false,
          dartType: 'double',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'order_item_fk_0',
          columns: ['orderId'],
          referenceTable: 'order_info',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'order_item_fk_1',
          columns: ['productId'],
          referenceTable: 'product',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
      ],
      indexes: [],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'otp_attempt',
      dartName: 'OtpAttempt',
      schema: 'public',
      module: 'meer',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'phoneHash',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'ipHash',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'purpose',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'otp_attempt_phone_purpose_created_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'phoneHash',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'purpose',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'createdAt',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'otp_attempt_ip_purpose_created_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'ipHash',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'purpose',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'createdAt',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'otp_attempt_purpose_created_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'purpose',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'createdAt',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'otp_attempt_created_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'createdAt',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'phone_account_merge_request',
      dartName: 'PhoneAccountMergeRequest',
      schema: 'public',
      module: 'meer',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'requestTokenHash',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'userToKeepId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'userToRemoveId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'phone',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'expiresAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'phone_account_merge_request_token_hash_unique_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'requestTokenHash',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'phone_account_merge_request_phone_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'phone',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'phone_account_merge_request_secondary_expiry_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'userToRemoveId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'expiresAt',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'phone_account_merge_request_primary_expiry_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'userToKeepId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'expiresAt',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'phone_account_merge_request_expiry_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'expiresAt',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'phone_auth_account',
      dartName: 'PhoneAuthAccount',
      schema: 'public',
      module: 'meer',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'authUserId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'phone',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'phone_auth_account_fk_0',
          columns: ['authUserId'],
          referenceTable: 'serverpod_auth_core_user',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'phone_auth_account_phone_unique_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'phone',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'product',
      dartName: 'Product',
      schema: 'public',
      module: 'meer',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'sellerId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'name',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'description',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'price',
          columnType: _isp.ColumnType.doublePrecision,
          isNullable: false,
          dartType: 'double',
        ),
        _isp.ColumnDefinition(
          name: 'imageUrl',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'isAvailable',
          columnType: _isp.ColumnType.boolean,
          isNullable: false,
          dartType: 'bool',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'product_fk_0',
          columns: ['sellerId'],
          referenceTable: 'user',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.noAction,
          matchType: null,
        ),
      ],
      indexes: [],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'user',
      dartName: 'MeerUserProfile',
      schema: 'public',
      module: 'meer',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'authUserId',
          columnType: _isp.ColumnType.uuid,
          isNullable: true,
          dartType: 'UuidValue?',
        ),
        _isp.ColumnDefinition(
          name: 'fullName',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'phone',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'email',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'role',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'isSeller',
          columnType: _isp.ColumnType.boolean,
          isNullable: false,
          dartType: 'bool',
          columnDefault: 'false',
        ),
        _isp.ColumnDefinition(
          name: 'address',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'latitude',
          columnType: _isp.ColumnType.doublePrecision,
          isNullable: true,
          dartType: 'double?',
        ),
        _isp.ColumnDefinition(
          name: 'longitude',
          columnType: _isp.ColumnType.doublePrecision,
          isNullable: true,
          dartType: 'double?',
        ),
        _isp.ColumnDefinition(
          name: 'storeName',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'storeDescription',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'storeAddress',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'storeCity',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'protocol:MeerCity?',
        ),
        _isp.ColumnDefinition(
          name: 'storeDistrict',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'storeLatitude',
          columnType: _isp.ColumnType.doublePrecision,
          isNullable: true,
          dartType: 'double?',
        ),
        _isp.ColumnDefinition(
          name: 'storeLongitude',
          columnType: _isp.ColumnType.doublePrecision,
          isNullable: true,
          dartType: 'double?',
        ),
        _isp.ColumnDefinition(
          name: 'offersDelivery',
          columnType: _isp.ColumnType.boolean,
          isNullable: false,
          dartType: 'bool',
          columnDefault: 'false',
        ),
        _isp.ColumnDefinition(
          name: 'deliveryFee',
          columnType: _isp.ColumnType.doublePrecision,
          isNullable: false,
          dartType: 'double',
          columnDefault: '0',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'user_fk_0',
          columns: ['authUserId'],
          referenceTable: 'serverpod_auth_core_user',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'user_auth_user_id_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'authUserId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'user_device_installation',
      dartName: 'UserDeviceInstallation',
      schema: 'public',
      module: 'meer',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'authUserId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'installationId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'platform',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
          columnDefault: 'now',
        ),
        _isp.ColumnDefinition(
          name: 'lastSeenAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
          columnDefault: 'now',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'user_device_installation_fk_0',
          columns: ['authUserId'],
          referenceTable: 'serverpod_auth_core_user',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'user_device_installation__installationId__unique_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'installationId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'user_device_installation_auth_user_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'authUserId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    ..._iais.Protocol.targetTableDefinitions,
    ..._i1n3uhu0.Protocol.targetTableDefinitions,
    ..._iacs.Protocol.targetTableDefinitions,
    ..._isp.Protocol.targetTableDefinitions,
  ];

  static String? getClassNameFromObjectJson(dynamic data) {
    if (data is! Map) return null;
    final className = data['__className__'] as String?;
    return className;
  }

  @override
  T deserialize<T>(
    dynamic data, [
    Type? t,
  ]) {
    t ??= T;

    final dataClassName = getClassNameFromObjectJson(data);
    if (dataClassName != null && dataClassName != getClassNameForType(t)) {
      try {
        return deserializeByClassName({
          'className': dataClassName,
          'data': data,
        });
      } on _is.DeserializationClassNameNotFoundException catch (_) {
        // If the className is not recognized (e.g., older client receiving
        // data with a new subtype), fall back to deserializing without the
        // className, using the expected type T.
      }
    }

    if (t == _irr9fep1.ConversationClosureFutureCallCloseConversationModel) {
      return _irr9fep1
              .ConversationClosureFutureCallCloseConversationModel.fromJson(
            data,
          )
          as T;
    }
    if (t == _izw8z7ou.Greeting) {
      return _izw8z7ou.Greeting.fromJson(data) as T;
    }
    if (t == _ii0ycxhg.MeerUserProfile) {
      return _ii0ycxhg.MeerUserProfile.fromJson(data) as T;
    }
    if (t == _iodaj5xe.CartItemPresentation) {
      return _iodaj5xe.CartItemPresentation.fromJson(data) as T;
    }
    if (t == _ivirwujx.CartItemRecord) {
      return _ivirwujx.CartItemRecord.fromJson(data) as T;
    }
    if (t == _im0hjx7i.ChatMessage) {
      return _im0hjx7i.ChatMessage.fromJson(data) as T;
    }
    if (t == _imhydche.ChatStreamEvent) {
      return _imhydche.ChatStreamEvent.fromJson(data) as T;
    }
    if (t == _i33a6to5.ConversationPresentation) {
      return _i33a6to5.ConversationPresentation.fromJson(data) as T;
    }
    if (t == _i8l2y79r.FavoriteProduct) {
      return _i8l2y79r.FavoriteProduct.fromJson(data) as T;
    }
    if (t == _i1987ehs.GoogleAccountMergeRequest) {
      return _i1987ehs.GoogleAccountMergeRequest.fromJson(data) as T;
    }
    if (t == _idqy10te.GoogleAccountMergeRequestInfo) {
      return _idqy10te.GoogleAccountMergeRequestInfo.fromJson(data) as T;
    }
    if (t == _ir1pddjn.ImageUploadDescription) {
      return _ir1pddjn.ImageUploadDescription.fromJson(data) as T;
    }
    if (t == _ieguotw7.LinkedAuthMethods) {
      return _ieguotw7.LinkedAuthMethods.fromJson(data) as T;
    }
    if (t == _idc5ggrx.MeerCity) {
      return _idc5ggrx.MeerCity.fromJson(data) as T;
    }
    if (t == _ixmkl8ss.MeerException) {
      return _ixmkl8ss.MeerException.fromJson(data) as T;
    }
    if (t == _icptlhmq.NotificationOutbox) {
      return _icptlhmq.NotificationOutbox.fromJson(data) as T;
    }
    if (t == _i4jr03bl.OrderConversation) {
      return _i4jr03bl.OrderConversation.fromJson(data) as T;
    }
    if (t == _ig93noqx.OrderInfo) {
      return _ig93noqx.OrderInfo.fromJson(data) as T;
    }
    if (t == _iae72vfi.OrderItem) {
      return _iae72vfi.OrderItem.fromJson(data) as T;
    }
    if (t == _i52izl0k.OrderItemRequest) {
      return _i52izl0k.OrderItemRequest.fromJson(data) as T;
    }
    if (t == _ipeun42e.OrderPresentation) {
      return _ipeun42e.OrderPresentation.fromJson(data) as T;
    }
    if (t == _ikhbvwle.OrderStreamEvent) {
      return _ikhbvwle.OrderStreamEvent.fromJson(data) as T;
    }
    if (t == _iqg2um0o.OtpAttempt) {
      return _iqg2um0o.OtpAttempt.fromJson(data) as T;
    }
    if (t == _i2xv71rz.PhoneAccountMergeRequest) {
      return _i2xv71rz.PhoneAccountMergeRequest.fromJson(data) as T;
    }
    if (t == _i5qy69x3.PhoneAccountMergeRequestInfo) {
      return _i5qy69x3.PhoneAccountMergeRequestInfo.fromJson(data) as T;
    }
    if (t == _iv7s17wm.PhoneAuthAccount) {
      return _iv7s17wm.PhoneAuthAccount.fromJson(data) as T;
    }
    if (t == _iu539ble.PhoneAuthResult) {
      return _iu539ble.PhoneAuthResult.fromJson(data) as T;
    }
    if (t == _ituym4ed.PhoneLinkStatus) {
      return _ituym4ed.PhoneLinkStatus.fromJson(data) as T;
    }
    if (t == _ispsuxb0.PhoneLinkVerificationResult) {
      return _ispsuxb0.PhoneLinkVerificationResult.fromJson(data) as T;
    }
    if (t == _igfqb4xa.Product) {
      return _igfqb4xa.Product.fromJson(data) as T;
    }
    if (t == _i2cwna2j.ProductPage) {
      return _i2cwna2j.ProductPage.fromJson(data) as T;
    }
    if (t == _i1kvhqyp.ProductPresentation) {
      return _i1kvhqyp.ProductPresentation.fromJson(data) as T;
    }
    if (t == _ivfi51ga.ProductPresentationPage) {
      return _ivfi51ga.ProductPresentationPage.fromJson(data) as T;
    }
    if (t == _iigi60b2.SellerPublicInfo) {
      return _iigi60b2.SellerPublicInfo.fromJson(data) as T;
    }
    if (t == _iavwcg9k.UserDeviceInstallation) {
      return _iavwcg9k.UserDeviceInstallation.fromJson(data) as T;
    }
    if (t ==
        _is
            .getType<
              _irr9fep1.ConversationClosureFutureCallCloseConversationModel?
            >()) {
      return (data != null
              ? _irr9fep1
                    .ConversationClosureFutureCallCloseConversationModel.fromJson(
                  data,
                )
              : null)
          as T;
    }
    if (t == _is.getType<_izw8z7ou.Greeting?>()) {
      return (data != null ? _izw8z7ou.Greeting.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ii0ycxhg.MeerUserProfile?>()) {
      return (data != null ? _ii0ycxhg.MeerUserProfile.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_iodaj5xe.CartItemPresentation?>()) {
      return (data != null
              ? _iodaj5xe.CartItemPresentation.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ivirwujx.CartItemRecord?>()) {
      return (data != null ? _ivirwujx.CartItemRecord.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_im0hjx7i.ChatMessage?>()) {
      return (data != null ? _im0hjx7i.ChatMessage.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_imhydche.ChatStreamEvent?>()) {
      return (data != null ? _imhydche.ChatStreamEvent.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i33a6to5.ConversationPresentation?>()) {
      return (data != null
              ? _i33a6to5.ConversationPresentation.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i8l2y79r.FavoriteProduct?>()) {
      return (data != null ? _i8l2y79r.FavoriteProduct.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i1987ehs.GoogleAccountMergeRequest?>()) {
      return (data != null
              ? _i1987ehs.GoogleAccountMergeRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_idqy10te.GoogleAccountMergeRequestInfo?>()) {
      return (data != null
              ? _idqy10te.GoogleAccountMergeRequestInfo.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ir1pddjn.ImageUploadDescription?>()) {
      return (data != null
              ? _ir1pddjn.ImageUploadDescription.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ieguotw7.LinkedAuthMethods?>()) {
      return (data != null ? _ieguotw7.LinkedAuthMethods.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_idc5ggrx.MeerCity?>()) {
      return (data != null ? _idc5ggrx.MeerCity.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ixmkl8ss.MeerException?>()) {
      return (data != null ? _ixmkl8ss.MeerException.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_icptlhmq.NotificationOutbox?>()) {
      return (data != null ? _icptlhmq.NotificationOutbox.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i4jr03bl.OrderConversation?>()) {
      return (data != null ? _i4jr03bl.OrderConversation.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ig93noqx.OrderInfo?>()) {
      return (data != null ? _ig93noqx.OrderInfo.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_iae72vfi.OrderItem?>()) {
      return (data != null ? _iae72vfi.OrderItem.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i52izl0k.OrderItemRequest?>()) {
      return (data != null ? _i52izl0k.OrderItemRequest.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ipeun42e.OrderPresentation?>()) {
      return (data != null ? _ipeun42e.OrderPresentation.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ikhbvwle.OrderStreamEvent?>()) {
      return (data != null ? _ikhbvwle.OrderStreamEvent.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_iqg2um0o.OtpAttempt?>()) {
      return (data != null ? _iqg2um0o.OtpAttempt.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i2xv71rz.PhoneAccountMergeRequest?>()) {
      return (data != null
              ? _i2xv71rz.PhoneAccountMergeRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i5qy69x3.PhoneAccountMergeRequestInfo?>()) {
      return (data != null
              ? _i5qy69x3.PhoneAccountMergeRequestInfo.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_iv7s17wm.PhoneAuthAccount?>()) {
      return (data != null ? _iv7s17wm.PhoneAuthAccount.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_iu539ble.PhoneAuthResult?>()) {
      return (data != null ? _iu539ble.PhoneAuthResult.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ituym4ed.PhoneLinkStatus?>()) {
      return (data != null ? _ituym4ed.PhoneLinkStatus.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ispsuxb0.PhoneLinkVerificationResult?>()) {
      return (data != null
              ? _ispsuxb0.PhoneLinkVerificationResult.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_igfqb4xa.Product?>()) {
      return (data != null ? _igfqb4xa.Product.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i2cwna2j.ProductPage?>()) {
      return (data != null ? _i2cwna2j.ProductPage.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i1kvhqyp.ProductPresentation?>()) {
      return (data != null
              ? _i1kvhqyp.ProductPresentation.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ivfi51ga.ProductPresentationPage?>()) {
      return (data != null
              ? _ivfi51ga.ProductPresentationPage.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_iigi60b2.SellerPublicInfo?>()) {
      return (data != null ? _iigi60b2.SellerPublicInfo.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_iavwcg9k.UserDeviceInstallation?>()) {
      return (data != null
              ? _iavwcg9k.UserDeviceInstallation.fromJson(data)
              : null)
          as T;
    }
    if (t == Map<String, String>) {
      return (data as Map).map(
            (k, v) => MapEntry(deserialize<String>(k), deserialize<String>(v)),
          )
          as T;
    }
    if (t == List<_iae72vfi.OrderItem>) {
      return (data as List)
              .map((e) => deserialize<_iae72vfi.OrderItem>(e))
              .toList()
          as T;
    }
    if (t == _is.getType<List<_iae72vfi.OrderItem>?>()) {
      return (data != null
              ? (data as List)
                    .map((e) => deserialize<_iae72vfi.OrderItem>(e))
                    .toList()
              : null)
          as T;
    }
    if (t == List<_igfqb4xa.Product>) {
      return (data as List)
              .map((e) => deserialize<_igfqb4xa.Product>(e))
              .toList()
          as T;
    }
    if (t == List<_i1kvhqyp.ProductPresentation>) {
      return (data as List)
              .map((e) => deserialize<_i1kvhqyp.ProductPresentation>(e))
              .toList()
          as T;
    }
    if (t == List<_iud6fth6.CartItemPresentation>) {
      return (data as List)
              .map((e) => deserialize<_iud6fth6.CartItemPresentation>(e))
              .toList()
          as T;
    }
    if (t == List<_ilkgfc37.ConversationPresentation>) {
      return (data as List)
              .map((e) => deserialize<_ilkgfc37.ConversationPresentation>(e))
              .toList()
          as T;
    }
    if (t == List<_ifpe7sex.ChatMessage>) {
      return (data as List)
              .map((e) => deserialize<_ifpe7sex.ChatMessage>(e))
              .toList()
          as T;
    }
    if (t == List<_ik2srkvq.ProductPresentation>) {
      return (data as List)
              .map((e) => deserialize<_ik2srkvq.ProductPresentation>(e))
              .toList()
          as T;
    }
    if (t == List<_i4g4bzck.OrderItemRequest>) {
      return (data as List)
              .map((e) => deserialize<_i4g4bzck.OrderItemRequest>(e))
              .toList()
          as T;
    }
    if (t == List<_is56wy8u.OrderPresentation>) {
      return (data as List)
              .map((e) => deserialize<_is56wy8u.OrderPresentation>(e))
              .toList()
          as T;
    }
    try {
      return _iais.Protocol().deserialize<T>(data, t);
    } on _is.DeserializationTypeNotFoundException catch (_) {}
    try {
      return _i1n3uhu0.Protocol().deserialize<T>(data, t);
    } on _is.DeserializationTypeNotFoundException catch (_) {}
    try {
      return _iacs.Protocol().deserialize<T>(data, t);
    } on _is.DeserializationTypeNotFoundException catch (_) {}
    try {
      return _isp.Protocol().deserialize<T>(data, t);
    } on _is.DeserializationTypeNotFoundException catch (_) {}
    return super.deserialize<T>(data, t);
  }

  static String? getClassNameForType(Type type) {
    return switch (type) {
      _irr9fep1.ConversationClosureFutureCallCloseConversationModel =>
        'ConversationClosureFutureCallCloseConversationModel',
      _izw8z7ou.Greeting => 'Greeting',
      _ii0ycxhg.MeerUserProfile => 'MeerUserProfile',
      _iodaj5xe.CartItemPresentation => 'CartItemPresentation',
      _ivirwujx.CartItemRecord => 'CartItemRecord',
      _im0hjx7i.ChatMessage => 'ChatMessage',
      _imhydche.ChatStreamEvent => 'ChatStreamEvent',
      _i33a6to5.ConversationPresentation => 'ConversationPresentation',
      _i8l2y79r.FavoriteProduct => 'FavoriteProduct',
      _i1987ehs.GoogleAccountMergeRequest => 'GoogleAccountMergeRequest',
      _idqy10te.GoogleAccountMergeRequestInfo =>
        'GoogleAccountMergeRequestInfo',
      _ir1pddjn.ImageUploadDescription => 'ImageUploadDescription',
      _ieguotw7.LinkedAuthMethods => 'LinkedAuthMethods',
      _idc5ggrx.MeerCity => 'MeerCity',
      _ixmkl8ss.MeerException => 'MeerException',
      _icptlhmq.NotificationOutbox => 'NotificationOutbox',
      _i4jr03bl.OrderConversation => 'OrderConversation',
      _ig93noqx.OrderInfo => 'OrderInfo',
      _iae72vfi.OrderItem => 'OrderItem',
      _i52izl0k.OrderItemRequest => 'OrderItemRequest',
      _ipeun42e.OrderPresentation => 'OrderPresentation',
      _ikhbvwle.OrderStreamEvent => 'OrderStreamEvent',
      _iqg2um0o.OtpAttempt => 'OtpAttempt',
      _i2xv71rz.PhoneAccountMergeRequest => 'PhoneAccountMergeRequest',
      _i5qy69x3.PhoneAccountMergeRequestInfo => 'PhoneAccountMergeRequestInfo',
      _iv7s17wm.PhoneAuthAccount => 'PhoneAuthAccount',
      _iu539ble.PhoneAuthResult => 'PhoneAuthResult',
      _ituym4ed.PhoneLinkStatus => 'PhoneLinkStatus',
      _ispsuxb0.PhoneLinkVerificationResult => 'PhoneLinkVerificationResult',
      _igfqb4xa.Product => 'Product',
      _i2cwna2j.ProductPage => 'ProductPage',
      _i1kvhqyp.ProductPresentation => 'ProductPresentation',
      _ivfi51ga.ProductPresentationPage => 'ProductPresentationPage',
      _iigi60b2.SellerPublicInfo => 'SellerPublicInfo',
      _iavwcg9k.UserDeviceInstallation => 'UserDeviceInstallation',
      _ => null,
    };
  }

  @override
  String? getClassNameForObject(Object? data) {
    String? className = super.getClassNameForObject(data);
    if (className != null) return className;

    if (data is Map<String, dynamic> && data['__className__'] is String) {
      return (data['__className__'] as String).replaceFirst('meer.', '');
    }

    switch (data) {
      case _irr9fep1.ConversationClosureFutureCallCloseConversationModel():
        return 'ConversationClosureFutureCallCloseConversationModel';
      case _izw8z7ou.Greeting():
        return 'Greeting';
      case _ii0ycxhg.MeerUserProfile():
        return 'MeerUserProfile';
      case _iodaj5xe.CartItemPresentation():
        return 'CartItemPresentation';
      case _ivirwujx.CartItemRecord():
        return 'CartItemRecord';
      case _im0hjx7i.ChatMessage():
        return 'ChatMessage';
      case _imhydche.ChatStreamEvent():
        return 'ChatStreamEvent';
      case _i33a6to5.ConversationPresentation():
        return 'ConversationPresentation';
      case _i8l2y79r.FavoriteProduct():
        return 'FavoriteProduct';
      case _i1987ehs.GoogleAccountMergeRequest():
        return 'GoogleAccountMergeRequest';
      case _idqy10te.GoogleAccountMergeRequestInfo():
        return 'GoogleAccountMergeRequestInfo';
      case _ir1pddjn.ImageUploadDescription():
        return 'ImageUploadDescription';
      case _ieguotw7.LinkedAuthMethods():
        return 'LinkedAuthMethods';
      case _idc5ggrx.MeerCity():
        return 'MeerCity';
      case _ixmkl8ss.MeerException():
        return 'MeerException';
      case _icptlhmq.NotificationOutbox():
        return 'NotificationOutbox';
      case _i4jr03bl.OrderConversation():
        return 'OrderConversation';
      case _ig93noqx.OrderInfo():
        return 'OrderInfo';
      case _iae72vfi.OrderItem():
        return 'OrderItem';
      case _i52izl0k.OrderItemRequest():
        return 'OrderItemRequest';
      case _ipeun42e.OrderPresentation():
        return 'OrderPresentation';
      case _ikhbvwle.OrderStreamEvent():
        return 'OrderStreamEvent';
      case _iqg2um0o.OtpAttempt():
        return 'OtpAttempt';
      case _i2xv71rz.PhoneAccountMergeRequest():
        return 'PhoneAccountMergeRequest';
      case _i5qy69x3.PhoneAccountMergeRequestInfo():
        return 'PhoneAccountMergeRequestInfo';
      case _iv7s17wm.PhoneAuthAccount():
        return 'PhoneAuthAccount';
      case _iu539ble.PhoneAuthResult():
        return 'PhoneAuthResult';
      case _ituym4ed.PhoneLinkStatus():
        return 'PhoneLinkStatus';
      case _ispsuxb0.PhoneLinkVerificationResult():
        return 'PhoneLinkVerificationResult';
      case _igfqb4xa.Product():
        return 'Product';
      case _i2cwna2j.ProductPage():
        return 'ProductPage';
      case _i1kvhqyp.ProductPresentation():
        return 'ProductPresentation';
      case _ivfi51ga.ProductPresentationPage():
        return 'ProductPresentationPage';
      case _iigi60b2.SellerPublicInfo():
        return 'SellerPublicInfo';
      case _iavwcg9k.UserDeviceInstallation():
        return 'UserDeviceInstallation';
    }
    className = _iais.Protocol().getClassNameForObject(data);
    if (className != null) {
      return className.contains('.')
          ? className
          : 'serverpod_auth_idp.$className';
    }
    className = _i1n3uhu0.Protocol().getClassNameForObject(data);
    if (className != null) {
      return className.contains('.') ? className : 'serverpod_auth.$className';
    }
    className = _iacs.Protocol().getClassNameForObject(data);
    if (className != null) {
      return className.contains('.')
          ? className
          : 'serverpod_auth_core.$className';
    }
    className = _isp.Protocol().getClassNameForObject(data);
    if (className != null) {
      return className.contains('.') ? className : 'serverpod.$className';
    }
    return null;
  }

  @override
  dynamic deserializeByClassName(Map<String, dynamic> data) {
    var dataClassName = data['className'];
    if (dataClassName is! String) {
      return super.deserializeByClassName(data);
    }
    if (dataClassName ==
        'ConversationClosureFutureCallCloseConversationModel') {
      return deserialize<
        _irr9fep1.ConversationClosureFutureCallCloseConversationModel
      >(data['data']);
    }
    if (dataClassName == 'Greeting') {
      return deserialize<_izw8z7ou.Greeting>(data['data']);
    }
    if (dataClassName == 'MeerUserProfile') {
      return deserialize<_ii0ycxhg.MeerUserProfile>(data['data']);
    }
    if (dataClassName == 'CartItemPresentation') {
      return deserialize<_iodaj5xe.CartItemPresentation>(data['data']);
    }
    if (dataClassName == 'CartItemRecord') {
      return deserialize<_ivirwujx.CartItemRecord>(data['data']);
    }
    if (dataClassName == 'ChatMessage') {
      return deserialize<_im0hjx7i.ChatMessage>(data['data']);
    }
    if (dataClassName == 'ChatStreamEvent') {
      return deserialize<_imhydche.ChatStreamEvent>(data['data']);
    }
    if (dataClassName == 'ConversationPresentation') {
      return deserialize<_i33a6to5.ConversationPresentation>(data['data']);
    }
    if (dataClassName == 'FavoriteProduct') {
      return deserialize<_i8l2y79r.FavoriteProduct>(data['data']);
    }
    if (dataClassName == 'GoogleAccountMergeRequest') {
      return deserialize<_i1987ehs.GoogleAccountMergeRequest>(data['data']);
    }
    if (dataClassName == 'GoogleAccountMergeRequestInfo') {
      return deserialize<_idqy10te.GoogleAccountMergeRequestInfo>(data['data']);
    }
    if (dataClassName == 'ImageUploadDescription') {
      return deserialize<_ir1pddjn.ImageUploadDescription>(data['data']);
    }
    if (dataClassName == 'LinkedAuthMethods') {
      return deserialize<_ieguotw7.LinkedAuthMethods>(data['data']);
    }
    if (dataClassName == 'MeerCity') {
      return deserialize<_idc5ggrx.MeerCity>(data['data']);
    }
    if (dataClassName == 'MeerException') {
      return deserialize<_ixmkl8ss.MeerException>(data['data']);
    }
    if (dataClassName == 'NotificationOutbox') {
      return deserialize<_icptlhmq.NotificationOutbox>(data['data']);
    }
    if (dataClassName == 'OrderConversation') {
      return deserialize<_i4jr03bl.OrderConversation>(data['data']);
    }
    if (dataClassName == 'OrderInfo') {
      return deserialize<_ig93noqx.OrderInfo>(data['data']);
    }
    if (dataClassName == 'OrderItem') {
      return deserialize<_iae72vfi.OrderItem>(data['data']);
    }
    if (dataClassName == 'OrderItemRequest') {
      return deserialize<_i52izl0k.OrderItemRequest>(data['data']);
    }
    if (dataClassName == 'OrderPresentation') {
      return deserialize<_ipeun42e.OrderPresentation>(data['data']);
    }
    if (dataClassName == 'OrderStreamEvent') {
      return deserialize<_ikhbvwle.OrderStreamEvent>(data['data']);
    }
    if (dataClassName == 'OtpAttempt') {
      return deserialize<_iqg2um0o.OtpAttempt>(data['data']);
    }
    if (dataClassName == 'PhoneAccountMergeRequest') {
      return deserialize<_i2xv71rz.PhoneAccountMergeRequest>(data['data']);
    }
    if (dataClassName == 'PhoneAccountMergeRequestInfo') {
      return deserialize<_i5qy69x3.PhoneAccountMergeRequestInfo>(data['data']);
    }
    if (dataClassName == 'PhoneAuthAccount') {
      return deserialize<_iv7s17wm.PhoneAuthAccount>(data['data']);
    }
    if (dataClassName == 'PhoneAuthResult') {
      return deserialize<_iu539ble.PhoneAuthResult>(data['data']);
    }
    if (dataClassName == 'PhoneLinkStatus') {
      return deserialize<_ituym4ed.PhoneLinkStatus>(data['data']);
    }
    if (dataClassName == 'PhoneLinkVerificationResult') {
      return deserialize<_ispsuxb0.PhoneLinkVerificationResult>(data['data']);
    }
    if (dataClassName == 'Product') {
      return deserialize<_igfqb4xa.Product>(data['data']);
    }
    if (dataClassName == 'ProductPage') {
      return deserialize<_i2cwna2j.ProductPage>(data['data']);
    }
    if (dataClassName == 'ProductPresentation') {
      return deserialize<_i1kvhqyp.ProductPresentation>(data['data']);
    }
    if (dataClassName == 'ProductPresentationPage') {
      return deserialize<_ivfi51ga.ProductPresentationPage>(data['data']);
    }
    if (dataClassName == 'SellerPublicInfo') {
      return deserialize<_iigi60b2.SellerPublicInfo>(data['data']);
    }
    if (dataClassName == 'UserDeviceInstallation') {
      return deserialize<_iavwcg9k.UserDeviceInstallation>(data['data']);
    }
    if (dataClassName.startsWith('serverpod_auth_idp.')) {
      data['className'] = dataClassName.substring(19);
      return _iais.Protocol().deserializeByClassName(data);
    }
    if (dataClassName.startsWith('serverpod_auth.')) {
      data['className'] = dataClassName.substring(15);
      return _i1n3uhu0.Protocol().deserializeByClassName(data);
    }
    if (dataClassName.startsWith('serverpod_auth_core.')) {
      data['className'] = dataClassName.substring(20);
      return _iacs.Protocol().deserializeByClassName(data);
    }
    if (dataClassName.startsWith('serverpod.')) {
      data['className'] = dataClassName.substring(10);
      return _isp.Protocol().deserializeByClassName(data);
    }
    return super.deserializeByClassName(data);
  }

  void _registerHostProtocols() {
    _iais.Protocol().registerHostProtocol('meer', this);
    _i1n3uhu0.Protocol().registerHostProtocol('meer', this);
    _iacs.Protocol().registerHostProtocol('meer', this);
  }

  @override
  _is.Table? getTableForType(Type t) {
    {
      var table = _iais.Protocol().getTableForType(t);
      if (table != null) {
        return table;
      }
    }
    {
      var table = _i1n3uhu0.Protocol().getTableForType(t);
      if (table != null) {
        return table;
      }
    }
    {
      var table = _iacs.Protocol().getTableForType(t);
      if (table != null) {
        return table;
      }
    }
    {
      var table = _isp.Protocol().getTableForType(t);
      if (table != null) {
        return table;
      }
    }
    switch (t) {
      case _ii0ycxhg.MeerUserProfile:
        return _ii0ycxhg.MeerUserProfile.t;
      case _ivirwujx.CartItemRecord:
        return _ivirwujx.CartItemRecord.t;
      case _im0hjx7i.ChatMessage:
        return _im0hjx7i.ChatMessage.t;
      case _i8l2y79r.FavoriteProduct:
        return _i8l2y79r.FavoriteProduct.t;
      case _i1987ehs.GoogleAccountMergeRequest:
        return _i1987ehs.GoogleAccountMergeRequest.t;
      case _icptlhmq.NotificationOutbox:
        return _icptlhmq.NotificationOutbox.t;
      case _i4jr03bl.OrderConversation:
        return _i4jr03bl.OrderConversation.t;
      case _ig93noqx.OrderInfo:
        return _ig93noqx.OrderInfo.t;
      case _iae72vfi.OrderItem:
        return _iae72vfi.OrderItem.t;
      case _iqg2um0o.OtpAttempt:
        return _iqg2um0o.OtpAttempt.t;
      case _i2xv71rz.PhoneAccountMergeRequest:
        return _i2xv71rz.PhoneAccountMergeRequest.t;
      case _iv7s17wm.PhoneAuthAccount:
        return _iv7s17wm.PhoneAuthAccount.t;
      case _igfqb4xa.Product:
        return _igfqb4xa.Product.t;
      case _iavwcg9k.UserDeviceInstallation:
        return _iavwcg9k.UserDeviceInstallation.t;
    }
    return null;
  }

  @override
  List<_isp.TableDefinition> getTargetTableDefinitions() =>
      targetTableDefinitions;

  @override
  String getModuleName() => 'meer';

  /// Maps any `Record`s known to this [Protocol] to their JSON representation
  ///
  /// Throws in case the record type is not known.
  ///
  /// This method will return `null` (only) for `null` inputs.
  Map<String, dynamic>? mapRecordToJson(Record? record) {
    if (record == null) {
      return null;
    }
    try {
      return _iais.Protocol().mapRecordToJson(record);
    } catch (_) {}
    try {
      return _i1n3uhu0.Protocol().mapRecordToJson(record);
    } catch (_) {}
    try {
      return _iacs.Protocol().mapRecordToJson(record);
    } catch (_) {}
    throw Exception('Unsupported record type ${record.runtimeType}');
  }
}
