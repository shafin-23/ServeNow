import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';

import '../../../bookings/presentation/providers/booking_related_provider.dart';
import '../../../bookings/presentation/screens/booking_details_screen.dart';
import '../../../bookings/presentation/screens/create_booking_screen.dart';
import '../../../profile/presentation/providers/profile_provider.dart';
import '../../../services/data/models/service_model.dart';
import '../../../services/presentation/screens/service_details_screen.dart';
import '../../../services/presentation/widgets/service_image.dart';
import '../../data/models/conversation_model.dart';
import '../../data/models/message_model.dart';
import '../providers/chat_provider.dart';

class ChatScreen extends ConsumerStatefulWidget {
  final ConversationModel conversation;
  final ServiceModel? service;
  final String otherUserName;
  final String? otherUserAvatarUrl;
  final String? otherUserRole;

  const ChatScreen({
    super.key,
    required this.conversation,
    this.service,
    this.otherUserName = 'Chat',
    this.otherUserAvatarUrl,
    this.otherUserRole,
  });

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  bool _isSending = false;
  bool _isMarkingRead = false;

  static const List<String> _quickQuestions = [
    'Is this service available today?',
    'What is included in this price?',
    'Do you serve my area?',
  ];

  String get _currentUserId => Supabase.instance.client.auth.currentUser!.id;

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  // Automatically mark incoming messages as read.
  Future<void> _markUnreadMessagesAsRead(
    List<MessageModel> messages,
  ) async {
    if (!mounted || _isMarkingRead) return;

    final hasUnread = messages.any(
      (message) =>
          message.senderId != _currentUserId && message.readAt == null,
    );

    if (!hasUnread) return;

    _isMarkingRead = true;

    try {
      await ref
          .read(chatControllerProvider.notifier)
          .markMessagesAsRead(widget.conversation.id);
    } catch (e) {
      debugPrint('MARK AS READ ERROR: $e');
    } finally {
      _isMarkingRead = false;
    }
  }

  void _scheduleReadCheck(List<MessageModel> messages) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _markUnreadMessagesAsRead(messages);
    });
  }

  Future<void> _sendMessage({String? overrideText}) async {
    final content = (overrideText ?? _messageController.text).trim();

    if (content.isEmpty || _isSending) return;

    setState(() => _isSending = true);
    if (overrideText == null) {
      _messageController.clear();
    }

    try {
      await ref.read(chatControllerProvider.notifier).sendMessage(
            conversationId: widget.conversation.id,
            content: content,
          );

      if (!mounted) return;

      _scrollToBottom();
    } catch (e) {
      if (!mounted) return;

      if (overrideText == null) {
        _messageController.text = content;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to send message: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
      }
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;

      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final conversationId = widget.conversation.id;
    final serviceId = widget.service?.id ?? widget.conversation.serviceId;

    // Keep inbox/unread realtime synced while inside this chat room.
    ref.watch(chatRealtimeProvider(conversationId));

    // Resolve participant name, avatar, and role cleanly via RLS-safe RPC.
    final participantAsync = ref.watch(
      conversationParticipantProvider(conversationId),
    );
    final myProfile = ref.watch(profileProvider).asData?.value;

    // Resolve service context (passed directly or loaded by conversation.serviceId).
    final fetchedService = widget.service == null && serviceId != null
        ? ref.watch(bookingServiceProvider(serviceId)).asData?.value
        : null;
    final resolvedService = widget.service ?? fetchedService;

    final participant = participantAsync.asData?.value;
    final resolvedName = participant?.displayName ??
        (widget.otherUserName.trim().isNotEmpty
            ? widget.otherUserName.trim()
            : 'ServeNow User');
    final resolvedAvatarUrl =
        participant?.avatarUrl ?? widget.otherUserAvatarUrl;
    final resolvedSubtitle = participant?.roleLabel ??
        (widget.otherUserRole == 'provider'
            ? 'Service Provider'
            : widget.otherUserRole == 'customer'
                ? 'Customer'
                : 'ServeNow Chat');

    // Live Supabase Realtime stream of messages (auto-updates without refresh).
    final messagesAsync = ref.watch(
      messagesStreamProvider(conversationId),
    );

    ref.listen<AsyncValue<List<MessageModel>>>(
      messagesStreamProvider(conversationId),
      (previous, next) {
        next.whenData((messages) {
          _markUnreadMessagesAsRead(messages);
        });
      },
    );

    messagesAsync.whenData(_scheduleReadCheck);

    final isCustomer = _currentUserId == widget.conversation.customerId;
    final isEmptyConversation =
        messagesAsync.asData?.value.isEmpty ?? false;
    final showQuickQuestions = isCustomer &&
        !widget.conversation.isBookingConversation &&
        isEmptyConversation;

    return Scaffold(
      backgroundColor: const Color(0xFFF6FAF8),
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF0F172A),
        elevation: 0,
        titleSpacing: 0,
        title: Row(
          children: [
            _buildUserAvatar(
              name: resolvedName,
              avatarUrl: resolvedAvatarUrl,
              size: 38,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    resolvedName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  Text(
                    resolvedSubtitle,
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF059669),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          // Pinned Mini Service Context Card
          if (resolvedService != null)
            _buildPinnedServiceCard(
              service: resolvedService,
              isCustomer: isCustomer,
            ),

          Expanded(
            child: messagesAsync.when(
              loading: () => const Center(
                child: CircularProgressIndicator(
                  color: Color(0xFF059669),
                ),
              ),
              error: (error, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.error_outline,
                        size: 42,
                        color: Colors.red,
                      ),
                      const SizedBox(height: 12),
                      const Text('Unable to load messages'),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: () {
                          ref.invalidate(
                            messagesStreamProvider(conversationId),
                          );
                        },
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              ),
              data: (messages) {
                if (messages.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _buildUserAvatar(
                            name: resolvedName,
                            avatarUrl: resolvedAvatarUrl,
                            size: 68,
                          ),
                          const SizedBox(height: 14),
                          Text(
                            'Chat with $resolvedName',
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            resolvedService != null
                                ? 'Ask anything about "${resolvedService.title}".'
                                : 'Send a message to get started.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 13,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return ListView.builder(
                  controller: _scrollController,
                  reverse: true,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 18,
                  ),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final realIndex = messages.length - 1 - index;
                    final message = messages[realIndex];
                    final isMine = message.senderId == _currentUserId;

                    final prevMessage =
                        realIndex > 0 ? messages[realIndex - 1] : null;
                    final isFirstInGroup =
                        prevMessage == null ||
                        prevMessage.senderId != message.senderId;

                    final nextMessage = realIndex < messages.length - 1
                        ? messages[realIndex + 1]
                        : null;
                    final isLastInGroup =
                        nextMessage == null ||
                        nextMessage.senderId != message.senderId;

                    final senderName = isMine
                        ? (myProfile?.fullName?.trim().isNotEmpty == true
                            ? myProfile!.fullName!.trim()
                            : 'You')
                        : resolvedName;
                    final senderAvatar =
                        isMine ? myProfile?.avatarUrl : resolvedAvatarUrl;

                    return _buildMessageRow(
                      message: message,
                      isMine: isMine,
                      senderName: senderName,
                      senderAvatarUrl: senderAvatar,
                      showSenderName: isFirstInGroup,
                      showAvatar: isLastInGroup,
                    );
                  },
                );
              },
            ),
          ),

          // One-Tap Quick Inquiry Chips (for fresh pre-booking service chats)
          if (showQuickQuestions) _buildQuickQuestionsBar(),

          // Message Input
          Container(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(
                top: BorderSide(
                  color: Color(0xFFE2EBE7),
                ),
              ),
            ),
            child: SafeArea(
              top: false,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3F4F6),
                        borderRadius: BorderRadius.circular(25),
                        border: Border.all(
                          color: const Color(0xFFE2EBE7),
                        ),
                      ),
                      child: TextField(
                        controller: _messageController,
                        minLines: 1,
                        maxLines: 5,
                        textCapitalization: TextCapitalization.sentences,
                        style: const TextStyle(
                          color: Color(0xFF1F2937),
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          height: 1.4,
                        ),
                        cursorColor: const Color(0xFF059669),
                        decoration: InputDecoration(
                          hintText: 'Type a message...',
                          hintStyle: const TextStyle(
                            color: Color(0xFF9CA3AF),
                            fontSize: 14,
                            fontWeight: FontWeight.w400,
                          ),
                          filled: true,
                          fillColor: const Color(0xFFF3F4F6),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(25),
                            borderSide: BorderSide.none,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(25),
                            borderSide: BorderSide.none,
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(25),
                            borderSide: const BorderSide(
                              color: Color(0xFF059669),
                              width: 1.2,
                            ),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 12,
                          ),
                        ),
                        onSubmitted: (_) => _sendMessage(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 9),
                  GestureDetector(
                    onTap: _isSending ? null : _sendMessage,
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: _isSending
                            ? const Color(0xFF6EE7B7)
                            : const Color(0xFF059669),
                        shape: BoxShape.circle,
                      ),
                      child: _isSending
                          ? const Padding(
                              padding: EdgeInsets.all(14),
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(
                              Icons.send_rounded,
                              color: Colors.white,
                              size: 21,
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPinnedServiceCard({
    required ServiceModel service,
    required bool isCustomer,
  }) {
    final formattedPrice = NumberFormat('#,##0.##').format(service.price);
    final isBooking = widget.conversation.isBookingConversation;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: Color(0xFFE2EBE7)),
          bottom: BorderSide(color: Color(0xFFE2EBE7)),
        ),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: ServiceImage(
              imageUrl: service.imageUrl,
              width: 46,
              height: 46,
              placeholderIconSize: 22,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: InkWell(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ServiceDetailsScreen(service: service),
                  ),
                );
              },
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    service.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Text(
                        '৳$formattedPrice'
                        '${service.priceType == 'hourly' ? '/hr' : ''}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF059669),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFECFDF5),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          isBooking ? 'Booking' : 'Service Inquiry',
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF047857),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          if (isBooking && widget.conversation.bookingId != null)
            OutlinedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => BookingDetailsScreen(
                      bookingId: widget.conversation.bookingId!,
                    ),
                  ),
                );
              },
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF059669),
                side: const BorderSide(color: Color(0xFF059669)),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text(
                'Details',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
            )
          else if (isCustomer && service.isActive)
            ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => CreateBookingScreen(service: service),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF059669),
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text(
                'Book Now',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
            )
          else
            OutlinedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ServiceDetailsScreen(service: service),
                  ),
                );
              },
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF059669),
                side: const BorderSide(color: Color(0xFF059669)),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text(
                'View',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildQuickQuestionsBar() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      color: const Color(0xFFF6FAF8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(left: 2, bottom: 6),
            child: Text(
              'Quick questions',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: Color(0xFF64748B),
              ),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _quickQuestions.map((question) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ActionChip(
                    label: Text(
                      question,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF047857),
                      ),
                    ),
                    backgroundColor: const Color(0xFFECFDF5),
                    side: const BorderSide(color: Color(0xFFA7F3D0)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    onPressed: _isSending
                        ? null
                        : () => _sendMessage(overrideText: question),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageRow({
    required MessageModel message,
    required bool isMine,
    required String senderName,
    required String? senderAvatarUrl,
    required bool showSenderName,
    required bool showAvatar,
  }) {
    final avatarWidget = showAvatar
        ? _buildUserAvatar(
            name: senderName,
            avatarUrl: senderAvatarUrl,
            size: 30,
          )
        : const SizedBox(width: 30);

    final bubble = Container(
      constraints: BoxConstraints(
        maxWidth: MediaQuery.of(context).size.width * 0.70,
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 10,
      ),
      decoration: BoxDecoration(
        color: isMine ? const Color(0xFF059669) : Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(17),
          topRight: const Radius.circular(17),
          bottomLeft: Radius.circular(isMine ? 17 : 4),
          bottomRight: Radius.circular(isMine ? 4 : 17),
        ),
        border: isMine
            ? null
            : Border.all(
                color: const Color(0xFFE2EBE7),
              ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            message.content,
            style: TextStyle(
              fontSize: 14,
              height: 1.4,
              color: isMine ? Colors.white : const Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 5),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                DateFormat('hh:mm a').format(message.createdAt.toLocal()),
                style: TextStyle(
                  fontSize: 10,
                  color: isMine ? Colors.white70 : const Color(0xFF94A3B8),
                ),
              ),
              if (isMine) ...[
                const SizedBox(width: 4),
                Icon(
                  message.isRead
                      ? Icons.done_all_rounded
                      : Icons.done_rounded,
                  size: 13,
                  color: message.isRead
                      ? const Color(0xFFA7F3D0)
                      : Colors.white70,
                ),
              ],
            ],
          ),
        ],
      ),
    );

    return Padding(
      padding: EdgeInsets.only(
        top: showSenderName ? 8 : 2,
        bottom: showAvatar ? 8 : 2,
      ),
      child: Column(
        crossAxisAlignment:
            isMine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          if (showSenderName)
            Padding(
              padding: EdgeInsets.only(
                left: isMine ? 0 : 40,
                right: isMine ? 40 : 0,
                bottom: 4,
              ),
              child: Text(
                senderName,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF64748B),
                ),
              ),
            ),
          Row(
            mainAxisAlignment:
                isMine ? MainAxisAlignment.end : MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: isMine
                ? [
                    bubble,
                    const SizedBox(width: 8),
                    avatarWidget,
                  ]
                : [
                    avatarWidget,
                    const SizedBox(width: 8),
                    bubble,
                  ],
          ),
        ],
      ),
    );
  }

  Widget _buildUserAvatar({
    required String name,
    required String? avatarUrl,
    required double size,
  }) {
    final trimmedUrl = avatarUrl?.trim();

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xFFECFDF5),
        border: Border.all(
          color: const Color(0xFFA7F3D0),
          width: 1.2,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: trimmedUrl != null && trimmedUrl.isNotEmpty
          ? CachedNetworkImage(
              imageUrl: trimmedUrl,
              fit: BoxFit.cover,
              placeholder: (_, _) => _avatarFallback(name, size),
              errorWidget: (_, _, _) => _avatarFallback(name, size),
            )
          : _avatarFallback(name, size),
    );
  }

  Widget _avatarFallback(String name, double size) {
    return Center(
      child: Text(
        name.isNotEmpty ? name[0].toUpperCase() : 'S',
        style: TextStyle(
          fontSize: size * 0.42,
          fontWeight: FontWeight.w700,
          color: const Color(0xFF059669),
        ),
      ),
    );
  }
}
