import 'dart:collection';
import 'dart:convert';

import 'package:http/http.dart' as http;

enum UpgradeStatus {
  idle,
  installing,
  complete,
}

/// Immutable GitHub release metadata used by update checkers.
class ReleaseInfo {
  final String tagName;
  final List<Map<String, dynamic>> assets;

  ReleaseInfo({
    required this.tagName,
    required List<Map<String, dynamic>> assets,
  }) : assets = UnmodifiableListView(List.of(assets));

  static Future<ReleaseInfo> fetchLatestFromGitHub({
    required String repo,
    required String platformKey,
  }) async {
    final response = await http.get(
      Uri.parse('https://api.github.com/repos/$repo/releases/latest'),
    );
    final json = jsonDecode(response.body) as Map<String, dynamic>;
    try {
      final String latest = json['tag_name'] as String;
      final List<dynamic> assets = json['assets'] as List<dynamic>;
      final assetsForSpecificPlatform = <Map<String, dynamic>>[];
      for (final asset in assets) {
        final map = Map<String, dynamic>.from(asset as Map);
        if ((map['name'] as String).contains(platformKey)) {
          assetsForSpecificPlatform.add(map);
        }
      }
      return ReleaseInfo(
        tagName: latest,
        assets: assetsForSpecificPlatform,
      );
    } catch (e) {
      throw Exception(
          '$e\nFailed to get latest version when fetching: ${json.toString()}');
    }
  }
}
