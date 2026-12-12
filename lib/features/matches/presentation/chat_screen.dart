import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/glass_surface.dart';
import '../../../core/widgets/ui_kit.dart';
import '../../auth/presentation/auth_provider.dart';
import '../domain/match_model.dart';
import 'matches_provider.dart';

String _formatViewingDate(DateTime date) =>
    '${date.month}/${date.day}/${date.year}';

String _formatProposalDate(DateTime date) =>
    DateFormat('EEE, MMM d • h:mm a').format(date);

class ChatScreen extends ConsumerStatefulWidget {
  final MatchModel match;
  final String listingTitle;

  const ChatScreen({
    Key? key,
    required this.match,
    required this.listingTitle,
  }) : super(key: key);

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  /// The reversed list keeps offset 0 at the newest message. The pill only
  /// appears when the reader has scrolled up into history.
  bool _showJumpToLatest = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_handleScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_handleScroll);
    _scrollController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  void _handleScroll() {
    final shouldShow =
        _scrollController.hasClients && _scrollController.offset > 120;
    if (shouldShow == _showJumpToLatest) return;
    setState(() => _showJumpToLatest = shouldShow);
  }

  void _scrollToLatest() {
    if (!_scrollController.hasClients) return;
    _scrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  MatchModel _currentMatch() {
    final matches = ref.read(matchesProvider).valueOrNull ?? const [];
    return matches.firstWhere(
      (m) => m.id == widget.match.id,
      orElse: () => widget.match,
    );
  }

  String? get _uid => ref.read(authStateProvider).user?.uid;

  String _remainingLabel(MatchModel match) {
    final remaining = match.remainingTime;
    if (remaining == Duration.zero) return 'Chat open';
    return '${remaining.inHours}h ${remaining.inMinutes % 60}m left';
  }

  @override
  Widget build(BuildContext context) {
    final matchesAsync = ref.watch(matchesProvider);
    final currentMatch =
        (matchesAsync.valueOrNull ?? const <MatchModel>[]).firstWhere(
      (m) => m.id == widget.match.id,
      orElse: () => widget.match,
    );
    final messagesAsync = ref.watch(messagesProvider(widget.match.id));
    final messages = messagesAsync.valueOrNull ?? const <MessageModel>[];
    final user = ref.watch(authStateProvider).user;
    final isRequester = user != null && user.uid == currentMatch.requesterUid;
    final isMatchActive =
        currentMatch.status == MatchStatus.active && !currentMatch.isExpired;
    final confirmedDate = currentMatch.viewingStatus == ViewingStatus.confirmed
        ? currentMatch.viewingDate
        : null;

    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      body: AmbientBackdrop(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
                decoration: const BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: Color(0x99FFFFFF)),
                  ),
                ),
                child: Row(
                  children: [
                    GestureDetector(
                      key: const Key('chat_back'),
                      onTap: () => Navigator.of(context).maybePop(),
                      child: GlassSurface(
                        borderRadius: BorderRadius.circular(999),
                        child: const SizedBox(
                          width: 36,
                          height: 36,
                          child: Icon(
                            Icons.arrow_back,
                            size: 18,
                            color: AppTheme.navyDark,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            widget.listingTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppTheme.navyDark,
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.2,
                            ),
                          ),
                          Text(
                            '${isRequester ? 'Owner' : 'Renter'} • '
                            '${_remainingLabel(currentMatch)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppTheme.textSecondary,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () => _showSafetySheet(context),
                      child: GlassSurface(
                        borderRadius: BorderRadius.circular(999),
                        child: const SizedBox(
                          width: 32,
                          height: 32,
                          child: Icon(
                            Icons.shield_outlined,
                            size: 16,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: isMatchActive
                          ? () => _showScheduleViewingDialog(context)
                          : null,
                      child: GlassSurface(
                        variant: GlassVariant.pill,
                        borderRadius: BorderRadius.circular(999),
                        softShadow: false,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        child: const Text(
                          '+ Viewing',
                          style: TextStyle(
                            color: AppTheme.sageDeep,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (confirmedDate != null)
                Container(
                  key: const Key('viewing_confirmed_banner'),
                  margin: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppTheme.sageLight.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppTheme.sage.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.event_available,
                          color: AppTheme.sageDeep, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Viewing confirmed for '
                          '${_formatViewingDate(confirmedDate)}.',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.navyDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              Expanded(
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: messages.isEmpty
                          ? const Center(
                              child: Padding(
                                padding: EdgeInsets.all(24),
                                child: Text(
                                  'Say hello to coordinate a viewing or ask '
                                  'questions!',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: AppTheme.textSecondary,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            )
                          : ListView.builder(
                              controller: _scrollController,
                              // Newest first in the scroll model, bottom of
                              // the screen in practice. Offset 0 is always the
                              // latest message.
                              reverse: true,
                              padding:
                                  const EdgeInsets.fromLTRB(16, 12, 16, 16),
                              itemCount: messages.length,
                              itemBuilder: (context, index) {
                                final msg =
                                    messages[messages.length - 1 - index];
                                final isMe = msg.senderUid == (user?.uid ?? '');

                                if (msg.type == MessageType.viewingProposal) {
                                  return _ViewingProposalBubble(
                                    msg: msg,
                                    isMine: isMe,
                                    canRespond: isMatchActive &&
                                        !isMe &&
                                        msg.proposalStatus == 'pending',
                                    onAccept: () =>
                                        _respondToProposal(msg, 'accepted'),
                                    onDecline: () =>
                                        _respondToProposal(msg, 'declined'),
                                  );
                                }

                                return _MessageBubble(
                                  msg: msg,
                                  isMe: isMe,
                                );
                              },
                            ),
                    ),
                    if (_showJumpToLatest && messages.isNotEmpty)
                      Positioned(
                        right: 16,
                        bottom: 12,
                        child: FloatingActionButton.small(
                          heroTag: 'chat_jump_latest',
                          tooltip: 'Jump to the latest message',
                          backgroundColor: AppTheme.sageDeep,
                          foregroundColor: Colors.white,
                          elevation: 2,
                          onPressed: _scrollToLatest,
                          child: const Icon(Icons.keyboard_arrow_down),
                        ),
                      ),
                  ],
                ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                  child: GlassSurface(
                    variant: GlassVariant.dense,
                    borderRadius: BorderRadius.circular(999),
                    padding: const EdgeInsets.fromLTRB(16, 5, 5, 5),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _messageController,
                            enabled: isMatchActive,
                            textInputAction: TextInputAction.send,
                            onSubmitted: (value) {
                              final text = value.trim();
                              if (text.isEmpty) return;
                              _sendMessage(text);
                              _messageController.clear();
                            },
                            style: const TextStyle(
                              color: AppTheme.navyDark,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                            decoration: InputDecoration(
                              isDense: true,
                              filled: false,
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              contentPadding:
                                  const EdgeInsets.symmetric(vertical: 10),
                              hintText: isMatchActive
                                  ? 'Write a message...'
                                  : 'This conversation is closed.',
                              hintStyle: const TextStyle(
                                color: AppTheme.textSecondary,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Material(
                          color: isMatchActive
                              ? AppTheme.sageDeep
                              : AppTheme.sageDeep.withValues(alpha: 0.4),
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: isMatchActive
                                ? () {
                                    final text = _messageController.text.trim();
                                    if (text.isNotEmpty) {
                                      _sendMessage(text);
                                      _messageController.clear();
                                    }
                                  }
                                : null,
                            child: const SizedBox(
                              width: 38,
                              height: 38,
                              child: Icon(
                                Icons.send,
                                size: 17,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showSyncNotice() {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Saved on this device. It will sync once the connection is back.',
        ),
      ),
    );
  }

  void _showError(Object error) {
    if (!mounted) return;
    final message = error is StateError ? error.message : '$error';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('That did not go through: $message')),
    );
  }

  Future<void> _sendMessage(String text) async {
    final senderUid = _uid;
    if (senderUid == null) return;

    // Sending from history should return to the newest message rather than
    // leaving the new bubble off-screen.
    _scrollToLatest();

    final now = DateTime.now();
    final message = MessageModel(
      id: 'msg_${now.microsecondsSinceEpoch}_$senderUid',
      senderUid: senderUid,
      text: text,
      sentAt: now,
    );

    try {
      final synced = await ref.read(matchesRepositoryProvider).sendMessage(
            match: _currentMatch(),
            message: message,
          );
      if (!synced) _showSyncNotice();
    } catch (error) {
      _showError(error);
    }
  }

  Future<void> _respondToProposal(MessageModel msg, String status) async {
    try {
      final synced = await ref.read(matchesRepositoryProvider).updateProposal(
            matchId: widget.match.id,
            messageId: msg.id,
            status: status,
            viewingDate: msg.viewingDate,
          );
      if (!synced) _showSyncNotice();
    } catch (error) {
      _showError(error);
    }
  }

  Future<void> _showScheduleViewingDialog(BuildContext context) async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (pickedDate == null) return;

    final senderUid = _uid;
    if (senderUid == null) return;

    final match = _currentMatch();
    final now = DateTime.now();
    final message = MessageModel(
      id: 'msg_${now.microsecondsSinceEpoch}_$senderUid',
      senderUid: senderUid,
      text: 'In-person inspection requested',
      type: MessageType.viewingProposal,
      viewingDate: pickedDate,
      sentAt: now,
    );

    // The database trigger moves the match to "proposed" when the proposal
    // message is inserted. There is no second client write that can fail.
    try {
      final synced = await ref.read(matchesRepositoryProvider).sendMessage(
            match: match,
            message: message,
          );
      if (!synced) _showSyncNotice();
    } catch (error) {
      _showError(error);
    }
  }

  void _showSafetySheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.all(12),
          child: GlassSurface(
            variant: GlassVariant.dense,
            borderRadius: BorderRadius.circular(30),
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SheetHandle(),
                const SizedBox(height: 16),
                const Text(
                  'Safety & Match Options',
                  style: TextStyle(
                    color: AppTheme.navyDark,
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 16),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.block, color: AppTheme.passRed),
                  title: const Text(
                    'Unmatch & Block User',
                    style: TextStyle(color: AppTheme.passRed),
                  ),
                  subtitle: const Text(
                    'Instantly closes this chat and prevents future card '
                    'appearances.',
                    style: TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  onTap: () async {
                    final synced =
                        await ref.read(matchesRepositoryProvider).updateMatch(
                              _currentMatch()
                                  .copyWith(status: MatchStatus.unmatched),
                            );
                    if (!context.mounted) return;
                    final messenger = ScaffoldMessenger.of(context);
                    Navigator.pop(ctx);
                    Navigator.pop(context);
                    if (!synced) {
                      messenger.showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Blocked on this device. It will sync once the '
                            'connection is back.',
                          ),
                        ),
                      );
                    }
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _MessageBubble extends StatelessWidget {
  final MessageModel msg;
  final bool isMe;

  const _MessageBubble({required this.msg, required this.isMe});

  @override
  Widget build(BuildContext context) {
    final time = DateFormat('h:mm a').format(msg.sentAt);

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.8,
        ),
        child: Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            gradient: isMe
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppTheme.sageLight.withValues(alpha: 0.88),
                      AppTheme.sage.withValues(alpha: 0.84),
                    ],
                  )
                : LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.white.withValues(alpha: 0.74),
                      const Color(0xFFF9F8F5).withValues(alpha: 0.54),
                    ],
                  ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: Colors.white.withValues(alpha: isMe ? 0.85 : 0.88),
              width: 1.1,
            ),
            boxShadow: isMe
                ? null
                : [
                    BoxShadow(
                      color: AppTheme.navyDark.withValues(alpha: 0.06),
                      blurRadius: 26,
                      spreadRadius: -4,
                      offset: const Offset(0, 10),
                    ),
                  ],
          ),
          child: Column(
            crossAxisAlignment:
                isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                msg.text,
                style: TextStyle(
                  color: isMe ? Colors.white : AppTheme.navyDark,
                  fontSize: 12,
                  height: 1.45,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                time,
                style: TextStyle(
                  fontSize: 9.5,
                  color: isMe
                      ? Colors.white.withValues(alpha: 0.75)
                      : AppTheme.textSecondary.withValues(alpha: 0.8),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ViewingProposalBubble extends StatelessWidget {
  final MessageModel msg;
  final bool isMine;
  final bool canRespond;
  final VoidCallback onAccept;
  final VoidCallback onDecline;

  const _ViewingProposalBubble({
    required this.msg,
    required this.isMine,
    required this.canRespond,
    required this.onAccept,
    required this.onDecline,
  });

  @override
  Widget build(BuildContext context) {
    final dateStr = msg.viewingDate != null
        ? _formatProposalDate(msg.viewingDate!)
        : 'Tomorrow';

    final Widget status;
    if (msg.proposalStatus == 'accepted') {
      status = Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        decoration: BoxDecoration(
          color: AppTheme.sageLight.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(999),
        ),
        child: const Text(
          'Accepted ✓',
          style: TextStyle(
            color: AppTheme.sageDeep,
            fontWeight: FontWeight.w700,
            fontSize: 10,
          ),
        ),
      );
    } else if (msg.proposalStatus == 'declined') {
      status = const Text(
        'Viewing declined',
        style: TextStyle(
          color: AppTheme.passRed,
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
      );
    } else if (canRespond) {
      status = Row(
        children: [
          SizedBox(
            height: 34,
            child: OutlinedButton(
              key: Key('decline_proposal_${msg.id}'),
              onPressed: onDecline,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.textSecondary,
                backgroundColor: Colors.white.withValues(alpha: 0.7),
                side: BorderSide(
                  color: AppTheme.textSecondary.withValues(alpha: 0.2),
                ),
                minimumSize: const Size(0, 34),
                textStyle: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
              child: const Text('Decline'),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: SizedBox(
              height: 34,
              child: ElevatedButton(
                key: Key('accept_proposal_${msg.id}'),
                onPressed: onAccept,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size.fromHeight(34),
                  textStyle: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                child: const Text('Accept Viewing Time'),
              ),
            ),
          ),
        ],
      );
    } else if (isMine) {
      status = const Text(
        'Waiting for the other person to respond.',
        style: TextStyle(
          fontSize: 11,
          color: AppTheme.textSecondary,
          fontStyle: FontStyle.italic,
        ),
      );
    } else {
      status = const Text(
        'This proposal can no longer be answered.',
        style: TextStyle(
          fontSize: 11,
          color: AppTheme.textSecondary,
          fontStyle: FontStyle.italic,
        ),
      );
    }

    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 6),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.88,
        ),
        child: GlassSurface(
          variant: GlassVariant.dense,
          borderRadius: BorderRadius.circular(16),
          borderColor: AppTheme.sageLight.withValues(alpha: 0.8),
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Viewing Proposal',
                      style: TextStyle(
                        color: AppTheme.sageDeep,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: msg.proposalStatus == 'accepted'
                          ? AppTheme.sageLight.withValues(alpha: 0.45)
                          : AppTheme.sandWarm,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      msg.proposalStatus == 'accepted'
                          ? 'Accepted ✓'
                          : msg.proposalStatus == 'declined'
                              ? 'Declined'
                              : 'Pending',
                      style: TextStyle(
                        color: msg.proposalStatus == 'accepted'
                            ? AppTheme.sageDeep
                            : AppTheme.navyDark,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                '📅 $dateStr',
                style: const TextStyle(
                  color: AppTheme.navyDark,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              status,
            ],
          ),
        ),
      ),
    );
  }
}
