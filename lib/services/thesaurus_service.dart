import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// Parts of speech used to group live thesaurus results.
enum ThesaurusPartOfSpeech { noun, verb, adjective, adverb, related }

extension ThesaurusPartOfSpeechLabel on ThesaurusPartOfSpeech {
  String get label {
    switch (this) {
      case ThesaurusPartOfSpeech.noun:
        return 'Noun';
      case ThesaurusPartOfSpeech.verb:
        return 'Verb';
      case ThesaurusPartOfSpeech.adjective:
        return 'Adjective';
      case ThesaurusPartOfSpeech.adverb:
        return 'Adverb';
      case ThesaurusPartOfSpeech.related:
        return 'Related words';
    }
  }
}

/// A live synonym/antonym lookup result, grouped by part of speech.
class ThesaurusResult {
  final String query;
  final Map<ThesaurusPartOfSpeech, List<String>> groups;
  final List<String> antonyms;

  const ThesaurusResult({
    required this.query,
    required this.groups,
    this.antonyms = const <String>[],
  });

  bool get isEmpty =>
      groups.values.every((words) => words.isEmpty) && antonyms.isEmpty;

  int get totalCount =>
      groups.values.fold<int>(0, (sum, words) => sum + words.length) +
      antonyms.length;

  List<String> synonymsFor(ThesaurusPartOfSpeech part) =>
      groups[part] ?? const <String>[];
}

/// Raised when a live lookup cannot be completed. The message is written for
/// display in the Thesaurus pane.
class ThesaurusException implements Exception {
  final String message;

  const ThesaurusException(this.message);

  @override
  String toString() => message;
}

/// Retrieves real synonyms from the Datamuse API.
///
/// The app has no HTTP package, so this uses [HttpClient] directly. Results are
/// cached in memory to avoid repeating the same lookup while the pane is open.
class ThesaurusService {
  ThesaurusService();

  static const String _host = 'api.datamuse.com';
  static const Duration _requestTimeout = Duration(seconds: 10);

  final Map<String, ThesaurusResult> _cache = <String, ThesaurusResult>{};

  Future<ThesaurusResult> lookup(String word) async {
    final query = word.trim();
    if (query.isEmpty) {
      throw const ThesaurusException(
        'Select a word in a text box before using the Thesaurus.',
      );
    }

    final cacheKey = query.toLowerCase();
    final cached = _cache[cacheKey];
    if (cached != null) return cached;

    final synUri = Uri.https(_host, '/words', <String, String>{
      'rel_syn': query,
      'md': 'p',
      'max': '60',
    });
    final antUri = Uri.https(_host, '/words', <String, String>{
      'rel_ant': query,
      'max': '30',
    });

    final client = HttpClient()..connectionTimeout = _requestTimeout;
    try {
      final synBody = await _getBody(client, synUri);
      final antBody = await _getBody(client, antUri);

      final result = parseResponse(query, synBody, antonymBody: antBody);
      _cache[cacheKey] = result;
      return result;
    } on ThesaurusException {
      rethrow;
    } on SocketException {
      throw const ThesaurusException(
        'Could not reach the online thesaurus. Check your internet '
        'connection and try again.',
      );
    } on HandshakeException {
      throw const ThesaurusException(
        'Could not establish a secure connection to the online thesaurus. '
        'Check your internet connection and try again.',
      );
    } on TimeoutException {
      throw const ThesaurusException(
        'The online thesaurus took too long to respond. Please try again.',
      );
    } on HttpException {
      throw const ThesaurusException(
        'The online thesaurus could not be reached. Please try again.',
      );
    } on FormatException {
      throw const ThesaurusException(
        'The online thesaurus returned an unreadable response. '
        'Please try again.',
      );
    } finally {
      client.close(force: true);
    }
  }

  Future<String> _getBody(HttpClient client, Uri uri) async {
    final request = await client.getUrl(uri).timeout(_requestTimeout);
    request.headers.set(HttpHeaders.acceptHeader, 'application/json');
    final response = await request.close().timeout(_requestTimeout);
    final body = await response
        .transform(utf8.decoder)
        .join()
        .timeout(_requestTimeout);
    if (response.statusCode != HttpStatus.ok) {
      throw ThesaurusException(
        'The online thesaurus returned an error '
        '(HTTP ${response.statusCode}). Please try again in a moment.',
      );
    }
    return body;
  }

  /// Parses a Datamuse JSON response. Exposed for tests and for keeping the
  /// networking and result shaping concerns separate.
  ThesaurusResult parseResponse(
    String query,
    String body, {
    String? antonymBody,
  }) {
    final decoded = jsonDecode(body);
    if (decoded is! List) {
      throw const ThesaurusException(
        'The online thesaurus returned an unexpected response.',
      );
    }

    final groups = <ThesaurusPartOfSpeech, List<String>>{
      for (final part in ThesaurusPartOfSpeech.values) part: <String>[],
    };
    final seen = <String>{query.toLowerCase()};

    for (final raw in decoded) {
      if (raw is! Map) continue;
      final rawWord = raw['word'];
      if (rawWord is! String) continue;

      final word = rawWord.trim();
      if (word.isEmpty) continue;
      final key = word.toLowerCase();
      if (!seen.add(key)) continue;

      final tags = raw['tags'];
      final part = tags is List
          ? _partOfSpeechFromTags(tags)
          : ThesaurusPartOfSpeech.related;
      groups[part]!.add(word);
    }

    final antonyms = <String>[];
    if (antonymBody != null) {
      try {
        final decodedAnt = jsonDecode(antonymBody);
        if (decodedAnt is List) {
          final seenAnt = <String>{query.toLowerCase()};
          for (final raw in decodedAnt) {
            if (raw is! Map) continue;
            final rawWord = raw['word'];
            if (rawWord is! String) continue;
            final word = rawWord.trim();
            if (word.isEmpty) continue;
            final key = word.toLowerCase();
            if (!seenAnt.add(key)) continue;
            antonyms.add(word);
          }
        }
      } catch (_) {
        // Antonyms are optional; keep synonyms result.
      }
    }

    return ThesaurusResult(query: query, groups: groups, antonyms: antonyms);
  }

  ThesaurusPartOfSpeech _partOfSpeechFromTags(List<dynamic> tags) {
    final values = tags
        .whereType<String>()
        .map((tag) => tag.toLowerCase())
        .toSet();
    if (values.contains('n')) return ThesaurusPartOfSpeech.noun;
    if (values.contains('v')) return ThesaurusPartOfSpeech.verb;
    if (values.contains('adj')) return ThesaurusPartOfSpeech.adjective;
    if (values.contains('adv')) return ThesaurusPartOfSpeech.adverb;
    return ThesaurusPartOfSpeech.related;
  }
}
