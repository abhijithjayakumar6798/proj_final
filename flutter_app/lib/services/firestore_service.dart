import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FirestoreService {
  static final FirestoreService _instance = FirestoreService._();
  factory FirestoreService() => _instance;
  FirestoreService._();

  final _db = FirebaseFirestore.instance;

  String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  DocumentReference get _userDoc => _db.collection('users').doc(_uid);

  // ── Profile ───────────────────────────────────────────────────────────────

  Future<void> createProfileIfNotExists(String name, String email) async {
    if (_uid == null) return;
    final doc = await _userDoc.get();
    if (!doc.exists) {
      await _userDoc.set({
        'displayName':     name,
        'email':           email,
        'totalXp':         0,
        'level':           1,
        'currentStreak':   0,
        'longestStreak':   0,
        'lastStudyDate':   null,
        'totalSessions':   0,
        'totalFocusMinutes': 0,
        'quizAverage':     0.0,
        'quizCount':       0,
        'totalQuestions':  0,
        'hasUploaded':     false,
        'quizPerfectCount': 0,
        'unlockedBadges':  [],
        'createdAt':       FieldValue.serverTimestamp(),
      });
    }
  }

  Future<Map<String, dynamic>?> getProfile() async {
    if (_uid == null) return null;
    final doc = await _userDoc.get();
    return doc.exists ? doc.data() as Map<String, dynamic> : null;
  }

  // ── XP and Level ──────────────────────────────────────────────────────────

  Future<void> saveXp(int totalXp, int level) async {
    if (_uid == null) return;
    await _userDoc.set({
      'totalXp': totalXp,
      'level':   level,
    }, SetOptions(merge: true));
  }

  Future<int> loadXp() async {
    if (_uid == null) return 0;
    final data = await getProfile();
    return data?['totalXp'] ?? 0;
  }

  // ── Streak ────────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> updateStreak() async {
    if (_uid == null) return {'currentStreak': 0, 'longestStreak': 0};

    final data     = await getProfile();
    final now      = DateTime.now();
    final today    = DateTime(now.year, now.month, now.day);

    final lastRaw  = data?['lastStudyDate'];
    DateTime? lastStudy;
    if (lastRaw != null) {
      final ts = lastRaw as Timestamp;
      lastStudy = DateTime(ts.toDate().year, ts.toDate().month, ts.toDate().day);
    }

    int current = data?['currentStreak'] ?? 0;
    int longest = data?['longestStreak'] ?? 0;

    if (lastStudy == null) {
      current = 1;
    } else if (today.difference(lastStudy).inDays == 1) {
      current += 1;
    } else if (today.difference(lastStudy).inDays == 0) {
      // Already studied today — no change
    } else {
      current = 1;
    }

    if (current > longest) longest = current;

    await _userDoc.set({
      'currentStreak': current,
      'longestStreak': longest,
      'lastStudyDate': Timestamp.fromDate(today),
    }, SetOptions(merge: true));

    // Check streak badges
    await _checkAndUnlockBadge('streak_3',  condition: current >= 3);
    await _checkAndUnlockBadge('streak_7',  condition: current >= 7);
    await _checkAndUnlockBadge('streak_30', condition: current >= 30);

    return {'currentStreak': current, 'longestStreak': longest};
  }

  // ── Sessions ──────────────────────────────────────────────────────────────

  Future<void> recordSession({
    required String subject,
    required int durationMinutes,
    required int questionsAsked,
    required int xpEarned,
  }) async {
    if (_uid == null) return;
    final now   = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    await _userDoc.collection('sessions').add({
      'subject':          subject,
      'durationMinutes':  durationMinutes,
      'questionsAsked':   questionsAsked,
      'xpEarned':         xpEarned,
      'date':             Timestamp.fromDate(today),
      'createdAt':        FieldValue.serverTimestamp(),
    });

    await _userDoc.set({
      'totalSessions':     FieldValue.increment(1),
      'totalFocusMinutes': FieldValue.increment(durationMinutes),
    }, SetOptions(merge: true));

    await updateStreak();
  }

  // ── Questions ─────────────────────────────────────────────────────────────

  Future<void> recordQuestion() async {
    if (_uid == null) return;
    await _userDoc.set({
      'totalQuestions': FieldValue.increment(1),
    }, SetOptions(merge: true));

    final data = await getProfile();
    final total = (data?['totalQuestions'] ?? 0) as int;

    await _checkAndUnlockBadge('first_question', condition: total >= 1);
    await _checkAndUnlockBadge('curious_mind',   condition: total >= 10);
    await _checkAndUnlockBadge('deep_diver',     condition: total >= 50);
  }

  // ── Upload ────────────────────────────────────────────────────────────────

  Future<void> recordUpload() async {
    if (_uid == null) return;
    await _userDoc.set({
      'hasUploaded': true,
    }, SetOptions(merge: true));
    await _checkAndUnlockBadge('uploader', condition: true);
  }

  // ── Quiz ──────────────────────────────────────────────────────────────────

  Future<void> recordQuizResult({
    required String subject,
    required int score,
    required int total,
  }) async {
    if (_uid == null) return;

    await _userDoc.collection('quizResults').add({
      'subject':   subject,
      'score':     score,
      'total':     total,
      'percent':   (score / total * 100).round(),
      'createdAt': FieldValue.serverTimestamp(),
    });

    final data      = await getProfile();
    final oldAvg    = (data?['quizAverage'] ?? 0.0) as num;
    final oldCount  = (data?['quizCount']   ?? 0)   as int;
    final newCount  = oldCount + 1;
    final newAvg    = ((oldAvg * oldCount) + (score / total * 100)) / newCount;

    await _userDoc.set({
      'quizAverage': newAvg.roundToDouble(),
      'quizCount':   newCount,
    }, SetOptions(merge: true));

    // Perfect score badge
    if (score == total) {
      await _checkAndUnlockBadge('quiz_ace', condition: true);
    }
  }

  // ── XP Badges ─────────────────────────────────────────────────────────────

  Future<void> checkXpBadges(int totalXp, int level) async {
    await _checkAndUnlockBadge('xp_500',   condition: totalXp >= 500);
    await _checkAndUnlockBadge('xp_1000',  condition: totalXp >= 1000);
    await _checkAndUnlockBadge('xp_5000',  condition: totalXp >= 5000);
    await _checkAndUnlockBadge('level_5',  condition: level >= 5);
    await _checkAndUnlockBadge('level_10', condition: level >= 10);
  }

  // ── Badge unlock helper ───────────────────────────────────────────────────

  Future<void> _checkAndUnlockBadge(String badgeId, {required bool condition}) async {
    if (!condition || _uid == null) return;
    final data = await getProfile();
    final unlocked = List<String>.from(data?['unlockedBadges'] ?? []);
    if (unlocked.contains(badgeId)) return; // already unlocked
    unlocked.add(badgeId);
    await _userDoc.set({'unlockedBadges': unlocked}, SetOptions(merge: true));
  }

  // ── Load unlocked badges ──────────────────────────────────────────────────

  Future<Set<String>> loadUnlockedBadges() async {
    if (_uid == null) return {};
    final data = await getProfile();
    return Set<String>.from(data?['unlockedBadges'] ?? []);
  }

  // ── Heatmap ───────────────────────────────────────────────────────────────

  Future<Map<DateTime, int>> getActivityData() async {
    if (_uid == null) return {};

    final now   = DateTime.now();
    final since = now.subtract(const Duration(days: 182));

    final snap = await _userDoc
        .collection('sessions')
        .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(since))
        .get();

    final data = <DateTime, int>{};
    for (final doc in snap.docs) {
      final ts   = doc['date'] as Timestamp;
      final date = DateTime(
          ts.toDate().year, ts.toDate().month, ts.toDate().day);
      data[date] = (data[date] ?? 0) + 1;
    }
    return data;
  }

  // ── Stats summary ─────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> getStats() async {
    final data = await getProfile();
    if (data == null) return {};
    return {
      'totalSessions':     data['totalSessions']     ?? 0,
      'totalFocusMinutes': data['totalFocusMinutes'] ?? 0,
      'quizAverage':       data['quizAverage']       ?? 0.0,
      'currentStreak':     data['currentStreak']     ?? 0,
      'longestStreak':     data['longestStreak']      ?? 0,
      'totalXp':           data['totalXp']           ?? 0,
      'level':             data['level']             ?? 1,
    };
  }
}