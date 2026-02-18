import 'package:shared_preferences/shared_preferences.dart';

class GameStateData {
  final int level;
  final int coins;
  final bool hard;
  final bool soundEnabled;
  final String gameMode;
  final int backgroundIndex;
  final int streakCount;
  final String lastOpenDate;
  final bool onboardingSeen;
  final String dailyChallengeDate;
  final bool dailyChallengeDone;
  final int dailyChallengeProgress;

  const GameStateData({
    required this.level,
    required this.coins,
    required this.hard,
    required this.soundEnabled,
    required this.gameMode,
    required this.backgroundIndex,
    required this.streakCount,
    required this.lastOpenDate,
    required this.onboardingSeen,
    required this.dailyChallengeDate,
    required this.dailyChallengeDone,
    required this.dailyChallengeProgress,
  });
}

class AppPreferences {
  AppPreferences._();
  static final AppPreferences instance = AppPreferences._();

  static const String _kDark = 'dark';
  static const String _kLevel = 'level';
  static const String _kCoins = 'coins';
  static const String _kHard = 'hard';
  static const String _kSound = 'sound';
  static const String _kGameMode = 'gameMode';
  static const String _kBackgroundIndex = 'backgroundIndex';
  static const String _kStreakCount = 'streakCount';
  static const String _kLastOpenDate = 'lastOpenDate';
  static const String _kOnboardingSeen = 'onboardingSeen';
  static const String _kDailyChallengeDate = 'dailyChallengeDate';
  static const String _kDailyChallengeDone = 'dailyChallengeDone';
  static const String _kDailyChallengeProgress = 'dailyChallengeProgress';
  static const String _kCachedWordsJson = 'cachedWordsJson';

  SharedPreferences? _cache;

  Future<SharedPreferences> _prefs() async {
    _cache ??= await SharedPreferences.getInstance();
    return _cache!;
  }

  Future<bool> getDarkMode() async {
    final prefs = await _prefs();
    return prefs.getBool(_kDark) ?? false;
  }

  Future<void> setDarkMode(bool dark) async {
    final prefs = await _prefs();
    await prefs.setBool(_kDark, dark);
  }

  Future<GameStateData> loadGameState() async {
    final prefs = await _prefs();
    return GameStateData(
      level: prefs.getInt(_kLevel) ?? 0,
      coins: prefs.getInt(_kCoins) ?? 50,
      hard: prefs.getBool(_kHard) ?? false,
      soundEnabled: prefs.getBool(_kSound) ?? true,
      gameMode: prefs.getString(_kGameMode) ?? 'classic',
      backgroundIndex: prefs.getInt(_kBackgroundIndex) ?? 0,
      streakCount: prefs.getInt(_kStreakCount) ?? 0,
      lastOpenDate: prefs.getString(_kLastOpenDate) ?? '',
      onboardingSeen: prefs.getBool(_kOnboardingSeen) ?? false,
      dailyChallengeDate: prefs.getString(_kDailyChallengeDate) ?? '',
      dailyChallengeDone: prefs.getBool(_kDailyChallengeDone) ?? false,
      dailyChallengeProgress: prefs.getInt(_kDailyChallengeProgress) ?? 0,
    );
  }

  Future<void> saveGameState({
    required int level,
    required int coins,
    required bool hard,
    required bool soundEnabled,
    required String gameMode,
    required int backgroundIndex,
    required int streakCount,
    required String lastOpenDate,
    required bool onboardingSeen,
    required String dailyChallengeDate,
    required bool dailyChallengeDone,
    required int dailyChallengeProgress,
  }) async {
    final prefs = await _prefs();
    await prefs.setInt(_kLevel, level);
    await prefs.setInt(_kCoins, coins);
    await prefs.setBool(_kHard, hard);
    await prefs.setBool(_kSound, soundEnabled);
    await prefs.setString(_kGameMode, gameMode);
    await prefs.setInt(_kBackgroundIndex, backgroundIndex);
    await prefs.setInt(_kStreakCount, streakCount);
    await prefs.setString(_kLastOpenDate, lastOpenDate);
    await prefs.setBool(_kOnboardingSeen, onboardingSeen);
    await prefs.setString(_kDailyChallengeDate, dailyChallengeDate);
    await prefs.setBool(_kDailyChallengeDone, dailyChallengeDone);
    await prefs.setInt(_kDailyChallengeProgress, dailyChallengeProgress);
  }

  Future<void> saveCachedWordsJson(String json) async {
    final prefs = await _prefs();
    await prefs.setString(_kCachedWordsJson, json);
  }

  Future<String?> loadCachedWordsJson() async {
    final prefs = await _prefs();
    return prefs.getString(_kCachedWordsJson);
  }
}
