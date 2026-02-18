import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:share_plus/share_plus.dart';
import 'firebase_options.dart';
import 'shared_preferences.dart' as app_prefs;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await _initFirebase();
  await _initAds();
  runApp(const MyApp());
}

Future<void> _initFirebase() async {
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    debugPrint('Firebase initialized.');
  } catch (e) {
    debugPrint('Firebase initialization failed: $e');
  }
}

Future<void> _initAds() async {
  try {
    if (!_isAdsSupportedPlatform()) return;
    await MobileAds.instance.initialize();
  } catch (e) {
    debugPrint('Ads initialization failed: $e');
  }
}

bool _isAdsSupportedPlatform() {
  if (kIsWeb) return false;
  return defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;
}

const String kPlayStorePackageId = 'com.example.naz_oyun_silme';
const String kPlayStoreShareLink =
    'https://play.google.com/store/apps/details?id=$kPlayStorePackageId';
const String kAppStoreShareLink = 'https://apps.apple.com/';

class AdMobIds {
  static const String _rewardedAndroidTest = 'ca-app-pub-3940256099942544/5224354917';
  static const String _rewardedIosTest = 'ca-app-pub-3940256099942544/1712485313';

  static const String _rewardedAndroid =
      String.fromEnvironment('ADMOB_REWARDED_ANDROID', defaultValue: _rewardedAndroidTest);
  static const String _rewardedIos =
      String.fromEnvironment('ADMOB_REWARDED_IOS', defaultValue: _rewardedIosTest);

  static String get rewardedUnitId {
    if (defaultTargetPlatform == TargetPlatform.iOS) return _rewardedIos;
    return _rewardedAndroid;
  }
}

class AnalyticsService {
  AnalyticsService._();
  static final FirebaseAnalytics _analytics = FirebaseAnalytics.instance;

  static Future<void> log(String name, [Map<String, Object>? params]) async {
    try {
      await _analytics.logEvent(name: name, parameters: params);
    } catch (e) {
      debugPrint('Analytics log failed: $e');
    }
  }
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});
  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  ThemeMode mode = ThemeMode.light;

  @override
  void initState() {
    super.initState();
    _loadTheme();
  }

  Future<void> _loadTheme() async {
    final dark = await app_prefs.AppPreferences.instance.getDarkMode();
    setState(() {
      mode = dark ? ThemeMode.dark : ThemeMode.light;
    });
  }

  Future<void> _toggleTheme() async {
    final dark = mode != ThemeMode.dark;
    await app_prefs.AppPreferences.instance.setDarkMode(dark);
    setState(() => mode = dark ? ThemeMode.dark : ThemeMode.light);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      themeMode: mode,
      theme: ThemeData.light(useMaterial3: true),
      darkTheme: ThemeData.dark(useMaterial3: true),
      home: GameHome(onToggleTheme: _toggleTheme),
    );
  }
}

class SoundManager {
  static final SoundManager _instance = SoundManager._internal();
  bool soundEnabled = true;

  factory SoundManager() => _instance;
  SoundManager._internal();

  Future<void> playCorrect() async {
    if (!soundEnabled) return;
    debugPrint('Correct answer!');
  }

  Future<void> playWrong() async {
    if (!soundEnabled) return;
    debugPrint('Wrong answer!');
  }

  Future<void> playClick() async {
    if (!soundEnabled) return;
    debugPrint('Click!');
  }

  Future<void> playLevelUp() async {
    if (!soundEnabled) return;
    debugPrint('Level Up!');
  }

  Future<void> playShop() async {
    if (!soundEnabled) return;
    debugPrint('Shop!');
  }

  Future<void> playTimeUp() async {
    if (!soundEnabled) return;
    debugPrint('Time Up!');
  }

  void toggleSound() => soundEnabled = !soundEnabled;
}

class AdsService {
  AdsService._();
  static final AdsService instance = AdsService._();

  RewardedAd? _rewardedAd;
  bool _loading = false;

  bool get isRewardedReady => _rewardedAd != null;

  void loadRewarded() {
    if (!_isAdsSupportedPlatform()) return;
    if (_loading || _rewardedAd != null) return;
    _loading = true;
    RewardedAd.load(
      adUnitId: AdMobIds.rewardedUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _rewardedAd = ad;
          _loading = false;
        },
        onAdFailedToLoad: (error) {
          _loading = false;
          debugPrint('Rewarded ad failed to load: $error');
        },
      ),
    );
  }

  Future<bool> showRewarded() async {
    if (!_isAdsSupportedPlatform()) return false;
    final ad = _rewardedAd;
    if (ad == null) {
      loadRewarded();
      return false;
    }

    final completer = Completer<bool>();
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _rewardedAd = null;
        loadRewarded();
        if (!completer.isCompleted) completer.complete(false);
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        ad.dispose();
        _rewardedAd = null;
        loadRewarded();
        if (!completer.isCompleted) completer.complete(false);
      },
    );

    ad.show(
      onUserEarnedReward: (_, reward) {
        debugPrint('Reward earned: ${reward.amount} ${reward.type}');
        if (!completer.isCompleted) completer.complete(true);
      },
    );

    _rewardedAd = null;
    return completer.future;
  }
}

class Achievement {
  final String id;
  final String title;
  final String description;
  final String icon;
  bool unlocked;

  Achievement({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    this.unlocked = false,
  });

  Map<String, dynamic> toMap() => {'id': id, 'unlocked': unlocked};
}

class LeaderboardEntry {
  final int level;
  final int coins;
  final DateTime date;

  LeaderboardEntry({required this.level, required this.coins, required this.date});

  Map<String, dynamic> toMap() => {
    'level': level,
    'coins': coins,
    'date': date.toIso8601String(),
  };

  factory LeaderboardEntry.fromMap(Map<String, dynamic> map) {
    return LeaderboardEntry(
      level: map['level'] ?? 0,
      coins: map['coins'] ?? 0,
      date: DateTime.parse(map['date'] ?? DateTime.now().toIso8601String()),
    );
  }
}

class WordData {
  final String w;
  final String category;
  WordData(this.w, [this.category = 'General']);
}

class BackgroundThemePreset {
  final String id;
  final String label;
  final List<Color> colors;

  const BackgroundThemePreset({
    required this.id,
    required this.label,
    required this.colors,
  });
}

const List<BackgroundThemePreset> backgroundThemes = [
  BackgroundThemePreset(
    id: 'ocean_cool',
    label: 'Store Pro Blue',
    colors: [Color(0xFF1E3A8A), Color(0xFF0EA5E9), Color(0xFF22D3EE)],
  ),
  BackgroundThemePreset(
    id: 'sunset_warm',
    label: 'Sunset Warm',
    colors: [Color(0xFFFF7A59), Color(0xFFFFD166), Color(0xFF06D6A0)],
  ),
  BackgroundThemePreset(
    id: 'forest_neon',
    label: 'Forest Neon',
    colors: [Color(0xFF0B3D2E), Color(0xFF1B5E20), Color(0xFF84CC16)],
  ),
  BackgroundThemePreset(
    id: 'dark_arcade',
    label: 'Dark Arcade',
    colors: [Color(0xFF111827), Color(0xFF1F2937), Color(0xFF14B8A6)],
  ),
  BackgroundThemePreset(
    id: 'candy_pop',
    label: 'Candy Pop',
    colors: [Color(0xFFFF4D6D), Color(0xFFFFB703), Color(0xFF8338EC)],
  ),
  BackgroundThemePreset(
    id: 'sky_purple_blue',
    label: 'Sky Purple-Blue',
    colors: [Color(0xFF4F46E5), Color(0xFF7C3AED), Color(0xFF38BDF8)],
  ),
  BackgroundThemePreset(
    id: 'gold_night',
    label: 'Gold Night',
    colors: [Color(0xFF0F172A), Color(0xFF334155), Color(0xFFF59E0B)],
  ),
];

final List<WordData> defaultWords = [
  WordData("dog", "Animals"),
  WordData("cat", "Animals"),
  WordData("horse", "Animals"),
  WordData("elephant", "Animals"),
  WordData("tiger", "Animals"),
  WordData("lion", "Animals"),
  WordData("monkey", "Animals"),
  WordData("bird", "Animals"),
  WordData("fish", "Animals"),
  WordData("whale", "Animals"),
  WordData("apple", "Food"),
  WordData("banana", "Food"),
  WordData("bread", "Food"),
  WordData("cheese", "Food"),
  WordData("pizza", "Food"),
  WordData("rice", "Food"),
  WordData("carrot", "Food"),
  WordData("chicken", "Food"),
  WordData("coffee", "Food"),
  WordData("soup", "Food"),
  WordData("school", "Places"),
  WordData("hospital", "Places"),
  WordData("airport", "Places"),
  WordData("market", "Places"),
  WordData("hotel", "Places"),
  WordData("library", "Places"),
  WordData("city", "Places"),
  WordData("beach", "Places"),
  WordData("forest", "Places"),
  WordData("mountain", "Places"),
  WordData("book"),
  WordData("water"),
  WordData("world"),
  WordData("friend"),
  WordData("house"),
  WordData("table"),
  WordData("chair"),
  WordData("phone"),
  WordData("music"),
  WordData("family"),
  WordData("people"),
  WordData("street"),
  WordData("garden"),
  WordData("window"),
  WordData("money"),
  WordData("number"),
  WordData("letter"),
  WordData("answer"),
  WordData("question"),
  WordData("problem"),
  WordData("solution"),
];

class GameHome extends StatefulWidget {
  final VoidCallback onToggleTheme;
  const GameHome({super.key, required this.onToggleTheme});

  @override
  State<GameHome> createState() => _GameHomeState();
}

class _GameHomeState extends State<GameHome> {
  static const int _targetLearnerWordCount = 5000;
  static const int _minimumRemoteWordCount = 1000;
  static const int _dailyChallengeTarget = 5;
  int level = 0;
  int coins = 50;
  bool hard = false;
  String gameMode = 'classic';
  int backgroundIndex = 0;
  int streakCount = 0;
  String lastOpenDate = '';
  bool onboardingSeen = false;
  String dailyChallengeDate = '';
  bool dailyChallengeDone = false;
  int dailyChallengeProgress = 0;
  List<WordData> gameWords = List<WordData>.from(defaultWords);
  final soundManager = SoundManager();
  List<Achievement> achievements = [];
  List<LeaderboardEntry> leaderboard = [];

  @override
  void initState() {
    super.initState();
    _initAchievements();
    AdsService.instance.loadRewarded();
    _initialize();
  }

  Future<void> _initialize() async {
    await _load();
    await _loadWordsFromLocalAsset();
    await _handleDailyOpen();
    _showOnboardingIfNeeded();
    await _loadWordsFromFirebase();
  }

  String _todayKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  String _yesterdayKey() {
    final d = DateTime.now().subtract(const Duration(days: 1));
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  void _initAchievements() {
    achievements = [
      Achievement(id: 'first_win', title: 'First Victory', description: 'Complete your first level', icon: 'Trophy'),
      Achievement(id: 'level_10', title: 'Decade', description: 'Reach level 10', icon: 'Star'),
      Achievement(id: 'level_50', title: 'Legend', description: 'Reach level 50', icon: 'Legend'),
      Achievement(id: 'coins_1000', title: 'Rich', description: 'Collect 1000 coins', icon: 'Coin'),
      Achievement(id: 'perfect_game', title: 'Perfect', description: 'Complete a level without hints', icon: 'Perfect'),
    ];
  }

  Future<void> _load() async {
    final state = await app_prefs.AppPreferences.instance.loadGameState();
    int idx = state.backgroundIndex;
    if (idx < 0 || idx >= backgroundThemes.length) idx = 0;
    setState(() {
      level = state.level;
      coins = state.coins;
      hard = state.hard;
      soundManager.soundEnabled = state.soundEnabled;
      gameMode = state.gameMode;
      backgroundIndex = idx;
      streakCount = state.streakCount;
      lastOpenDate = state.lastOpenDate;
      onboardingSeen = state.onboardingSeen;
      dailyChallengeDate = state.dailyChallengeDate;
      dailyChallengeDone = state.dailyChallengeDone;
      dailyChallengeProgress = state.dailyChallengeProgress;
    });
  }

  Future<void> _handleDailyOpen() async {
    final today = _todayKey();
    if (dailyChallengeDate != today) {
      dailyChallengeDate = today;
      dailyChallengeDone = false;
      dailyChallengeProgress = 0;
    }

    if (lastOpenDate == today) {
      await _save();
      return;
    }

    if (lastOpenDate == _yesterdayKey()) {
      streakCount += 1;
    } else {
      streakCount = 1;
    }
    lastOpenDate = today;

    final reward = min(20 + (streakCount * 2), 80);
    coins += reward;
    await AnalyticsService.log('daily_open', {'streak': streakCount, 'reward': reward});
    await _save();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Daily streak: $streakCount days (+$reward coins)')),
    );
  }

  void _showOnboardingIfNeeded() {
    if (onboardingSeen) return;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Welcome to Word Master 5000'),
          content: const Text(
            'Plan:\n'
            '1) Play 5 levels daily.\n'
            '2) Use Hint only when needed.\n'
            '3) Keep your streak alive.\n\n'
            'Goal: improve vocabulary with short daily sessions.',
          ),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Start'),
            ),
          ],
        ),
      );
      onboardingSeen = true;
      await _save();
    });
  }

  Future<void> _loadWordsFromFirebase() async {
    try {
      final snapshot = await FirebaseDatabase.instance.ref('words').get();
      final parsed = _parseWords(snapshot.value);
      if (parsed.isEmpty) throw Exception('EMPTY_REMOTE_WORDS');
      final learnerBase = parsed.length > _targetLearnerWordCount
          ? parsed.take(_targetLearnerWordCount).toList()
          : parsed;
      if (learnerBase.length < _minimumRemoteWordCount && gameWords.length >= _targetLearnerWordCount) {
        await AnalyticsService.log('words_remote_skipped_too_small', {'count': learnerBase.length});
        return;
      }
      await app_prefs.AppPreferences.instance.saveCachedWordsJson(jsonEncode({
        'words': learnerBase.map((w) => {'word': w.w, 'category': w.category}).toList(),
      }));
      final clampedLevel = level.clamp(0, learnerBase.length - 1);
      setState(() {
        gameWords = learnerBase;
        level = clampedLevel;
      });
      await AnalyticsService.log('words_loaded_remote', {'count': learnerBase.length});
      await _save();
    } catch (e) {
      debugPrint('Failed to load words from Firebase: $e');
      final cached = await app_prefs.AppPreferences.instance.loadCachedWordsJson();
      if (cached == null || cached.isEmpty) return;
      try {
        final obj = jsonDecode(cached) as Map<String, dynamic>;
        final list = (obj['words'] as List<dynamic>? ?? [])
            .map((e) => WordData((e['word'] ?? '').toString(), (e['category'] ?? 'General').toString()))
            .where((w) => w.w.isNotEmpty)
            .toList();
        if (list.isEmpty) return;
        if (list.length < _minimumRemoteWordCount && gameWords.length >= _targetLearnerWordCount) {
          return;
        }
        final clampedLevel = level.clamp(0, list.length - 1);
        setState(() {
          gameWords = list;
          level = clampedLevel;
        });
        await AnalyticsService.log('words_loaded_cache', {'count': list.length});
      } catch (_) {
        // ignore bad cache
      }
    }
  }

  Future<void> _loadWordsFromLocalAsset() async {
    try {
      final raw = await rootBundle.loadString('assets/words_5000.json');
      final decoded = jsonDecode(raw);
      final parsed = _parseWords(decoded);
      if (parsed.isEmpty) return;
      final learnerBase = parsed.length > _targetLearnerWordCount
          ? parsed.take(_targetLearnerWordCount).toList()
          : parsed;
      final clampedLevel = level.clamp(0, learnerBase.length - 1);
      setState(() {
        gameWords = learnerBase;
        level = clampedLevel;
      });
      await app_prefs.AppPreferences.instance.saveCachedWordsJson(jsonEncode({
        'words': learnerBase.map((w) => {'word': w.w, 'category': w.category}).toList(),
      }));
      await _save();
      await AnalyticsService.log('words_loaded_asset', {'count': learnerBase.length});
    } catch (e) {
      debugPrint('Failed to load asset words: $e');
    }
  }

  List<WordData> _parseWords(dynamic value) {
    final out = <WordData>[];
    const blockedWords = <String>{
      'nbsp',
      'oldid',
      'ref',
      'refs',
      'www',
      'com',
      'org',
      'http',
      'https',
      'url',
      'vcard',
      'div',
      'style',
      'align',
      'cfcfff',
      'adr',
      'sysop',
      'sockpuppet',
      'sandbox',
      'delete',
      'redirect',
      'wikipedia',
    };

    bool isRealWord(String word) {
      if (word.length < 3 || word.length > 14) return false;
      if (!RegExp(r'^[a-z]+$').hasMatch(word)) return false;
      if (blockedWords.contains(word)) return false;
      return true;
    }

    bool isFallbackWord(String word) {
      if (word.length < 2 || word.length > 20) return false;
      if (!RegExp(r'^[a-z0-9]+$').hasMatch(word)) return false;
      if (blockedWords.contains(word)) return false;
      return true;
    }

    void addWord(dynamic rawWord, dynamic rawCategory) {
      final word = (rawWord ?? '').toString().trim().toLowerCase();
      final category = (rawCategory ?? 'General').toString().trim();
      if (!isRealWord(word)) return;
      out.add(WordData(word, category.isEmpty ? 'General' : category));
    }

    if (value is Map) {
      final entries = value.entries.toList()
        ..sort((a, b) => a.key.toString().compareTo(b.key.toString()));
      for (final entry in entries) {
        final item = entry.value;
        if (item is Map) {
          addWord(item['word'], item['category']);
        } else {
          addWord(item, 'General');
        }
      }
    } else if (value is List) {
      for (final item in value) {
        if (item is Map) {
          addWord(item['word'], item['category']);
        } else {
          addWord(item, 'General');
        }
      }
    }

    if (out.isEmpty) return out;
    final seen = <String>{};
    final unique = <WordData>[];
    for (final w in out) {
      if (seen.add(w.w)) unique.add(w);
    }

    if (unique.length >= _targetLearnerWordCount) {
      return unique;
    }

    void tryAddFallback(dynamic rawWord, dynamic rawCategory) {
      final word = (rawWord ?? '').toString().trim().toLowerCase();
      final category = (rawCategory ?? 'General').toString().trim();
      if (!isFallbackWord(word)) return;
      if (!seen.add(word)) return;
      unique.add(WordData(word, category.isEmpty ? 'General' : category));
    }

    if (value is Map) {
      final entries = value.entries.toList()
        ..sort((a, b) => a.key.toString().compareTo(b.key.toString()));
      for (final entry in entries) {
        final item = entry.value;
        if (item is Map) {
          tryAddFallback(item['word'], item['category']);
        } else {
          tryAddFallback(item, 'General');
        }
        if (unique.length >= _targetLearnerWordCount) break;
      }
    } else if (value is List) {
      for (final item in value) {
        if (item is Map) {
          tryAddFallback(item['word'], item['category']);
        } else {
          tryAddFallback(item, 'General');
        }
        if (unique.length >= _targetLearnerWordCount) break;
      }
    }
    return unique;
  }

  Future<void> _save() async {
    await app_prefs.AppPreferences.instance.saveGameState(
      level: level,
      coins: coins,
      hard: hard,
      soundEnabled: soundManager.soundEnabled,
      gameMode: gameMode,
      backgroundIndex: backgroundIndex,
      streakCount: streakCount,
      lastOpenDate: lastOpenDate,
      onboardingSeen: onboardingSeen,
      dailyChallengeDate: dailyChallengeDate,
      dailyChallengeDone: dailyChallengeDone,
      dailyChallengeProgress: dailyChallengeProgress,
    );
  }

  void _selectBackground() {
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: ListView.builder(
          shrinkWrap: true,
          itemCount: backgroundThemes.length,
          itemBuilder: (_, i) {
            final preset = backgroundThemes[i];
            final selected = i == backgroundIndex;
            return ListTile(
              leading: Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(colors: preset.colors),
                ),
              ),
              title: Text(preset.label),
              trailing: selected ? const Icon(Icons.check, color: Colors.green) : null,
              onTap: () async {
                setState(() => backgroundIndex = i);
                await _save();
                if (mounted) Navigator.pop(context);
              },
            );
          },
        ),
      ),
    );
  }

  void _openMap() async {
    final maxOpen = gameWords.isEmpty ? 0 : level.clamp(0, gameWords.length - 1);
    final chosen = await Navigator.push<int>(
      context,
      MaterialPageRoute(
        builder: (_) => LevelMap(
          openLevel: maxOpen,
          totalLevels: gameWords.isEmpty ? 1 : gameWords.length,
        ),
      ),
    );
    if (chosen != null) {
      setState(() => level = chosen);
      _save();
    }
  }

  void _openAchievements() {
    showModalBottomSheet(
      context: context,
      builder: (_) => SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Padding(padding: EdgeInsets.all(20), child: Text("ACHIEVEMENTS", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold))),
          ...achievements.map((ach) => ListTile(
            leading: Text(ach.icon, style: const TextStyle(fontSize: 32)),
            title: Text(ach.title),
            subtitle: Text(ach.description),
            trailing: ach.unlocked ? const Icon(Icons.check_circle, color: Colors.green) : const Icon(Icons.lock, color: Colors.grey),
          )),
          const SizedBox(height: 20),
        ]),
      ),
    );
  }

  void _openLeaderboard() {
    showModalBottomSheet(
      context: context,
      builder: (_) => SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Padding(padding: EdgeInsets.all(20), child: Text("LEADERBOARD", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold))),
          ListTile(title: const Text("Current Level"), trailing: Text("${level + 1}", style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold))),
          ListTile(title: const Text("Total Coins"), trailing: Text("$coins coins", style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold))),
          const SizedBox(height: 20),
        ]),
      ),
    );
  }

  void _selectGameMode() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Select Game Mode"),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(title: const Text("Classic"), subtitle: const Text("Solve words with time limit"), onTap: () {
            setState(() => gameMode = 'classic');
            _save();
            Navigator.pop(context);
          }),
          ListTile(title: const Text("Time Attack"), subtitle: const Text("Race against time - 10 seconds per word"), onTap: () {
            setState(() => gameMode = 'timeattack');
            _save();
            Navigator.pop(context);
          }),
          ListTile(title: const Text("Endless"), subtitle: const Text("Keep playing until you fail"), onTap: () {
            setState(() => gameMode = 'endless');
            _save();
            Navigator.pop(context);
          }),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GameScreen(
      level: level,
      coins: coins,
      hard: hard,
      gameMode: gameMode,
      words: gameWords,
      backgroundTheme: backgroundThemes[backgroundIndex],
      soundManager: soundManager,
      achievements: achievements,
      onLevelUp: (nl, nc) async {
        setState(() {
          level = nl;
          coins = nc;
        });
        await _onLevelCompleted(nl);
        await AnalyticsService.log('level_up', {'level': nl, 'coins': nc});
        _checkAchievements();
        await _save();
      },
      onOpenMap: _openMap,
      onToggleTheme: widget.onToggleTheme,
      onToggleHard: () async {
        setState(() => hard = !hard);
        await _save();
      },
      onToggleSound: () async {
        setState(() => soundManager.toggleSound());
        await _save();
      },
      onOpenAchievements: _openAchievements,
      onOpenLeaderboard: _openLeaderboard,
      onOpenProgress: _openProgressDashboard,
      onSelectGameMode: _selectGameMode,
      onSelectBackground: _selectBackground,
    );
  }

  Future<void> _onLevelCompleted(int newLevel) async {
    final today = _todayKey();
    if (dailyChallengeDate != today) {
      dailyChallengeDate = today;
      dailyChallengeDone = false;
      dailyChallengeProgress = 0;
    }
    if (!dailyChallengeDone) {
      dailyChallengeProgress += 1;
      if (dailyChallengeProgress >= _dailyChallengeTarget) {
        dailyChallengeDone = true;
        coins += 120;
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Daily challenge completed! +120 coins')),
          );
        }
        await AnalyticsService.log('daily_challenge_completed', {'level': newLevel});
      }
    }
  }

  void _openProgressDashboard() {
    final completedWords = level.clamp(0, gameWords.length);
    final total = gameWords.isEmpty ? 1 : gameWords.length;
    final pct = ((completedWords / total) * 100).toStringAsFixed(1);

    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Progress Dashboard', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              ListTile(title: const Text('Completed Words'), trailing: Text('$completedWords / $total')),
              ListTile(title: const Text('Completion'), trailing: Text('$pct%')),
              ListTile(title: const Text('Current Streak'), trailing: Text('$streakCount days')),
              ListTile(
                title: const Text('Daily Challenge'),
                trailing: Text(dailyChallengeDone ? 'Done' : '$dailyChallengeProgress / $_dailyChallengeTarget'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _checkAchievements() {
    if (level >= 0 && !achievements[0].unlocked) {
      achievements[0].unlocked = true;
      _showAchievementUnlocked(achievements[0]);
    }
    if (level >= 10 && !achievements[1].unlocked) {
      achievements[1].unlocked = true;
      _showAchievementUnlocked(achievements[1]);
    }
    if (level >= 50 && !achievements[2].unlocked) {
      achievements[2].unlocked = true;
      _showAchievementUnlocked(achievements[2]);
    }
    if (coins >= 1000 && !achievements[3].unlocked) {
      achievements[3].unlocked = true;
      _showAchievementUnlocked(achievements[3]);
    }
  }

  void _showAchievementUnlocked(Achievement ach) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("Unlocked: ${ach.title} - ${ach.description}"), duration: const Duration(seconds: 3)),
    );
  }
}

class LevelMap extends StatelessWidget {
  final int openLevel;
  final int totalLevels;
  const LevelMap({super.key, required this.openLevel, required this.totalLevels});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("LEVEL MAP ($totalLevels words)")),
      body: GridView.builder(
        padding: const EdgeInsets.all(16),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 4),
        itemCount: totalLevels,
        itemBuilder: (_, i) {
          final enabled = i <= openLevel;
          return Padding(
            padding: const EdgeInsets.all(8),
            child: ElevatedButton(onPressed: enabled ? () => Navigator.pop(context, i) : null, child: Text("${i + 1}")),
          );
        },
      ),
    );
  }
}

class GameScreen extends StatefulWidget {
  final int level;
  final int coins;
  final bool hard;
  final String gameMode;
  final List<WordData> words;
  final BackgroundThemePreset backgroundTheme;
  final SoundManager soundManager;
  final List<Achievement> achievements;
  final Future<void> Function(int, int) onLevelUp;
  final VoidCallback onOpenMap;
  final VoidCallback onToggleTheme;
  final VoidCallback onToggleHard;
  final VoidCallback onToggleSound;
  final VoidCallback onOpenAchievements;
  final VoidCallback onOpenLeaderboard;
  final VoidCallback onOpenProgress;
  final VoidCallback onSelectGameMode;
  final VoidCallback onSelectBackground;

  const GameScreen({
    super.key,
    required this.level,
    required this.coins,
    required this.hard,
    required this.gameMode,
    required this.words,
    required this.backgroundTheme,
    required this.soundManager,
    required this.achievements,
    required this.onLevelUp,
    required this.onOpenMap,
    required this.onToggleTheme,
    required this.onToggleHard,
    required this.onToggleSound,
    required this.onOpenAchievements,
    required this.onOpenLeaderboard,
    required this.onOpenProgress,
    required this.onSelectGameMode,
    required this.onSelectBackground,
  });

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late WordData current;
  List<String> letters = [];
  List<String> ans = [];
  int currentLevel = 0;
  int coins = 0;
  int timeLeft = 30;
  int combo = 0;
  Timer? timer;
  late int baseTime;

  @override
  void initState() {
    super.initState();
    currentLevel = widget.level;
    coins = widget.coins;
    _start();
  }

  @override
  void didUpdateWidget(covariant GameScreen oldWidget) {
    super.didUpdateWidget(oldWidget);

    final levelChangedFromParent = widget.level != oldWidget.level && widget.level != currentLevel;
    final coinsChangedFromParent = widget.coins != oldWidget.coins && widget.coins != coins;
    final modeChanged = widget.gameMode != oldWidget.gameMode || widget.hard != oldWidget.hard;

    if (levelChangedFromParent || modeChanged) {
      currentLevel = widget.level;
      coins = widget.coins;
      _start();
      return;
    }

    if (coinsChangedFromParent) {
      setState(() => coins = widget.coins);
    }
  }

  int _timeForLevel() {
    if (widget.gameMode == 'timeattack') return 10;
    if (widget.hard) return 20;
    return 30;
  }

  int _extraLetters() => widget.hard ? 1 : 2;

  int _reward() {
    int base = widget.hard ? 6 : 10;
    base += combo * 2;
    return base;
  }

  void _start() {
    timer?.cancel();
    if (widget.words.isEmpty) {
      return;
    }
    if (currentLevel >= widget.words.length) {
      _showAllWordsCompleted();
      return;
    }
    baseTime = _timeForLevel();
    timeLeft = baseTime;
    current = widget.words[currentLevel];
    ans = List.filled(current.w.length, "");
    letters = current.w.toUpperCase().split("")..addAll(_rand(_extraLetters()))..shuffle();
    
    timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (timeLeft <= 0) {
        t.cancel();
        widget.soundManager.playTimeUp();
        _showGameOver();
      } else {
        if (mounted) setState(() => timeLeft--);
      }
    });
    if (mounted) setState(() {});
  }

  List<String> _rand(int n) {
    const a = "ABCDEFGHIJKLMNOPQRSTUVWXYZ";
    final r = Random();
    return List.generate(n, (_) => a[r.nextInt(a.length)]);
  }

  Future<void> _pick(String l) async {
    widget.soundManager.playClick();

    final target = current.w.toUpperCase();
    bool found = false;

    setState(() {
      for (int i = 0; i < target.length; i++) {
        if (target[i] == l && ans[i].isEmpty) {
          ans[i] = l;
          found = true;
        }
      }
      if (!found) {
        for (int i = 0; i < ans.length; i++) {
          if (ans[i].isEmpty) {
            ans[i] = l;
            break;
          }
        }
      }
    });

    if (found) {
      await widget.soundManager.playCorrect();
      if (ans.join() == target) {
        await Future.delayed(const Duration(milliseconds: 200));
        widget.soundManager.playLevelUp();
        combo++;
        int newCoins = coins + _reward();
        currentLevel++;
        coins = newCoins;
        await widget.onLevelUp(currentLevel, newCoins);
        await Future.delayed(const Duration(milliseconds: 500));
        if (mounted) _start();
      }
    } else {
      await widget.soundManager.playWrong();
    }
  }

  void _clear() {
    widget.soundManager.playClick();
    setState(() => ans = List.filled(ans.length, ""));
  }

  void _check() async {
    if (ans.join() == current.w.toUpperCase()) {
      widget.soundManager.playCorrect();
      combo++;
      int newCoins = coins + _reward();
      currentLevel++;
      coins = newCoins;
      await widget.onLevelUp(currentLevel, newCoins);
      await Future.delayed(const Duration(milliseconds: 500));
      widget.soundManager.playLevelUp();
      _start();
    } else {
      widget.soundManager.playWrong();
      combo = 0;
    }
  }

  void _showGameOver() {
    timer?.cancel();
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: const Text("GAME OVER"),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text("Level: ${currentLevel + 1}", style: const TextStyle(fontSize: 20)),
          Text("Coins: $coins", style: const TextStyle(fontSize: 20)),
        ]),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() {
                combo = 0;
                _start();
              });
            },
            child: const Text("Restart"),
          ),
        ],
      ),
    );
  }

  Future<bool> _syncProgress() async {
    try {
      await widget.onLevelUp(currentLevel, coins);
      return true;
    } catch (_) {
      return false;
    }
  }

  void _showAllWordsCompleted() {
    timer?.cancel();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("All Words Completed"),
        content: Text("You completed ${widget.words.length} words."),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("OK"),
          ),
        ],
      ),
    );
  }

  void _showShopFeedback(String message, {required bool saved}) {
    final suffix = saved ? " (Saved)" : " (Save failed)";
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("$message$suffix")));
  }

  void _buyTime() async {
    if (coins >= 40) {
      widget.soundManager.playShop();
      setState(() {
        coins -= 40;
        timeLeft += 10;
      });
      final saved = await _syncProgress();
      if (!mounted) return;
      Navigator.pop(context);
      _showShopFeedback("Time added.", saved: saved);
    }
  }

  void _buyHint() async {
    if (coins >= 30) {
      widget.soundManager.playShop();
      setState(() => coins -= 30);
      final saved = await _syncProgress();
      if (!mounted) return;
      Navigator.pop(context);
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text("Hint"),
          content: Text("Word: ${current.w}"),
          actions: [ElevatedButton(onPressed: () { Navigator.pop(context); _showShopFeedback("Hint used.", saved: saved); }, child: const Text("OK"))],
        ),
      );
    }
  }

  void _buyCoins() async {
    widget.soundManager.playShop();
    Navigator.pop(context);
    await AnalyticsService.log('reward_ad_requested');
    final earned = await AdsService.instance.showRewarded();
    if (!mounted) return;
    if (!earned) {
      await AnalyticsService.log('reward_ad_not_completed');
      _showShopFeedback("Reward ad not completed.", saved: false);
      return;
    }
    setState(() => coins += 100);
    final saved = await _syncProgress();
    await AnalyticsService.log('reward_ad_completed', {'coins': coins});
    if (!mounted) return;
    _showShopFeedback("Reward claimed: +100 coins.", saved: saved);
  }

  void _buyDoubleCoins() async {
    if (coins >= 50) {
      widget.soundManager.playShop();
      setState(() => coins -= 50);
      final saved = await _syncProgress();
      if (!mounted) return;
      Navigator.pop(context);
      _showShopFeedback("Double coins activated.", saved: saved);
    }
  }

  void _buySkipWord() async {
    if (coins >= 25) {
      widget.soundManager.playShop();
      setState(() => coins -= 25);
      final saved = await _syncProgress();
      if (!mounted) return;
      Navigator.pop(context);
      _start();
      _showShopFeedback("Word skipped.", saved: saved);
    }
  }

  void _shop() {
    widget.soundManager.playClick();
    AdsService.instance.loadRewarded();
    showModalBottomSheet(
      context: context,
      builder: (_) => SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Padding(padding: EdgeInsets.all(20), child: Text("SHOP", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold))),
          const Divider(),
          const Padding(padding: EdgeInsets.all(8), child: Text("TIME BOOSTERS", style: TextStyle(fontWeight: FontWeight.bold))),
          ListTile(
            leading: const Icon(Icons.timer, color: Colors.blue),
            title: const Text("+10 Seconds"),
            trailing: const Text("40 coins", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
            onTap: coins >= 40 ? _buyTime : null,
          ),
          const Padding(padding: EdgeInsets.all(8), child: Text("HINTS & HELPERS", style: TextStyle(fontWeight: FontWeight.bold))),
          ListTile(
            leading: const Icon(Icons.lightbulb, color: Colors.amber),
            title: const Text("Get Hint"),
            trailing: const Text("30 coins", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
            onTap: coins >= 30 ? _buyHint : null,
          ),
          ListTile(
            leading: const Icon(Icons.skip_next, color: Colors.purple),
            title: const Text("Skip Word"),
            trailing: const Text("25 coins", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
            onTap: coins >= 25 ? _buySkipWord : null,
          ),
          const Padding(padding: EdgeInsets.all(8), child: Text("POWER-UPS", style: TextStyle(fontWeight: FontWeight.bold))),
          ListTile(
            leading: const Icon(Icons.monetization_on, color: Colors.green),
            title: const Text("2x Coins"),
            subtitle: const Text("Double coins for next 5 correct answers"),
            trailing: const Text("50 coins", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
            onTap: coins >= 50 ? _buyDoubleCoins : null,
          ),
          ListTile(
            leading: const Icon(Icons.card_giftcard, color: Colors.pink),
            title: const Text("Watch Ad +100"),
            subtitle: Text(AdsService.instance.isRewardedReady ? "Rewarded ad available" : "Ad is loading..."),
            trailing: const Text("AD", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.green)),
            onTap: _buyCoins,
          ),
          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.all(16),
            child: ElevatedButton(onPressed: () => Navigator.pop(context), style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(50)), child: const Text("Close Shop")),
          ),
        ]),
      ),
    );
  }

  Future<void> _openFeedbackSheet() async {
    final controller = TextEditingController();
    String type = 'suggestion';

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 16,
            bottom: MediaQuery.of(context).viewInsets.bottom + 16,
          ),
          child: StatefulBuilder(
            builder: (context, setSheetState) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Serh ve Teklif',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: type,
                    decoration: const InputDecoration(labelText: 'Nov'),
                    items: const [
                      DropdownMenuItem(value: 'suggestion', child: Text('Teklif')),
                      DropdownMenuItem(value: 'issue', child: Text('Irad/Problem')),
                    ],
                    onChanged: (v) {
                      if (v == null) return;
                      setSheetState(() => type = v);
                    },
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: controller,
                    maxLines: 4,
                    maxLength: 300,
                    decoration: const InputDecoration(
                      hintText: 'Serhini yaz...',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Bagla'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () async {
                            final message = controller.text.trim();
                            if (message.length < 5) {
                              ScaffoldMessenger.of(this.context).showSnackBar(
                                const SnackBar(content: Text('Minimum 5 simvol yazin.')),
                              );
                              return;
                            }
                            try {
                              await FirebaseDatabase.instance.ref('feedback').push().set({
                                'type': type,
                                'message': message,
                                'level': currentLevel,
                                'coins': coins,
                                'gameMode': widget.gameMode,
                                'createdAt': ServerValue.timestamp,
                              });
                              await AnalyticsService.log('feedback_sent', {'type': type});
                              if (!mounted) return;
                              Navigator.of(this.context).pop();
                              ScaffoldMessenger.of(this.context).showSnackBar(
                                const SnackBar(content: Text('Tesekkurler! Serhiniz gonderildi.')),
                              );
                            } catch (e) {
                              ScaffoldMessenger.of(this.context).showSnackBar(
                                SnackBar(content: Text('Gonderme xetasi: $e')),
                              );
                            }
                          },
                          child: const Text('Gonder'),
                        ),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Future<void> _shareAppLink() async {
    final link = (defaultTargetPlatform == TargetPlatform.iOS) ? kAppStoreShareLink : kPlayStoreShareLink;
    final text =
        'Word Master 5000 ile English soz oyren. Yukle: $link';
    await Share.share(text);
    await AnalyticsService.log('share_link_clicked');
  }

  Future<void> _rateApp() async {
    try {
      final inAppReview = InAppReview.instance;
      if (await inAppReview.isAvailable()) {
        await inAppReview.requestReview();
      } else if (defaultTargetPlatform == TargetPlatform.android) {
        await inAppReview.openStoreListing();
      } else {
        await Share.share('Oyunu qiymetlendir: $kAppStoreShareLink');
      }
      await AnalyticsService.log('rate_app_clicked');
    } catch (_) {
      await Share.share('Oyunu qiymetlendir: $kPlayStoreShareLink');
    }
  }

  void _handleTopMenu(String value) {
    switch (value) {
      case 'map':
        widget.onOpenMap();
        break;
      case 'ach':
        widget.onOpenAchievements();
        break;
      case 'leader':
        widget.onOpenLeaderboard();
        break;
      case 'progress':
        widget.onOpenProgress();
        break;
      case 'mode':
        widget.onSelectGameMode();
        break;
      case 'bg':
        widget.onSelectBackground();
        break;
      case 'theme':
        widget.onToggleTheme();
        break;
      case 'hard':
        widget.onToggleHard();
        break;
      case 'sound':
        widget.onToggleSound();
        break;
      case 'shop':
        _shop();
        break;
      case 'feedback':
        _openFeedbackSheet();
        break;
      case 'share':
        _shareAppLink();
        break;
      case 'rate':
        _rateApp();
        break;
    }
  }

  PopupMenuButton<String> _buildTopMenuButton() {
    return PopupMenuButton<String>(
      icon: const Icon(Icons.menu),
      onSelected: _handleTopMenu,
      itemBuilder: (context) => [
        const PopupMenuItem(value: 'map', child: Text("Level Map")),
        const PopupMenuItem(value: 'ach', child: Text("Achievements")),
        const PopupMenuItem(value: 'leader', child: Text("Leaderboard")),
        const PopupMenuItem(value: 'progress', child: Text("Progress Dashboard")),
        const PopupMenuItem(value: 'mode', child: Text("Game Mode")),
        const PopupMenuItem(value: 'bg', child: Text("Background Style")),
        const PopupMenuItem(value: 'shop', child: Text("Shop")),
        const PopupMenuItem(value: 'feedback', child: Text("Serh / Teklif")),
        const PopupMenuItem(value: 'share', child: Text("Linki Paylas")),
        const PopupMenuItem(value: 'rate', child: Text("Qiymetlendir")),
        const PopupMenuDivider(),
        const PopupMenuItem(value: 'theme', child: Text("Toggle Theme")),
        PopupMenuItem(value: 'hard', child: Text(widget.hard ? "Hard: ON/OFF" : "Hard: OFF/ON")),
        PopupMenuItem(
          value: 'sound',
          child: Text(widget.soundManager.soundEnabled ? "Sound: ON/OFF" : "Sound: OFF/ON"),
        ),
      ],
    );
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final modeDisplay = widget.gameMode == 'classic'
        ? 'Classic'
        : widget.gameMode == 'timeattack'
            ? 'Time Attack'
            : 'Endless';
    final avgLuminance = widget.backgroundTheme.colors
            .map((c) => c.computeLuminance())
            .reduce((a, b) => a + b) /
        widget.backgroundTheme.colors.length;
    final darkBg = avgLuminance < 0.45;
    final textColor = darkBg ? Colors.white : Colors.black87;
    final mutedTextColor =
        darkBg ? Colors.white.withValues(alpha: 0.85) : Colors.black87.withValues(alpha: 0.78);
    final panelColor = darkBg ? Colors.black.withValues(alpha: 0.20) : Colors.white.withValues(alpha: 0.62);
    final slotBorderColor = darkBg ? Colors.white70 : Colors.black87;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text("LEVEL ${currentLevel + 1}"),
        centerTitle: true,
        foregroundColor: textColor,
        backgroundColor: widget.backgroundTheme.colors.first.withValues(alpha: 0.9),
        leading: _buildTopMenuButton(),
        actions: [
          Center(child: Text("Coins: $coins  ", style: TextStyle(color: mutedTextColor))),
          if (combo > 0) Center(child: Text("Combo: $combo  ", style: TextStyle(color: mutedTextColor))),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: widget.backgroundTheme.colors,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: Center(
            child: Container(
              margin: const EdgeInsets.all(14),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: panelColor,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: Colors.white.withValues(alpha: 0.20)),
              ),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Text(modeDisplay, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: textColor)),
                const SizedBox(height: 10),
                Text("Time: $timeLeft", style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: textColor)),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: ans.asMap().entries.map((entry) {
                    final i = entry.key;
                    final e = entry.value;
                    final target = current.w.toUpperCase();
                    final correct = e.isNotEmpty && e == target[i];
                    return Container(
                      width: 45,
                      height: 45,
                      margin: const EdgeInsets.all(5),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: darkBg ? 0.08 : 0.45),
                        border: Border.all(width: 2, color: correct ? Colors.greenAccent : slotBorderColor),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        e,
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: correct ? Colors.greenAccent : textColor,
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 30),
                if (combo > 0)
                  Text("COMBO x$combo!", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: textColor)),
                const SizedBox(height: 15),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: letters
                        .map(
                          (l) => ElevatedButton(
                            onPressed: () => _pick(l),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white.withValues(alpha: darkBg ? 0.18 : 0.86),
                              foregroundColor: darkBg ? Colors.white : Colors.black87,
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            ),
                            child: Text(l, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                          ),
                        )
                        .toList(),
                  ),
                ),
                const SizedBox(height: 40),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ElevatedButton(
                      onPressed: _check,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 15),
                      ),
                      child: const Text("CHECK", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    ),
                    const SizedBox(width: 20),
                    ElevatedButton(
                      onPressed: _clear,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 15),
                      ),
                      child: const Text("CLEAR", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

