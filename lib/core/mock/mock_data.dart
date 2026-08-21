import '../utils/geo.dart';
import '../../features/media/domain/media.dart';
import '../../features/auth/domain/app_user.dart';
import '../../features/friends/domain/friend_models.dart';
import '../../features/giftbox/domain/giftbox.dart';
import '../../features/messages/domain/chat_models.dart';
import '../../features/messages/domain/message_policy.dart';

/// In-memory fixtures used while the backend is being provisioned.
/// Everything here is replaced by real API responses once
/// `AppConfig.useMockData` is turned off — the shapes already match the DTOs.
abstract final class MockData {
  /// Fallback map centre (Istanbul) used until a real GPS fix arrives.
  static const double fallbackLat = 41.0082;
  static const double fallbackLng = 28.9784;

  static String avatar(int i) => 'https://i.pravatar.cc/240?img=$i';
  static String photo(String seed, {int w = 800, int h = 1000}) =>
      'https://picsum.photos/seed/$seed/$w/$h';

  /// Giftbox media is portrait, 1080x1920.
  static String portrait(String seed) => photo(seed, w: 1080, h: 1920);

  static final AppUser currentUser = AppUser(
    id: 'me',
    username: 'hazar',
    displayName: 'Hazar',
    friendCode: 'HAZAR-8K4P',
    avatar: Media.url(avatar(12), type: MediaType.avatar),
    bio: 'İstanbul. Sürprizleri sokakta bırakırım.',
    isPremium: false,
    postCount: 42,
    friendCount: 128,
    giftboxCount: 36,
  );

  static const _creators = <GiftboxCreator>[
    GiftboxCreator(id: 'u_emre', username: 'emre', displayName: 'Emre'),
    GiftboxCreator(id: 'u_ayse', username: 'ayse', displayName: 'Ayşe'),
    GiftboxCreator(id: 'u_can', username: 'cann', displayName: 'Can'),
    GiftboxCreator(id: 'u_zeynep', username: 'zeynepp', displayName: 'Zeynep'),
    GiftboxCreator(id: 'u_berk', username: 'berkk', displayName: 'Berk'),
    GiftboxCreator(id: 'u_elif', username: 'elifff', displayName: 'Elif'),
  ];

  static GiftboxCreator creatorAt(int i) {
    final c = _creators[i % _creators.length];
    return GiftboxCreator(
      id: c.id,
      username: c.username,
      displayName: c.displayName,
      avatar: Media.url(avatar(20 + i * 5), type: MediaType.avatar),
      isFriend: i.isEven,
    );
  }

  /// Deterministic scatter around [lat]/[lng] at *real* distances, so the
  /// access-radius circle drawn on the map agrees with the metres reported on
  /// each box. Bearings are fixed so markers do not jump between rebuilds.
  static List<Giftbox> giftboxesAround(double lat, double lng) {
    // (distance in metres, bearing-ish north/east split, minutes since drop)
    const placements = <(int, double, double, int)>[
      (120, 0.8, 0.6, 2),
      (350, -0.5, 0.87, 5),
      (780, 0.95, -0.3, 10),
      (1200, -0.6, -0.8, 15),
      (2800, 0.3, 0.95, 22),
      (4300, -0.9, 0.44, 40),
    ];

    final now = DateTime.now();
    return [
      for (var i = 0; i < placements.length; i++)
        _fixture(
          index: i,
          userLat: lat,
          userLng: lng,
          distance: placements[i].$1,
          north: placements[i].$2,
          east: placements[i].$3,
          minutesAgo: placements[i].$4,
          now: now,
        ),
    ];
  }

  /// Giftboxes the current user dropped. Only these carry reach analytics —
  /// the API never exposes another creator's viewers.
  static List<Giftbox> myGiftboxesAround(double lat, double lng) {
    final now = DateTime.now();
    final me = currentUser;

    Giftbox mine({
      required int index,
      required int distance,
      required int minutesAgo,
      required int viewerCount,
      required int mediaCount,
    }) {
      final position = Geo.offset(
        lat,
        lng,
        northMeters: distance * (index.isEven ? 0.7 : -0.55),
        eastMeters: distance * (index.isEven ? -0.71 : 0.83),
      );
      final createdAt = now.subtract(Duration(minutes: minutesAgo));
      return Giftbox(
        id: 'gb_mine_$index',
        creator: GiftboxCreator(
          id: me.id,
          username: me.username,
          displayName: me.displayName,
          avatar: me.avatar,
        ),
        latitude: position.$1,
        longitude: position.$2,
        createdAt: createdAt,
        expiresAt: createdAt.add(const Duration(hours: 24)),
        distanceMeters: Geo.distanceMeters(lat, lng, position.$1, position.$2),
        canOpen: true,
        isMine: true,
        media: [
          for (var m = 0; m < mediaCount; m++)
            Media.url(portrait('mine$index$m'), type: MediaType.giftbox),
        ],
        caption: _captions[(index + 3) % _captions.length],
        viewCount: viewerCount,
        viewers: [
          for (var v = 0; v < viewerCount.clamp(0, 6); v++)
            GiftboxViewer(
              id: 'u_viewer_${index}_$v',
              username: _viewerNames[v % _viewerNames.length],
              avatar: Media.url(avatar(60 + v * 4), type: MediaType.avatar),
              openedAt: createdAt.add(Duration(minutes: 3 + v * 17)),
            ),
        ],
      );
    }

    return [
      mine(
        index: 0,
        distance: 40,
        minutesAgo: 35,
        viewerCount: 4,
        mediaCount: 2,
      ),
      mine(
        index: 1,
        distance: 260,
        minutesAgo: 190,
        viewerCount: 0,
        mediaCount: 1,
      ),
    ];
  }

  static Giftbox _fixture({
    required int index,
    required double userLat,
    required double userLng,
    required int distance,
    required double north,
    required double east,
    required int minutesAgo,
    required DateTime now,
  }) {
    final position = Geo.offset(
      userLat,
      userLng,
      northMeters: distance * north,
      eastMeters: distance * east,
    );
    final createdAt = now.subtract(Duration(minutes: minutesAgo));
    final actualDistance = Geo.distanceMeters(
      userLat,
      userLng,
      position.$1,
      position.$2,
    );

    return Giftbox(
      id: 'gb_${index + 1}',
      creator: creatorAt(index),
      latitude: position.$1,
      longitude: position.$2,
      createdAt: createdAt,
      expiresAt: createdAt.add(const Duration(hours: 24)),
      distanceMeters: actualDistance,
      // Free tier: 1 km access radius. The server computes this for real.
      canOpen: actualDistance <= 1000,
      media: [
        Media.url(portrait('giftbox${index}a'), type: MediaType.giftbox),
        if (index.isEven)
          Media.url(portrait('giftbox${index}b'), type: MediaType.giftbox),
      ],
      caption: _captions[index % _captions.length],
      isPremiumCreator: index == 4,
    );
  }

  static const _viewerNames = ['deniz', 'mert', 'selin', 'kaan', 'ece', 'onur'];

  static const _captions = [
    'Umarım bunu gören birinin günü güzelleşir. ❤️',
    'Bu köşede güzel bir kahve içtim, sen de dene.',
    'Gün batımını kaçırma, tam 19:40.',
    'Buraya bir şey bıraktım, bulabilirsen senindir.',
    'Bugün çok iyi bir gündü. Paylaşmak istedim.',
    'Küçük bir hatırlatma: her şey yoluna girecek.',
  ];

  static final List<Conversation> conversations = [
    Conversation(
      id: 'c1',
      peer: ChatPeer(
        id: 'u_emre',
        username: 'emree',
        displayName: 'Emre',
        avatar: Media.url(avatar(20), type: MediaType.avatar),
        isOnline: true,
      ),
      lastMessagePreview: 'Merhaba! 👋',
      lastMessageAt: _at(10, 31),
      unreadCount: 2,
    ),
    Conversation(
      id: 'c2',
      peer: ChatPeer(
        id: 'u_ayse',
        username: 'aysee',
        displayName: 'Ayşe',
        avatar: Media.url(avatar(25), type: MediaType.avatar),
      ),
      lastMessagePreview: "Giftbox'u buldun mu?",
      lastMessageAt: _at(10, 24),
    ),
    Conversation(
      id: 'c3',
      peer: ChatPeer(
        id: 'u_can',
        username: 'cann',
        displayName: 'Can',
        avatar: Media.url(avatar(30), type: MediaType.avatar),
      ),
      lastMessagePreview: 'Evet, harikaydı! 🎁',
      lastMessageAt: _at(10, 18),
      lastMessageIsMine: true,
      lastMessageStatus: MessageStatus.read,
    ),
    Conversation(
      id: 'c4',
      peer: ChatPeer(
        id: 'u_zeynep',
        username: 'zeynepp',
        displayName: 'Zeynep',
        avatar: Media.url(avatar(35), type: MediaType.avatar),
      ),
      lastMessagePreview: 'Sesli mesaj',
      lastMessageAt: _at(9, 55),
      lastMessageKind: MessageKind.voice,
      lastMessageIsMine: true,
      lastMessageStatus: MessageStatus.read,
    ),
    Conversation(
      id: 'c5',
      peer: ChatPeer(
        id: 'u_berk',
        username: 'berkk',
        displayName: 'Berk',
        avatar: Media.url(avatar(40), type: MediaType.avatar),
      ),
      lastMessagePreview: 'Fotoğraf',
      lastMessageAt: _at(9, 42),
      lastMessageKind: MessageKind.image,
    ),
    Conversation(
      id: 'c6',
      peer: ChatPeer(
        id: 'u_elif',
        username: 'elifff',
        displayName: 'Elif',
        avatar: Media.url(avatar(45), type: MediaType.avatar),
      ),
      lastMessagePreview: 'Teşekkürler! ❤️',
      lastMessageAt: _at(9, 31),
    ),

    // Strangers who wrote once. Until accepted these are requests, not
    // conversations, and they can send nothing further.
    Conversation(
      id: 'r1',
      peer: ChatPeer(
        id: 'u_selin',
        username: 'selinn',
        displayName: 'Selin',
        avatar: Media.url(avatar(47), type: MediaType.avatar),
      ),
      lastMessagePreview: "Merhaba! Beyhekim'deki Giftbox senin miydi?",
      lastMessageAt: _at(11, 12),
      unreadCount: 1,
      kind: ConversationKind.request,
    ),
    Conversation(
      id: 'r2',
      peer: ChatPeer(
        id: 'u_kaan',
        username: 'kaan_',
        displayName: 'Kaan',
        avatar: Media.url(avatar(49), type: MediaType.avatar),
      ),
      lastMessagePreview: 'Fotoğraf çok güzel olmuş, nerede çektin?',
      lastMessageAt: _at(10, 47),
      unreadCount: 1,
      kind: ConversationKind.request,
    ),
  ];

  static List<ChatMessage> messagesFor(String conversationId) {
    final peerId = conversations
        .firstWhere(
          (c) => c.id == conversationId,
          orElse: () => conversations.first,
        )
        .peer
        .id;

    ChatMessage msg(
      String id,
      String text,
      bool mine,
      int h,
      int m, {
      MessageStatus status = MessageStatus.read,
    }) => ChatMessage(
      id: id,
      conversationId: conversationId,
      senderId: mine ? 'me' : peerId,
      createdAt: _at(h, m),
      isMine: mine,
      text: text,
      status: status,
    );

    return [
      msg('m1', 'Selam! 👋', false, 10, 30),
      msg('m2', 'Merhaba 😊', true, 10, 31),
      msg('m3', "Giftbox'un için teşekkürler, çok güzeldi! 🎁", false, 10, 32),
      msg('m4', 'Rica ederim! Umarım beğenmişsindir ❤️', true, 10, 33),
      msg('m5', 'Evet, harikaydı! 🙌', false, 10, 34),
      msg(
        'm6',
        'Ne zaman istersen yeniden bırakırım 😄',
        true,
        10,
        35,
        status: MessageStatus.delivered,
      ),
    ];
  }

  static final List<Friend> friends = [
    Friend(
      id: 'u_emre',
      username: 'emree',
      displayName: 'Emre',
      avatar: Media.url(avatar(20), type: MediaType.avatar),
      isOnline: true,
    ),
    Friend(
      id: 'u_ayse',
      username: 'aysee',
      displayName: 'Ayşe',
      avatar: Media.url(avatar(25), type: MediaType.avatar),
    ),
    Friend(
      id: 'u_can',
      username: 'cann',
      displayName: 'Can',
      avatar: Media.url(avatar(30), type: MediaType.avatar),
    ),
    Friend(
      id: 'u_zeynep',
      username: 'zeynepp',
      displayName: 'Zeynep',
      avatar: Media.url(avatar(35), type: MediaType.avatar),
    ),
    Friend(
      id: 'u_berk',
      username: 'berkk',
      displayName: 'Berk',
      avatar: Media.url(avatar(40), type: MediaType.avatar),
    ),
    Friend(
      id: 'u_elif',
      username: 'elifff',
      displayName: 'Elif',
      avatar: Media.url(avatar(45), type: MediaType.avatar),
    ),
  ];

  static final List<Friend> friendRequests = [
    Friend(
      id: 'u_deniz',
      username: 'deniz',
      displayName: 'Deniz',
      avatar: Media.url(avatar(51), type: MediaType.avatar),
      state: FriendshipState.pendingIncoming,
      mutualCount: 3,
    ),
    Friend(
      id: 'u_mert',
      username: 'mertt',
      displayName: 'Mert',
      avatar: Media.url(avatar(53), type: MediaType.avatar),
      state: FriendshipState.pendingIncoming,
      mutualCount: 1,
    ),
  ];

  static const List<GiftboxIcon> icons = [
    GiftboxIcon(id: 'basic', name: 'Basic', assetUrl: '', genderScope: 'None'),
    GiftboxIcon(
      id: 'male-basic',
      name: 'Male',
      assetUrl: '',
      genderScope: 'Male',
    ),
    GiftboxIcon(
      id: 'female-basic',
      name: 'Female',
      assetUrl: '',
      genderScope: 'Female',
    ),
    GiftboxIcon(
      id: 'premium-1',
      name: 'Premium',
      assetUrl: '',
      isPremium: true,
    ),
  ];

  static DateTime _at(int hour, int minute) {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day, hour, minute);
  }
}
