import 'package:flutter/foundation.dart';
import 'firestore_service.dart';

const int kXpMeaningfulQuestion = 10;
const int kXpIrrelevantQuestion = 2;
const int kXpMilestoneBonus     = 30;
const int kXpFlashCorrectFirst  = 50;
const int kXpFlashCorrectRetry  = 30;

int xpForLevel(int level) => level * 100;

int levelFromTotalXp(int totalXp) {
  int level = 1;
  int accumulated = 0;
  while (level <= 99) {
    final needed = xpForLevel(level);
    if (totalXp < accumulated + needed) break;
    accumulated += needed;
    level++;
  }
  return level;
}

double xpProgressInLevel(int totalXp) {
  final level = levelFromTotalXp(totalXp);
  int accumulated = 0;
  for (int i = 1; i < level; i++) accumulated += xpForLevel(i);
  return ((totalXp - accumulated) / xpForLevel(level)).clamp(0.0, 1.0);
}

class FlashCardProvider {
  static const Map<String, List<Map<String, String>>> _cards = {
    'maths': [
      {'question': 'What is 12 x 12?',              'answer': '144'},
      {'question': 'What is the square root of 81?', 'answer': '9'},
      {'question': 'What is 15% of 200?',            'answer': '30'},
    ],
    'science': [
      {'question': 'What is the chemical symbol for water?', 'answer': 'H2O'},
      {'question': 'What gas do plants absorb?',             'answer': 'Carbon dioxide'},
      {'question': 'What is the powerhouse of the cell?',    'answer': 'Mitochondria'},
    ],
    'history': [
      {'question': 'In what year did World War II end?',          'answer': '1945'},
      {'question': 'Who was the first person to walk on the Moon?','answer': 'Neil Armstrong'},
      {'question': 'What year did the Titanic sink?',             'answer': '1912'},
    ],
    'biology': [
      {'question': 'How many chromosomes do humans have?',        'answer': '46'},
      {'question': 'What process do plants use to make food?',    'answer': 'Photosynthesis'},
    ],
    'physics': [
      {'question': 'What is the speed of light (approx)?',        'answer': '3 x 10^8 m/s'},
      {'question': 'What is Newton\'s second law?',               'answer': 'F = ma'},
    ],
    'chemistry': [
      {'question': 'What is the atomic number of Carbon?',        'answer': '6'},
      {'question': 'What is the pH of pure water?',               'answer': '7'},
    ],
  };

  Map<String, String> getFlashCard(String subject) {
    final key   = subject.toLowerCase().split('_').first;
    final cards = _cards[key] ?? _cards['science']!;
    final copy  = List.of(cards)..shuffle();
    return copy.first;
  }
}

class RewardState extends ChangeNotifier {
  final _firestore = FirestoreService();

  int _totalXp = 0;
  int _meaningfulQuestionsSession = 0;

  int?   _pendingXpGain;
  bool   _levelUpOccurred = false;
  int?   _levelUpFrom;
  int?   _levelUpTo;
  bool   _showFlashCard          = false;
  String _flashQuestion          = '';
  String _flashAnswer            = '';
  bool   _flashFirstAttemptDone  = false;

  int    get totalXp              => _totalXp;
  int    get level                => levelFromTotalXp(_totalXp);
  double get xpProgress           => xpProgressInLevel(_totalXp);
  int    get xpIntoCurrentLevel {
    int accumulated = 0;
    for (int i = 1; i < level; i++) accumulated += xpForLevel(i);
    return _totalXp - accumulated;
  }
  int    get xpForCurrentLevel    => xpForLevel(level);
  int?   get pendingXpGain        => _pendingXpGain;
  bool   get levelUpOccurred      => _levelUpOccurred;
  int?   get levelUpFrom          => _levelUpFrom;
  int?   get levelUpTo            => _levelUpTo;
  bool   get showFlashCard        => _showFlashCard;
  String get flashQuestion        => _flashQuestion;
  String get flashAnswer          => _flashAnswer;
  bool   get flashFirstAttemptDone => _flashFirstAttemptDone;

  /// Load XP from Firestore on startup
  Future<void> load() async {
    try {
      _totalXp = await _firestore.loadXp();
      notifyListeners();
    } catch (_) {
      _totalXp = 0;
      notifyListeners();
    }
  }

  Future<void> _save() async {
    try {
      await _firestore.saveXp(_totalXp, level);
      await _firestore.checkXpBadges(_totalXp, level); // ← XP-based badges
    } catch (_) {}
  }

  void _addXp(int amount) {
    final oldLevel  = level;
    _pendingXpGain  = amount;
    _totalXp       += amount;
    final newLevel  = level;
    if (newLevel > oldLevel) {
      _levelUpOccurred = true;
      _levelUpFrom     = oldLevel;
      _levelUpTo       = newLevel;
    }
    notifyListeners();
  }

  Future<void> recordQuestion({
    required bool meaningful,
    required String subject,
    required FlashCardProvider flashProvider,
  }) async {
    int xp = 0;
    if (meaningful) {
      xp += kXpMeaningfulQuestion;
      _meaningfulQuestionsSession++;
      if (_meaningfulQuestionsSession % 5 == 0) xp += kXpMilestoneBonus;
      if (_meaningfulQuestionsSession % 8 == 0) {
        final card             = flashProvider.getFlashCard(subject);
        _flashQuestion         = card['question']!;
        _flashAnswer           = card['answer']!;
        _flashFirstAttemptDone = false;
        _showFlashCard         = true;
      }
    } else {
      xp += kXpIrrelevantQuestion;
    }
    _addXp(xp);
    await _save();

    // Track question count and unlock question badges
    await _firestore.recordQuestion();

    // Record a study session every 5 meaningful questions
    if (meaningful && _meaningfulQuestionsSession % 5 == 0) {
      await _firestore.recordSession(
        subject:         subject,
        durationMinutes: 0,
        questionsAsked:  5,
        xpEarned:        xp,
      );
    }
  }

  Future<void> recordFlashAnswer({
    required bool correct,
    required bool isFirstAttempt,
  }) async {
    if (correct) {
      _addXp(isFirstAttempt ? kXpFlashCorrectFirst : kXpFlashCorrectRetry);
      _showFlashCard = false;
      await _save();
    } else {
      _flashFirstAttemptDone = true;
      notifyListeners();
    }
  }

  /// Call this when a Pomodoro session completes
  Future<void> recordPomodoroSession({
    required String subject,
    required int durationMinutes,
  }) async {
    await _firestore.recordSession(
      subject:         subject,
      durationMinutes: durationMinutes,
      questionsAsked:  0,
      xpEarned:        0,
    );
    _addXp(20);
    await _save();
  }

  void dismissFlashCard() { _showFlashCard = false; notifyListeners(); }
  void clearPendingXp()   { _pendingXpGain = null;  notifyListeners(); }
  void clearLevelUp()     {
    _levelUpOccurred = false;
    _levelUpFrom     = null;
    _levelUpTo       = null;
    notifyListeners();
  }
}