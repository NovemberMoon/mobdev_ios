import 'package:shared_preferences/shared_preferences.dart';

class DraftStorageService {
  final Future<SharedPreferences> Function() _prefsProvider;

  DraftStorageService({Future<SharedPreferences> Function()? prefsProvider})
    : _prefsProvider = prefsProvider ?? SharedPreferences.getInstance;

  String _userPrefix(String username) {
    return 'draft_${Uri.encodeComponent(username)}::';
  }

  String _draftKey(String username, String channel) {
    return '${_userPrefix(username)}${Uri.encodeComponent(channel)}';
  }

  Future<Map<String, String>> loadUserDrafts(String username) async {
    final prefs = await _prefsProvider();
    final prefix = _userPrefix(username);
    final drafts = <String, String>{};

    for (final key in prefs.getKeys()) {
      if (!key.startsWith(prefix)) continue;

      final encodedChannel = key.substring(prefix.length);
      final channel = Uri.decodeComponent(encodedChannel);
      final value = prefs.getString(key);

      if (value != null && value.isNotEmpty) {
        drafts[channel] = value;
      }
    }

    return drafts;
  }

  Future<void> saveDraft({
    required String username,
    required String channel,
    required String text,
  }) async {
    final prefs = await _prefsProvider();
    final key = _draftKey(username, channel);

    if (text.isEmpty) {
      await prefs.remove(key);
    } else {
      await prefs.setString(key, text);
    }
  }

  Future<void> removeDraft({
    required String username,
    required String channel,
  }) async {
    final prefs = await _prefsProvider();
    await prefs.remove(_draftKey(username, channel));
  }

  Future<void> clearUserDrafts(String username) async {
    final prefs = await _prefsProvider();
    final prefix = _userPrefix(username);
    final keysToRemove = prefs
        .getKeys()
        .where((key) => key.startsWith(prefix))
        .toList();

    for (final key in keysToRemove) {
      await prefs.remove(key);
    }
  }
}
