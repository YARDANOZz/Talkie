import 'package:flutter_test/flutter_test.dart';
import 'package:talkie/models/chat_model.dart';
import 'package:talkie/models/menfess_model.dart';
import 'package:talkie/services/database_api_service.dart';
import 'package:talkie/services/firebase_auth_service.dart';
import 'package:talkie/services/menfess_store.dart';
import 'package:talkie/services/user_session.dart';

void main() {
  setUp(() {
    UserSession.instance.clear();
    MenfessStore.instance.setPostsForTesting([]);
  });

  test('result mutasi interaksi menyimpan state dari server', () {
    final like = PostLikeMutationResult.success(
      likesCount: 4,
      isLiked: true,
    );
    expect(like.success, isTrue);
    expect(like.errorMessage, isNull);
    expect(like.likesCount, 4);
    expect(like.isLiked, isTrue);
    expect(PostLikeMutationResult.failure('Gagal').success, isFalse);

    final save = PostSaveMutationResult.success(isSaved: true);
    expect(save.success, isTrue);
    expect(save.isSaved, isTrue);
    expect(PostSaveMutationResult.failure('Gagal').isSaved, isFalse);

    final commentLike = CommentLikeMutationResult.success(
      likesCount: 2,
      isLiked: false,
    );
    expect(commentLike.success, isTrue);
    expect(commentLike.likesCount, 2);
    expect(commentLike.isLiked, isFalse);

    final post = MenfessPost(
      id: 'p1',
      authorName: 'Anonim',
      authorHandle: '@anonim',
      timeAgo: 'Baru saja',
      content: 'Isi',
      tag: '#Curhat',
    );
    final created = PostCreateMutationResult.success(post);
    expect(created.success, isTrue);
    expect(created.post?.id, 'p1');
    expect(PostCreateMutationResult.failure('Gagal').success, isFalse);

    final room = ChatRoomMutationResult.success(
      ChatRoom(
        id: 'chat_1',
        peerEmail: 'teman@unimal.ac.id',
        name: 'Teman',
        tag: 'Teman',
        avatarText: 'T',
        lastMessage: 'Halo',
        lastTime: 'Baru saja',
      ),
      reused: true,
    );
    expect(room.success, isTrue);
    expect(room.reused, isTrue);
    expect(room.room?.id, 'chat_1');

    final sent = ChatMessageMutationResult.success('msg_1');
    expect(sent.success, isTrue);
    expect(sent.messageId, 'msg_1');
    expect(ChatMessageMutationResult.failure('Gagal').success, isFalse);
  });

  test('fallback auth lokal nonaktif tanpa flag development', () async {
    final auth = FirebaseAuthService.instance;
    expect(auth.isFirebaseReady, isFalse);
    expect(auth.isLocalAuthFallbackAllowed, isFalse);

    final loginError = await auth.signInWithCampusEmail(
      email: 'contoh.250121021@unimal.ac.id',
      password: 'password123',
    );
    expect(loginError, contains('Login lokal dinonaktifkan'));
    expect(UserSession.instance.email, isEmpty);

    final registerError = await auth.registerWithCampusEmail(
      email: 'contoh.250121021@unimal.ac.id',
      password: 'password123',
      campus: UserSession.supportedCampuses.first,
      angkatan: '25',
    );
    expect(registerError, contains('Pendaftaran lokal dinonaktifkan'));
    expect(UserSession.instance.email, isEmpty);

    final resetError = await auth.sendPasswordResetEmail(
      'contoh.250121021@unimal.ac.id',
    );
    expect(resetError, contains('Firebase belum terhubung'));

    final linkError = await auth.signInWithEmailLink(
      email: 'contoh.250121021@unimal.ac.id',
      emailLink: 'https://talkie.example.com',
    );
    expect(linkError, contains('Login lokal dinonaktifkan'));
    expect(UserSession.instance.email, isEmpty);
  });

  test('MenfessStore hanya mengambil postingan berdasarkan ID persis', () {
    final post = MenfessPost(
      id: 'post_a',
      authorName: 'Anonim',
      authorHandle: '@anonim',
      timeAgo: 'Baru saja',
      content: 'Konten A',
      tag: '#Curhat',
    );
    MenfessStore.instance.setPostsForTesting([post]);

    expect(MenfessStore.instance.getPostById('post_a')?.content, 'Konten A');
    expect(MenfessStore.instance.getPostById('post_lain'), isNull);
  });
}
