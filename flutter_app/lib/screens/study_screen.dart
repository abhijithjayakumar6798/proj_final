import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../models/theme.dart';
import '../services/api_service.dart';
import '../services/firestore_service.dart';
import '../services/reward_state.dart';
import '../widgets/xp_badge.dart';
import '../screens/rewards_screen.dart' as rewards;

class StudyScreen extends StatefulWidget {
  final Subject subject;
  final bool startOnQuiz;
  final VoidCallback? onViewRewards;
  const StudyScreen({super.key, required this.subject, this.startOnQuiz = false, this.onViewRewards});

  @override
  State<StudyScreen> createState() => _StudyScreenState();
}

class _StudyScreenState extends State<StudyScreen> {
  int _tabIndex = 0;
  final List<String> _tabs = ['Materials', 'Checkpoints', 'AI Tutor', 'Quiz', 'Brain Dump'];

  late List<Checkpoint> _checkpoints;
  late List<String> _dumps;
  final _dumpCtrl  = TextEditingController();
  final _queryCtrl = TextEditingController();
  final _topicCtrl = TextEditingController();

  bool _loadingAI     = false;
  bool _loadingTopics = false;
  bool _pickingFile   = false;
  bool _uploadingFile = false;
  bool _loadingQuiz   = false;
  bool _loadingFlash  = false;

  List<ChatMessage> _chatHistory = [];
  List<_MaterialItem> _materials = [];
  List<Map<String, dynamic>> _quizQuestions = [];
  List<Map<String, String>> _flashCards = [];
  int _quizIndex = 0;
  int? _selectedOption;
  bool _quizAnswered = false;
  int _quizScore = 0;
  bool _quizFinished = false;
  int _flashIndex = 0;
  bool _flashFlipped = false;

  final _api = ApiService();
  final _firestore = FirestoreService();
  final _flashProvider = FlashCardProvider();

  // Overlays
  int? _pendingXp;
  bool _showLevelUp = false;
  int _levelUpFrom = 1;
  int _levelUpTo = 2;
  rewards.Badge? _pendingBadge;

  @override
  void initState() {
    super.initState();
    _checkpoints = getDefaultCheckpoints();
    _dumps = List.from(defaultBrainDumps);
    _loadDocs();
    if (widget.startOnQuiz) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        setState(() => _tabIndex = 3);
        _loadQuiz();
      });
    }
  }

  @override
  void dispose() {
    _dumpCtrl.dispose(); _queryCtrl.dispose(); _topicCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadDocs() async {
    try {
      final docs = await _api.fetchDocuments(subject: widget.subject.id);
      setState(() => _materials = docs.map((d) => _MaterialItem(name: d, size: '', path: null, uploadedAt: 'Uploaded')).toList());
    } catch (_) {}
  }

  Future<void> _checkNewBadges(Set<String> beforeBadges) async {
    final afterBadges = await _firestore.loadUnlockedBadges();
    final newBadgeIds = afterBadges.difference(beforeBadges);
    if (newBadgeIds.isNotEmpty && mounted) {
      final badgeId = newBadgeIds.first;
      final badge = rewards.allBadges.firstWhere((b) => b.id == badgeId, orElse: () => rewards.allBadges.first);
      setState(() => _pendingBadge = badge);
    }
  }

  Future<void> _pickAndUploadFile() async {
    setState(() => _pickingFile = true);
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'txt'],
        allowMultiple: false,
        withData: true,
      );
      if (result == null || result.files.isEmpty) return;
      final file = result.files.first;
      final bytes = file.bytes;
      if (bytes == null) return;

      setState(() { _pickingFile = false; _uploadingFile = true; });

      final beforeBadges = await _firestore.loadUnlockedBadges();
      final response = await _api.uploadDocument(bytes: bytes, fileName: file.name, subject: widget.subject.id);
      await _firestore.recordUpload();

      setState(() {
        _materials.insert(0, _MaterialItem(
          name: file.name,
          size: '${(file.size / 1024).toStringAsFixed(0)} KB',
          path: null,
          uploadedAt: 'Just now',
        ));
      });

      await _checkNewBadges(beforeBadges);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          backgroundColor: widget.subject.color.withOpacity(0.9),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          content: Text(response['message'] ?? 'Uploaded',
              style: GoogleFonts.dmSans(color: Colors.black, fontWeight: FontWeight.w600)),
        ));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Upload failed: $e'), backgroundColor: const Color(0xFFF87171)));
    } finally {
      if (mounted) setState(() { _pickingFile = false; _uploadingFile = false; });
    }
  }

  Future<void> _deleteDocument(int index) async {
    final name = _materials[index].name;
    try {
      await _api.deleteDocument(subject: widget.subject.id, fileName: name);
      setState(() => _materials.removeAt(index));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('$name removed'),
          backgroundColor: Colors.black87,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Delete failed: $e'), backgroundColor: const Color(0xFFF87171)));
    }
  }

  Future<void> _handleAsk() async {
    final q = _queryCtrl.text.trim();
    if (q.isEmpty) return;
    _queryCtrl.clear();

    final userMsg = ChatMessage(role: 'user', content: q);
    setState(() { _loadingAI = true; _chatHistory = [..._chatHistory, userMsg]; });

    final reward = context.read<RewardState>();
    try {
      final result = await _api.sendMessage(
        question: q,
        subject: widget.subject.id,
        history: _chatHistory.where((m) => m != userMsg).toList(),
      );
      final assistantMsg = ChatMessage(
        role: 'assistant',
        content: result['answer'] ?? 'No response.',
        mode: result['mode'],
        sources: List<String>.from(result['sources'] ?? []),
      );
      setState(() { _chatHistory = [..._chatHistory, assistantMsg]; _loadingAI = false; });

      final meaningful = result['mode'] == 'rag';
      final xpBefore = reward.totalXp;
      final levelBefore = reward.level;
      final beforeBadges = await _firestore.loadUnlockedBadges();

      await reward.recordQuestion(meaningful: meaningful, subject: widget.subject.id, flashProvider: _flashProvider);

      final gained = reward.totalXp - xpBefore;
      if (gained > 0) setState(() => _pendingXp = gained);

      if (reward.level > levelBefore) {
        setState(() {
          _showLevelUp = true;
          _levelUpFrom = levelBefore;
          _levelUpTo = reward.level;
        });
        reward.clearLevelUp();
      }

      await _checkNewBadges(beforeBadges);

    } catch (e) {
      setState(() {
        _chatHistory = [..._chatHistory, ChatMessage(role: 'assistant', content: 'Error: $e')];
        _loadingAI = false;
      });
    }
  }

  Future<void> _finishQuiz() async {
    setState(() => _quizFinished = true);
    try {
      final beforeBadges = await _firestore.loadUnlockedBadges();
      await _firestore.recordQuizResult(
        subject: widget.subject.id,
        score: _quizScore,
        total: _quizQuestions.length,
      );
      await _checkNewBadges(beforeBadges);
    } catch (_) {}
  }

  Future<void> _breakdownTopic() async {
    final topic = _topicCtrl.text.trim();
    if (topic.isEmpty) return;
    setState(() => _loadingTopics = true);
    try {
      final items = await _api.generateCheckpoints(topic: topic);
      if (items.isNotEmpty) {
        setState(() {
          _checkpoints = items.asMap().entries
              .map((e) => Checkpoint(id: e.key + 10, label: e.value, done: false))
              .toList();
          _topicCtrl.clear();
        });
      }
    } catch (_) {} finally {
      if (mounted) setState(() => _loadingTopics = false);
    }
  }

  Future<void> _loadQuiz() async {
    setState(() { _loadingQuiz = true; _quizFinished = false; _quizIndex = 0; _quizScore = 0; _selectedOption = null; _quizAnswered = false; });
    try {
      final qs = await _api.generateQuiz(subject: widget.subject.id);
      setState(() => _quizQuestions = qs);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Quiz error: $e'), backgroundColor: const Color(0xFFF87171)));
    } finally {
      if (mounted) setState(() => _loadingQuiz = false);
    }
  }

  Future<void> _loadFlashCards() async {
    setState(() { _loadingFlash = true; _flashIndex = 0; _flashFlipped = false; });
    try {
      final cards = await _api.generateFlashCards(subject: widget.subject.id);
      setState(() => _flashCards = cards);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Flash card error: $e'), backgroundColor: const Color(0xFFF87171)));
    } finally {
      if (mounted) setState(() => _loadingFlash = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.subject;
    return Scaffold(
      backgroundColor: kBackground,
      floatingActionButton: _tabIndex == 0
          ? _UploadFAB(color: s.color, loading: _pickingFile || _uploadingFile, onTap: _pickAndUploadFile)
          : null,
      body: Stack(
        children: [
          Column(
            children: [
              _buildHeader(s),
              _buildTabBar(s),
              Expanded(child: SingleChildScrollView(
                padding: const EdgeInsets.all(28),
                child: _buildContent(s),
              )),
            ],
          ),

          // XP pop
          if (_pendingXp != null)
            Positioned(top: 12, right: 80,
              child: XpPopAnimation(xp: _pendingXp!, onDone: () => setState(() => _pendingXp = null))),

          // Level up overlay
          if (_showLevelUp)
            Positioned.fill(
              child: LevelUpOverlay(
                fromLevel: _levelUpFrom,
                toLevel: _levelUpTo,
                onDone: () => setState(() => _showLevelUp = false),
              ),
            ),

          // Badge unlock overlay
          if (_pendingBadge != null)
            Positioned.fill(
              child: BadgeUnlockOverlay(
                badgeTitle: _pendingBadge!.title,
                badgeIcon: _pendingBadge!.icon,
                badgeDescription: _pendingBadge!.description,
                onDone: () => setState(() => _pendingBadge = null),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildHeader(Subject s) {
    return Container(
      padding: const EdgeInsets.fromLTRB(28, 20, 28, 14),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: Colors.white.withOpacity(0.06)))),
      child: Row(children: [
        GestureDetector(
          onTap: () => Navigator.of(context).pop(),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(color: Colors.white.withOpacity(0.06), borderRadius: BorderRadius.circular(10)),
            child: Text('Back', style: GoogleFonts.dmSans(fontSize: 13, color: Colors.white.withOpacity(0.5))),
          ),
        ),
        const SizedBox(width: 14),
        Text(s.icon, style: const TextStyle(fontSize: 20)),
        const SizedBox(width: 8),
        Text(s.name, style: GoogleFonts.playfairDisplay(fontSize: 22, fontWeight: FontWeight.w700, color: s.color)),
        const Spacer(),
        XpBadgeWidget(onViewRewards: widget.onViewRewards),
      ]),
    );
  }

  Widget _buildTabBar(Subject s) {
    return Container(
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: Colors.white.withOpacity(0.06)))),
      padding: const EdgeInsets.fromLTRB(28, 10, 28, 0),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: _tabs.asMap().entries.map((e) {
            final active = _tabIndex == e.key;
            return GestureDetector(
              onTap: () {
                setState(() => _tabIndex = e.key);
                if (e.key == 3 && _quizQuestions.isEmpty) _loadQuiz();
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: active ? Colors.white.withOpacity(0.07) : Colors.transparent,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
                  border: Border(bottom: BorderSide(color: active ? s.color : Colors.transparent, width: 2)),
                ),
                child: Text(e.value, style: GoogleFonts.dmSans(
                    fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 0.5,
                    color: active ? s.color : Colors.white.withOpacity(0.35))),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildContent(Subject s) {
    switch (_tabIndex) {
      case 0: return _materialsTab(s);
      case 1: return _checkpointsTab(s);
      case 2: return _aiTab(s);
      case 3: return _quizTab(s);
      case 4: return _brainDumpTab();
      default: return const SizedBox.shrink();
    }
  }

  Widget _materialsTab(Subject s) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Text('Textbooks & Materials',
            style: GoogleFonts.playfairDisplay(fontSize: 17, fontWeight: FontWeight.w700, color: Colors.white.withOpacity(0.85))),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(color: s.color.withOpacity(0.1), borderRadius: BorderRadius.circular(20),
              border: Border.all(color: s.color.withOpacity(0.2))),
          child: Text('${_materials.length} file${_materials.length == 1 ? '' : 's'}',
              style: GoogleFonts.dmSans(fontSize: 11, fontWeight: FontWeight.w600, color: s.color)),
        ),
      ]),
      const SizedBox(height: 6),
      Text('PDF and TXT files. Tap the button below to upload.',
          style: GoogleFonts.dmSans(fontSize: 12, color: Colors.white.withOpacity(0.3))),
      const SizedBox(height: 18),
      if (_materials.isEmpty) _emptyMaterials(s),
      ..._materials.asMap().entries.map((e) => _MaterialTile(
        item: e.value, color: s.color,
        onDelete: () => _deleteDocument(e.key),
      ).animate(delay: (e.key * 50).ms).fadeIn().slideX(begin: 0.05, end: 0)),
      const SizedBox(height: 80),
    ]);
  }

  Widget _emptyMaterials(Subject s) => Container(
    width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 52),
    child: Column(children: [
      Text('No materials yet', style: GoogleFonts.playfairDisplay(fontSize: 16, color: Colors.white.withOpacity(0.3))),
      const SizedBox(height: 6),
      Text('Upload PDFs or text files using the button below',
          textAlign: TextAlign.center,
          style: GoogleFonts.dmSans(fontSize: 12, color: Colors.white.withOpacity(0.2), height: 1.6)),
    ]),
  );

  Widget _checkpointsTab(Subject s) {
    final done = _checkpoints.where((c) => c.done).length;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: s.color.withOpacity(0.05), borderRadius: BorderRadius.circular(16),
            border: Border.all(color: s.color.withOpacity(0.15))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Break down a topic into steps',
              style: GoogleFonts.dmSans(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white.withOpacity(0.75))),
          const SizedBox(height: 3),
          Text('AI will generate a personalised checklist',
              style: GoogleFonts.dmSans(fontSize: 11, color: Colors.white.withOpacity(0.3))),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: TextField(
              controller: _topicCtrl, onSubmitted: (_) => _breakdownTopic(),
              style: GoogleFonts.dmSans(fontSize: 13, color: Colors.white),
              decoration: InputDecoration(hintText: 'e.g. Photosynthesis, Newton\'s Laws...',
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12)),
            )),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: _loadingTopics ? null : _breakdownTopic,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(color: _loadingTopics ? s.color.withOpacity(0.4) : s.color, borderRadius: BorderRadius.circular(12)),
                child: _loadingTopics
                    ? SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black.withOpacity(0.6)))
                    : Text('Break down', style: GoogleFonts.dmSans(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.black)),
              ),
            ),
          ]),
        ]),
      ),
      const SizedBox(height: 20),
      Text('Checkpoints', style: GoogleFonts.playfairDisplay(fontSize: 17, fontWeight: FontWeight.w700, color: Colors.white.withOpacity(0.85))),
      const SizedBox(height: 4),
      Text('$done/${_checkpoints.length} complete', style: GoogleFonts.dmSans(fontSize: 12, color: Colors.white.withOpacity(0.3))),
      const SizedBox(height: 14),
      ..._checkpoints.map((c) => GestureDetector(
        onTap: () => setState(() => c.done = !c.done),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: c.done ? s.color.withOpacity(0.07) : Colors.white.withOpacity(0.03),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: c.done ? s.color.withOpacity(0.27) : Colors.white.withOpacity(0.07)),
          ),
          child: Row(children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 20, height: 20,
              decoration: BoxDecoration(
                color: c.done ? s.color : Colors.transparent,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: c.done ? s.color : Colors.white.withOpacity(0.2), width: 2),
              ),
              child: c.done ? const Center(child: Text('✓', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.black))) : null,
            ),
            const SizedBox(width: 12),
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 200),
              style: GoogleFonts.dmSans(fontSize: 14,
                  color: c.done ? s.color.withOpacity(0.7) : Colors.white.withOpacity(0.65),
                  decoration: c.done ? TextDecoration.lineThrough : TextDecoration.none),
              child: Text(c.label),
            ),
          ]),
        ),
      )),
    ]);
  }

  Widget _aiTab(Subject s) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      RichText(text: TextSpan(children: [
        TextSpan(text: 'AI Tutor ', style: GoogleFonts.playfairDisplay(fontSize: 17, fontWeight: FontWeight.w700, color: Colors.white.withOpacity(0.85))),
        TextSpan(text: '— powered by CRAG', style: GoogleFonts.dmSans(fontSize: 12, color: s.color)),
      ])),
      const SizedBox(height: 16),
      ..._chatHistory.map((msg) {
        final isUser = msg.role == 'user';
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
            children: [
              if (!isUser) ...[
                Container(width: 28, height: 28,
                    decoration: BoxDecoration(color: s.color.withOpacity(0.15), borderRadius: BorderRadius.circular(8)),
                    child: Center(child: Text('✦', style: TextStyle(fontSize: 13, color: s.color)))),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: isUser ? s.color.withOpacity(0.15) : Colors.white.withOpacity(0.03),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: isUser ? s.color.withOpacity(0.3) : Colors.white.withOpacity(0.06)),
                  ),
                  child: isUser
                      ? Text(msg.content, style: GoogleFonts.dmSans(fontSize: 14, color: Colors.white.withOpacity(0.85)))
                      : MarkdownBody(data: msg.content, styleSheet: MarkdownStyleSheet(
                          p: GoogleFonts.dmSans(fontSize: 14, color: Colors.white.withOpacity(0.8), height: 1.6),
                          strong: GoogleFonts.dmSans(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white),
                        )),
                ),
              ),
            ],
          ),
        );
      }),
      if (_loadingAI) Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: Colors.white.withOpacity(0.03), borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withOpacity(0.06))),
          child: Text('✦ Thinking...', style: GoogleFonts.dmSans(fontSize: 13, color: Colors.white.withOpacity(0.3))),
        ),
      ),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(child: TextField(
          controller: _queryCtrl, onSubmitted: (_) => _handleAsk(),
          style: GoogleFonts.dmSans(fontSize: 14, color: Colors.white),
          decoration: InputDecoration(hintText: 'Ask about ${s.name}...'),
        )),
        const SizedBox(width: 8),
        GestureDetector(
          onTap: _handleAsk,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            decoration: BoxDecoration(color: s.color, borderRadius: BorderRadius.circular(14)),
            child: Text('Ask', style: GoogleFonts.dmSans(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.black)),
          ),
        ),
      ]),
    ]);
  }

  Widget _quizTab(Subject s) {
    if (_loadingQuiz) return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      CircularProgressIndicator(color: s.color),
      const SizedBox(height: 16),
      Text('Generating quiz from your documents...', style: GoogleFonts.dmSans(fontSize: 13, color: Colors.white.withOpacity(0.4))),
    ]));

    if (_materials.isEmpty) return _noDocsBanner(s, 'quiz');

    if (_quizQuestions.isEmpty) return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Text('No quiz loaded', style: GoogleFonts.playfairDisplay(fontSize: 18, color: Colors.white.withOpacity(0.5))),
      const SizedBox(height: 14),
      _ActionButton(label: 'Generate Quiz', color: s.color, onTap: _loadQuiz),
    ]));

    if (_quizFinished) return _quizResultView(s);

    final q = _quizQuestions[_quizIndex];
    final options = List<String>.from(q['options']);
    final correctIndex = q['correctIndex'] as int;

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Text('Question ${_quizIndex + 1} of ${_quizQuestions.length}',
            style: GoogleFonts.dmSans(fontSize: 13, color: Colors.white.withOpacity(0.4))),
        const Spacer(),
        Text('Score: $_quizScore', style: GoogleFonts.dmSans(fontSize: 13, color: s.color, fontWeight: FontWeight.w600)),
      ]),
      const SizedBox(height: 8),
      ClipRRect(borderRadius: BorderRadius.circular(4), child: LinearProgressIndicator(
        value: (_quizIndex + 1) / _quizQuestions.length,
        backgroundColor: Colors.white.withOpacity(0.06),
        color: s.color, minHeight: 3,
      )),
      const SizedBox(height: 24),
      Text(q['question'] as String,
          style: GoogleFonts.playfairDisplay(fontSize: 19, fontWeight: FontWeight.w700, color: Colors.white.withOpacity(0.9), height: 1.4)),
      const SizedBox(height: 20),
      ...List.generate(options.length, (i) {
        Color borderColor = Colors.white.withOpacity(0.08);
        Color bgColor = Colors.white.withOpacity(0.02);
        Color textColor = Colors.white.withOpacity(0.75);
        if (_quizAnswered) {
          if (i == correctIndex)         { borderColor = const Color(0xFF22C55E); bgColor = const Color(0xFF22C55E).withOpacity(0.08); textColor = const Color(0xFF22C55E); }
          else if (i == _selectedOption) { borderColor = const Color(0xFFF87171); bgColor = const Color(0xFFF87171).withOpacity(0.08); textColor = const Color(0xFFF87171); }
        }
        return GestureDetector(
          onTap: _quizAnswered ? null : () {
            setState(() { _selectedOption = i; _quizAnswered = true; if (i == correctIndex) _quizScore++; });
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(12), border: Border.all(color: borderColor)),
            child: Row(children: [
              Container(width: 26, height: 26,
                  decoration: BoxDecoration(color: borderColor.withOpacity(0.1), borderRadius: BorderRadius.circular(6), border: Border.all(color: borderColor)),
                  child: Center(child: Text(['A','B','C','D'][i], style: GoogleFonts.dmMono(fontSize: 11, fontWeight: FontWeight.w700, color: textColor)))),
              const SizedBox(width: 12),
              Expanded(child: Text(options[i], style: GoogleFonts.dmSans(fontSize: 14, color: textColor, height: 1.4))),
              if (_quizAnswered && i == correctIndex) const Icon(Icons.check_circle_outline, color: Color(0xFF22C55E), size: 16),
              if (_quizAnswered && i == _selectedOption && i != correctIndex) const Icon(Icons.cancel_outlined, color: Color(0xFFF87171), size: 16),
            ]),
          ),
        );
      }),
      if (_quizAnswered) ...[
        if (q['explanation'] != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: Colors.white.withOpacity(0.02), borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white.withOpacity(0.06))),
            child: Text(q['explanation'] as String, style: GoogleFonts.dmSans(fontSize: 13, color: Colors.white.withOpacity(0.5), height: 1.6)),
          ),
        ],
        const SizedBox(height: 16),
        Align(
          alignment: Alignment.centerRight,
          child: _ActionButton(
            label: _quizIndex < _quizQuestions.length - 1 ? 'Next question' : 'See results',
            color: s.color,
            onTap: () {
              if (_quizIndex < _quizQuestions.length - 1) {
                setState(() { _quizIndex++; _selectedOption = null; _quizAnswered = false; });
              } else {
                _finishQuiz();
              }
            },
          ),
        ),
      ],
    ]);
  }

  Widget _quizResultView(Subject s) {
    final pct = (_quizScore / _quizQuestions.length * 100).round();
    final msg = pct >= 80 ? 'Excellent work!' : pct >= 50 ? 'Good effort, keep practising.' : 'Keep studying, you will get there.';
    return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Text('$_quizScore / ${_quizQuestions.length}',
          style: GoogleFonts.playfairDisplay(fontSize: 56, fontWeight: FontWeight.w800, color: s.color)),
      const SizedBox(height: 6),
      Text('$pct% correct', style: GoogleFonts.dmSans(fontSize: 14, color: Colors.white.withOpacity(0.35))),
      const SizedBox(height: 14),
      Text(msg, style: GoogleFonts.dmSans(fontSize: 16, fontWeight: FontWeight.w500, color: Colors.white.withOpacity(0.7))),
      const SizedBox(height: 32),
      _ActionButton(label: 'Try a new quiz', color: s.color, onTap: _loadQuiz),
    ]));
  }

  Widget _noDocsBanner(Subject s, String feature) => Container(
    padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(color: Colors.white.withOpacity(0.02), borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.07))),
    child: Column(children: [
      Text('No documents uploaded', style: GoogleFonts.playfairDisplay(fontSize: 17, fontWeight: FontWeight.w700, color: Colors.white.withOpacity(0.7))),
      const SizedBox(height: 8),
      Text('Upload a PDF or TXT file in the Materials tab to use the $feature feature.',
          textAlign: TextAlign.center,
          style: GoogleFonts.dmSans(fontSize: 13, color: Colors.white.withOpacity(0.35), height: 1.6)),
      const SizedBox(height: 20),
      _ActionButton(label: 'Go to Materials', color: s.color, onTap: () => setState(() => _tabIndex = 0)),
    ]),
  );

  Widget _brainDumpTab() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text('Brain Dump', style: GoogleFonts.playfairDisplay(fontSize: 17, fontWeight: FontWeight.w700, color: Colors.white.withOpacity(0.85))),
    const SizedBox(height: 4),
    Text('Park distracting thoughts here. Stay focused.', style: GoogleFonts.dmSans(fontSize: 12, color: Colors.white.withOpacity(0.3))),
    const SizedBox(height: 14),
    Row(children: [
      Expanded(child: TextField(
        controller: _dumpCtrl,
        onSubmitted: (v) { if (v.trim().isNotEmpty) setState(() { _dumps.insert(0, v.trim()); _dumpCtrl.clear(); }); },
        style: GoogleFonts.dmSans(fontSize: 13, color: Colors.white),
        decoration: const InputDecoration(hintText: "What's on your mind?"),
      )),
      const SizedBox(width: 8),
      GestureDetector(
        onTap: () { final v = _dumpCtrl.text.trim(); if (v.isNotEmpty) setState(() { _dumps.insert(0, v); _dumpCtrl.clear(); }); },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(color: Colors.white.withOpacity(0.07), borderRadius: BorderRadius.circular(14)),
          child: Text('+', style: GoogleFonts.dmSans(fontSize: 18, color: Colors.white.withOpacity(0.6))),
        ),
      ),
    ]),
    const SizedBox(height: 14),
    ..._dumps.asMap().entries.map((e) => Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.03), borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.white.withOpacity(0.06))),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SizedBox(width: 10),
        Expanded(child: Text(e.value, style: GoogleFonts.dmSans(fontSize: 13, color: Colors.white.withOpacity(0.55), height: 1.5))),
        GestureDetector(
          onTap: () => setState(() => _dumps.removeAt(e.key)),
          child: Text('x', style: TextStyle(fontSize: 16, color: Colors.white.withOpacity(0.15))),
        ),
      ]),
    ).animate(delay: (e.key * 50).ms).fadeIn()),
  ]);
}

class _ActionButton extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _ActionButton({required this.label, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(10)),
        child: Text(label, style: GoogleFonts.dmSans(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.black)),
      ),
    );
  }
}

class _MaterialItem {
  final String name, size, uploadedAt;
  final String? path;
  _MaterialItem({required this.name, required this.size, required this.path, required this.uploadedAt});
}

class _MaterialTile extends StatelessWidget {
  final _MaterialItem item;
  final Color color;
  final VoidCallback onDelete;
  const _MaterialTile({required this.item, required this.color, required this.onDelete});

  String get _ext => item.name.contains('.') ? item.name.split('.').last.toUpperCase() : 'FILE';
  String get _icon {
    switch (item.name.split('.').last.toLowerCase()) {
      case 'pdf': return '📄';
      case 'txt': return '📝';
      default: return '📂';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.03), borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white.withOpacity(0.07))),
      child: Row(children: [
        Container(width: 46, height: 46,
            decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(12),
                border: Border.all(color: color.withOpacity(0.18))),
            child: Center(child: Text(_icon, style: const TextStyle(fontSize: 20)))),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(item.name, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: GoogleFonts.dmSans(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white.withOpacity(0.82))),
          const SizedBox(height: 4),
          Row(children: [
            Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(4)),
                child: Text(_ext, style: GoogleFonts.dmMono(fontSize: 9, fontWeight: FontWeight.w700, color: color))),
            const SizedBox(width: 8),
            Text('${item.size.isNotEmpty ? "${item.size} · " : ""}${item.uploadedAt}',
                style: GoogleFonts.dmSans(fontSize: 11, color: Colors.white.withOpacity(0.28))),
          ]),
        ])),
        GestureDetector(
          onTap: onDelete,
          child: Container(width: 32, height: 32,
              decoration: BoxDecoration(color: Colors.white.withOpacity(0.04), borderRadius: BorderRadius.circular(8)),
              child: Center(child: Text('x', style: TextStyle(fontSize: 16, color: Colors.white.withOpacity(0.25))))),
        ),
      ]),
    );
  }
}

class _UploadFAB extends StatelessWidget {
  final Color color;
  final bool loading;
  final VoidCallback onTap;
  const _UploadFAB({required this.color, required this.loading, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: loading ? null : onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: 52,
        padding: const EdgeInsets.symmetric(horizontal: 22),
        decoration: BoxDecoration(
          color: loading ? color.withOpacity(0.6) : color,
          borderRadius: BorderRadius.circular(26),
          boxShadow: [BoxShadow(color: color.withOpacity(0.35), blurRadius: 18, offset: const Offset(0, 5))],
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          loading
              ? SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black.withOpacity(0.6)))
              : const Icon(Icons.upload_file_rounded, color: Colors.black, size: 18),
          const SizedBox(width: 8),
          Text(loading ? 'Uploading...' : 'Upload Material',
              style: GoogleFonts.dmSans(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.black)),
        ]),
      ),
    ).animate().scale(begin: const Offset(0.85, 0.85), end: const Offset(1, 1), duration: 300.ms, curve: Curves.elasticOut);
  }
}