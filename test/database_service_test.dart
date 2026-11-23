import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:swipeinn/core/services/database_service.dart';

void main() {
  late DatabaseService db;

  setUp(() {
    db = DatabaseService.instance;
    db.resetForTesting();
  });

  test('cloud misses evict stale mirrors but keep queued offline writes',
      () async {
    var readsAvailable = true;
    final client = SupabaseClient(
      'https://example.test',
      'test-key',
      httpClient: MockClient((request) async {
        final ok = readsAvailable && request.method == 'GET';
        return http.Response(
            ok ? '[]' : '{"message":"unavailable"}', ok ? 200 : 400,
            request: request,
            headers: {'content-type': 'application/json'});
      }),
    );
    addTearDown(client.dispose);
    final db = DatabaseService.withClientForTesting(client);
    Future<Map<String, dynamic>?> profile(String id) =>
        db.getDocument(collection: 'users', docId: id);
    Future<Map<String, dynamic>?> message(String id) => db.getSubdocument(
        parentCollection: 'matches',
        parentId: 'm',
        subcollection: 'messages',
        docId: id);
    Future<List<Map<String, dynamic>>> messages() => db.getSubcollection(
        parentCollection: 'matches', parentId: 'm', subcollection: 'messages');

    await db.cacheDocumentLocally(
        collection: 'users', docId: 'deleted', data: {'uid': 'deleted'});
    readsAvailable = false;
    expect((await profile('deleted'))?['uid'], 'deleted');
    readsAvailable = true;
    expect(await profile('deleted'), isNull);
    expect(await db.getLocalDocument(collection: 'users', docId: 'deleted'),
        isNull);
    expect(
        await db.setDocument(
            collection: 'users', docId: 'draft', data: {'uid': 'draft'}),
        isFalse);
    expect((await profile('draft'))?['uid'], 'draft');

    for (final id in ['stale-one', 'stale-list']) {
      db.cacheSubdocumentLocally(
          parentCollection: 'matches',
          parentId: 'm',
          subcollection: 'messages',
          docId: id,
          data: {'id': id});
    }
    expect(
        await db.setSubdocument(
            parentCollection: 'matches',
            parentId: 'm',
            subcollection: 'messages',
            docId: 'draft',
            data: {'id': 'draft', 'text': 'queued'}),
        isFalse);
    expect(await message('stale-one'), isNull);
    expect((await message('draft'))?['text'], 'queued');
    expect((await messages()).map((m) => m['id']), ['draft']);
    readsAvailable = false;
    expect((await messages()).map((m) => m['id']), ['draft']);
  });

  test('partial subdocument writes preserve the rest of the message', () async {
    const matchId = 'listing-1_uid-2';
    const messageId = 'proposal-1';

    await db.setSubdocument(
      parentCollection: 'matches',
      parentId: matchId,
      subcollection: 'messages',
      docId: messageId,
      data: {
        'id': messageId,
        'matchId': matchId,
        'senderUid': 'uid-2',
        'text': 'In-person inspection requested',
        'type': 'viewingProposal',
        'viewingDate': 1767571200000,
        'proposalStatus': 'pending',
        'sentAt': 1767268800000,
      },
    );

    await db.setSubdocument(
      parentCollection: 'matches',
      parentId: matchId,
      subcollection: 'messages',
      docId: messageId,
      data: {'proposalStatus': 'accepted'},
    );

    final message = await db.getSubdocument(
      parentCollection: 'matches',
      parentId: matchId,
      subcollection: 'messages',
      docId: messageId,
    );

    expect(message?['proposalStatus'], 'accepted');
    expect(message?['text'], 'In-person inspection requested');
    expect(message?['senderUid'], 'uid-2');
    expect(message?['type'], 'viewingProposal');
    expect(message?['sentAt'], 1767268800000);
  });

  test('sign-out clears private chats but keeps public listings', () async {
    await db.setDocument(
      collection: 'listings',
      docId: 'listing-1',
      data: {'id': 'listing-1', 'title': 'Lahug Studio'},
    );
    await db.setDocument(
      collection: 'matches',
      docId: 'listing-1_uid-2',
      data: {'id': 'listing-1_uid-2', 'messagesCount': 1},
    );
    await db.setSubdocument(
      parentCollection: 'matches',
      parentId: 'listing-1_uid-2',
      subcollection: 'messages',
      docId: 'message-1',
      data: {'id': 'message-1', 'text': 'See you Saturday.'},
    );

    await db.clearPrivateState();

    expect(
      await db.getLocalDocument(
          collection: 'matches', docId: 'listing-1_uid-2'),
      isNull,
    );
    expect(
      await db.getSubcollection(
        parentCollection: 'matches',
        parentId: 'listing-1_uid-2',
        subcollection: 'messages',
      ),
      isEmpty,
    );
    expect(
      await db.getLocalDocument(collection: 'listings', docId: 'listing-1'),
      isNotNull,
    );
  });

  test('sign-out drops the profile but keeps public listings', () async {
    await db.setDocument(
      collection: 'users',
      docId: 'uid-1',
      data: {'uid': 'uid-1', 'email': 'renter@example.com'},
    );
    await db.setDocument(
      collection: 'listings',
      docId: 'listing-1',
      data: {'id': 'listing-1', 'title': 'Lahug Studio'},
    );

    await db.clearAccountState('uid-1');

    expect(
      await db.getLocalDocument(collection: 'users', docId: 'uid-1'),
      isNull,
    );
    expect(
      await db.getLocalDocument(collection: 'listings', docId: 'listing-1'),
      isNotNull,
    );
  });

  test('a dead session clears every cached collection', () async {
    await db.setDocument(
      collection: 'users',
      docId: 'uid-1',
      data: {'uid': 'uid-1', 'email': 'renter@example.com'},
    );
    await db.setDocument(
      collection: 'listings',
      docId: 'listing-1',
      data: {'id': 'listing-1', 'title': 'Lahug Studio'},
    );
    await db.setDocument(
      collection: 'matches',
      docId: 'listing-1_uid-2',
      data: {'id': 'listing-1_uid-2', 'messagesCount': 1},
    );

    await db.clearAllLocalState();

    expect(
      await db.getLocalDocument(collection: 'users', docId: 'uid-1'),
      isNull,
    );
    expect(
      await db.getLocalDocument(collection: 'listings', docId: 'listing-1'),
      isNull,
    );
    expect(
      await db.getLocalDocument(
          collection: 'matches', docId: 'listing-1_uid-2'),
      isNull,
    );
  });
}
