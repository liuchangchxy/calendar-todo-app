import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'package:dayspark/domain/providers/locale_provider.dart';

const _keyAiApiKey = 'ai_api_key';
const _keyAiBaseUrl = 'ai_base_url';
const _keyAiModel = 'ai_model';

/// Preset AI providers.
class AiProviderPreset {
  final String name;
  final String baseUrl;
  const AiProviderPreset({required this.name, required this.baseUrl});
}

const kAiPresets = <AiProviderPreset>[
  AiProviderPreset(name: 'OpenAI', baseUrl: 'https://api.openai.com/v1'),
  // Anthropic is deliberately absent: this client speaks the OpenAI
  // chat-completions contract, and offering a provider that cannot answer was
  // a fake option. Use an OpenAI-compatible gateway for Claude models.
  AiProviderPreset(name: 'DeepSeek', baseUrl: 'https://api.deepseek.com/v1'),
  AiProviderPreset(
    name: 'Google Gemini',
    baseUrl: 'https://generativelanguage.googleapis.com/v1beta/openai',
  ),
  AiProviderPreset(name: 'Moonshot', baseUrl: 'https://api.moonshot.cn/v1'),
  AiProviderPreset(
    name: 'Qwen',
    baseUrl: 'https://dashscope.aliyuncs.com/compatible-mode/v1',
  ),
  AiProviderPreset(
    name: 'GLM',
    baseUrl: 'https://open.bigmodel.cn/api/paas/v4',
  ),
  AiProviderPreset(name: 'Ollama', baseUrl: 'http://localhost:11434/v1'),
  AiProviderPreset(name: 'LM Studio', baseUrl: 'http://localhost:1234/v1'),
];

/// Fetch available models from an OpenAI-compatible /models endpoint.
Future<List<String>> fetchModels(String baseUrl, String apiKey) async {
  final dio = Dio()..options.connectTimeout = const Duration(seconds: 5);
  final resp = await dio.get<List<dynamic>>(
    '$baseUrl/models',
    options: Options(
      headers: {
        'Authorization': 'Bearer $apiKey',
        'Content-Type': 'application/json',
      },
    ),
  );
  final models = <String>[];
  for (final item in resp.data ?? <dynamic>[]) {
    final map = item as Map<String, dynamic>;
    final id = map['id'] as String?;
    if (id != null) models.add(id);
  }
  models.sort();
  return models;
}

/// AI configuration state.
class AiConfig {
  final String apiKey;
  final String baseUrl;
  final String model;

  AiConfig({required this.apiKey, required this.baseUrl, required this.model});
}

/// Current AI config (read from secure storage).
final aiConfigProvider = FutureProvider<AiConfig?>((ref) async {
  try {
    const storage = FlutterSecureStorage();
    final apiKey = await storage.read(key: _keyAiApiKey);
    final baseUrl = await storage.read(key: _keyAiBaseUrl);
    final model = await storage.read(key: _keyAiModel);

    if (apiKey == null) return null;
    return AiConfig(
      apiKey: apiKey,
      baseUrl: baseUrl ?? 'https://api.openai.com/v1',
      model: model ?? 'gpt-4o-mini',
    );
  } catch (e) {
    debugPrint('ai: readConfig error: $e');
    return null;
  }
});

/// Whether AI is configured.
///
/// Awaiting the config future is what makes "still loading" distinguishable
/// from "no key": reading `.value` here reported an unconfigured assistant for
/// as long as secure storage took to answer.
final isAiConfiguredProvider = FutureProvider<bool>((ref) async {
  final config = await ref.watch(aiConfigProvider.future);
  return config != null;
});

/// Save AI configuration.
final saveAiConfigProvider =
    Provider<
      Future<void> Function({
        required String apiKey,
        required String baseUrl,
        required String model,
      })
    >((ref) {
      return ({required apiKey, required baseUrl, required model}) async {
        try {
          const storage = FlutterSecureStorage();
          await storage.write(key: _keyAiApiKey, value: apiKey);
          await storage.write(key: _keyAiBaseUrl, value: baseUrl);
          await storage.write(key: _keyAiModel, value: model);
        } catch (e) {
          debugPrint('ai: saveConfig error: $e');
          ref.invalidate(aiConfigProvider);
          rethrow;
        }
        ref.invalidate(aiConfigProvider);
      };
    });

/// Delete AI configuration.
final deleteAiConfigProvider = Provider<Future<void> Function()>((ref) {
  return () async {
    try {
      const storage = FlutterSecureStorage();
      await storage.delete(key: _keyAiApiKey);
      await storage.delete(key: _keyAiBaseUrl);
      await storage.delete(key: _keyAiModel);
    } catch (e) {
      debugPrint('ai: deleteConfig error: $e');
      ref.invalidate(aiConfigProvider);
      rethrow;
    }
    ref.invalidate(aiConfigProvider);
  };
});

/// Call AI API with a prompt, returns the response text.
Future<String> callAiApi({
  required AiConfig config,
  required String systemPrompt,
  required String userPrompt,
  CancelToken? cancelToken,
}) async {
  final dio = Dio();
  final response = await dio.post<void>(
    '${config.baseUrl}/chat/completions',
    options: Options(
      headers: {
        'Authorization': 'Bearer ${config.apiKey}',
        'Content-Type': 'application/json',
      },
    ),
    data: jsonEncode({
      'model': config.model,
      'messages': [
        {'role': 'system', 'content': systemPrompt},
        {'role': 'user', 'content': userPrompt},
      ],
      'temperature': 0.3,
    }),
    cancelToken: cancelToken,
  );

  final data = response.data as Map<String, dynamic>;
  final choices = data['choices'] as List;
  if (choices.isEmpty) throw Exception('No response from AI');
  final message = choices[0]['message'] as Map<String, dynamic>;
  return message['content'] as String;
}

/// Parse natural language into structured event/todo data.
Future<Map<String, dynamic>> parseNaturalLanguage({
  required AiConfig config,
  required String input,
  required String type, // 'event' or 'todo'
}) async {
  final systemPrompt = buildParseSystemPrompt(
    type: type,
    appLanguage: languageNameFor(await resolveAppLocale()),
    today: DateTime.now().toIso8601String().substring(0, 10),
  );

  final result = await callAiApi(
    config: config,
    systemPrompt: systemPrompt,
    userPrompt: input,
  );

  // Extract JSON from response (may be wrapped in markdown code block)
  final jsonMatch = RegExp(r'\{[\s\S]*\}').firstMatch(result);
  if (jsonMatch == null) throw FormatException('No JSON found in AI response');

  return jsonDecode(jsonMatch.group(0)!) as Map<String, dynamic>;
}

/// The parse call as a provider, so a test can answer it without a network.
/// The chat page is the one place that turns a parse into a write, and the
/// question worth pinning is what happens between the two.
typedef ParseNaturalLanguage =
    Future<Map<String, dynamic>> Function({
      required AiConfig config,
      required String input,
      required String type,
    });

final parseNaturalLanguageProvider = Provider<ParseNaturalLanguage>(
  (ref) => parseNaturalLanguage,
);

/// AI chat message.
class AiChatMessage {
  final String role;
  final String content;
  final bool isError;

  AiChatMessage({
    required this.role,
    required this.content,
    this.isError = false,
  });
}

/// Send a chat message to AI and get response.
final aiChatProvider =
    StateNotifierProvider<AiChatNotifier, List<AiChatMessage>>((ref) {
      return AiChatNotifier(ref);
    });

class AiChatNotifier extends StateNotifier<List<AiChatMessage>> {
  final Ref _ref;
  CancelToken? _cancelToken;

  AiChatNotifier(this._ref) : super([]);

  @override
  void dispose() {
    _cancelToken?.cancel();
    super.dispose();
  }

  Future<void> sendMessage(String message) async {
    final config = _ref.read(aiConfigProvider).value;
    if (config == null) return;

    // Cancel previous request
    _cancelToken?.cancel();
    _cancelToken = CancelToken();

    state = [...state, AiChatMessage(role: 'user', content: message)];
    state = [...state, AiChatMessage(role: 'assistant', content: '...')];

    try {
      final systemPrompt = buildChatSystemPrompt(
        languageNameFor(await resolveAppLocale()),
      );
      final response = await callAiApi(
        config: config,
        systemPrompt: systemPrompt,
        userPrompt: message,
        cancelToken: _cancelToken,
      );
      _replacePlaceholder(AiChatMessage(role: 'assistant', content: response));
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) return;
      debugPrint('ai: chat request failed: $e');
      _failPlaceholder();
    } catch (e) {
      debugPrint('ai: chat error: $e');
      _failPlaceholder();
    }
  }

  /// Retry the request behind the trailing error bubble by re-sending the last
  /// user message. The raw exception never reaches the transcript; the error
  /// marker is localized by the page that renders it.
  Future<void> retry() async {
    if (state.isEmpty) return;
    var history = state;
    if (history.last.isError) {
      history = history.sublist(0, history.length - 1);
    }
    if (history.isEmpty || history.last.role != 'user') return;
    final message = history.last.content;
    state = history.sublist(0, history.length - 1);
    await sendMessage(message);
  }

  void _replacePlaceholder(AiChatMessage message) {
    if (!mounted || state.isEmpty) return;
    state = [...state.sublist(0, state.length - 1), message];
  }

  void _failPlaceholder() {
    if (!mounted || state.isEmpty) return;
    state = [
      ...state.sublist(0, state.length - 1),
      AiChatMessage(role: 'assistant', content: '', isError: true),
    ];
  }

  void clear() => state = [];
}

/// 解析器的系统提示词。抽成纯函数，才能断言"语言约束真的进了 prompt"——
/// 出口清单 #7 的验收点就在这里，否则只是"接了线"而不是"证明接了线"。
///
/// 注意 summary 是**用户自己的话**，不能按 App 语言翻译；约束只作用于模型
/// 自己产出的文本（比如它补的 description）。
String buildParseSystemPrompt({
  required String type,
  required String appLanguage,
  required String today,
}) {
  return '''You are a calendar and todo parser. Parse the user's natural language input into structured data.
The user's app language is $appLanguage. Keep "summary" in the language the user wrote in - do not translate it. Any text you generate yourself (for example a "description" the user did not dictate) must be in $appLanguage.
Return ONLY valid JSON with these fields:
${type == 'event' ? '''{
  "summary": "event title",
  "start": "2026-05-01T10:00:00",
  "end": "2026-05-01T11:00:00",
  "description": "optional description",
  "location": "optional location",
  "is_all_day": false,
  "calendar": "optional calendar name the user named"
}''' : '''{
  "summary": "todo title",
  "due_date": "2026-05-15",
  "due_has_time": false,
  "priority": 0,
  "description": "optional description",
  "calendar": "optional calendar name the user named"
}'''}

Use today's date as reference: $today.
Set "due_has_time" to true only when the user named a time of day; a date alone leaves it false.
Leave "calendar" out unless the user named one — the app then uses the Default Calendar.
If a date/time is ambiguous, make a reasonable guess. Priority: 1=high, 5=medium, 9=low, 0=none.''';
}

/// 对话系统提示词。
///
/// 「跟用户同语言」是启发式——App 切成英文而用户中文提问时它会照旧回中文；
/// 按 standards/LOCALIZATION.md L-12 改成对目标语言的硬约束。
String buildChatSystemPrompt(String appLanguage) =>
    'You are a helpful calendar and todo assistant. '
    'Help the user manage their schedule. Be concise. '
    'Respond strictly in $appLanguage.';
