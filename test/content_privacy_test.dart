import 'package:flutter_test/flutter_test.dart';
import 'package:talkie/models/menfess_model.dart';
import 'package:talkie/services/database_api_service.dart';
import 'package:talkie/widgets/content_actions.dart';

void main() {
  test('repost privacy labels and descriptions match the three options', () {
    expect(repostPrivacyLabel(repostPrivacyOnlyMe), 'Hanya Saya');
    expect(repostPrivacyLabel(repostPrivacyFriends), 'Teman');
    expect(repostPrivacyLabel(repostPrivacyEveryone), 'Semua Orang');
    expect(repostPrivacyLabel(null), 'Semua Orang');
    expect(repostPrivacyLabel('unknown'), 'Semua Orang');

    for (final value in const [
      repostPrivacyOnlyMe,
      repostPrivacyFriends,
      repostPrivacyEveryone,
    ]) {
      expect(repostPrivacyDescription(value), isNotEmpty);
    }
  });

  test('post model keeps mutable repost state and ownership metadata', () {
    final post = MenfessPost(
      id: 'post_1',
      authorName: 'Owner',
      authorHandle: '@owner',
      timeAgo: 'Baru saja',
      content: 'Isi',
      tag: '#Curhat',
      isOwner: true,
    );

    expect(post.isOwner, isTrue);
    expect(post.isReposted, isFalse);
    expect(post.repostPrivacy, isNull);

    post.isReposted = true;
    post.repostPrivacy = repostPrivacyFriends;
    post.repostCount = 3;

    expect(post.isReposted, isTrue);
    expect(post.repostPrivacy, 'friends');
    expect(post.formattedReposts, '3');
  });

  test('mutation result factories represent success and network failure', () {
    final deleted = ContentMutationResult.success();
    expect(deleted.success, isTrue);
    expect(deleted.errorMessage, isNull);

    final deleteFailed = ContentMutationResult.failure('Koneksi gagal');
    expect(deleteFailed.success, isFalse);
    expect(deleteFailed.errorMessage, 'Koneksi gagal');

    final edited = CommentMutationResult.success(
      comment: MenfessComment(
        id: 'c1',
        authorName: 'A',
        timeAgo: 'Baru saja',
        text: 'Baru',
        isOwner: true,
      ),
      repliesCount: 2,
    );
    expect(edited.success, isTrue);
    expect(edited.comment?.text, 'Baru');
    expect(edited.repliesCount, 2);
    expect(CommentMutationResult.failure('Gagal').success, isFalse);

    final reposted = RepostMutationResult.success(
      isReposted: true,
      repostPrivacy: repostPrivacyOnlyMe,
      repostCount: 1,
    );
    expect(reposted.success, isTrue);
    expect(reposted.isReposted, isTrue);
    expect(reposted.repostPrivacy, 'only_me');
    expect(reposted.repostCount, 1);

    final unrepostFailed = RepostMutationResult.failure('Timeout');
    expect(unrepostFailed.success, isFalse);
    expect(unrepostFailed.isReposted, isFalse);
    expect(unrepostFailed.repostCount, 0);
  });
}
