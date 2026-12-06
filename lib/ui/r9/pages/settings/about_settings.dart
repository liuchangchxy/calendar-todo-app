import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/utils/version_compare.dart';
import '../../primitives.dart';
import '../../tokens.dart';
import 'settings_common.dart';

const _repo = 'liuchangchxy/dayspark';
const _repoUrl = 'https://github.com/liuchangchxy/dayspark';
const _issuesUrl = 'https://github.com/liuchangchxy/dayspark/issues';

/// Settings · 关于. Version, update check, repository links, feedback and the
/// Flutter licence list — the capabilities the previous About page shipped.
class R9AboutSettings extends StatefulWidget {
  const R9AboutSettings({super.key});

  @override
  State<R9AboutSettings> createState() => _R9AboutSettingsState();
}

class _R9AboutSettingsState extends State<R9AboutSettings> {
  String _version = '';
  String _build = '';
  bool _versionFailed = false;

  bool _checking = false;
  bool _noReleases = false;
  String? _error;
  String? _latestTag;
  String? _latestUrl;
  bool _hasUpdate = false;

  @override
  void initState() {
    super.initState();
    _loadVersion();
  }

  Future<void> _loadVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (!mounted) return;
      setState(() {
        _version = info.version;
        _build = info.buildNumber;
      });
    } catch (error) {
      debugPrint('settings: package info unavailable: $error');
      if (mounted) setState(() => _versionFailed = true);
    }
  }

  Future<void> _checkUpdate() async {
    final s = context.r9s;
    setState(() {
      _checking = true;
      _error = null;
      _noReleases = false;
      _latestTag = null;
      _latestUrl = null;
      _hasUpdate = false;
    });
    try {
      final dio = Dio()..options.connectTimeout = const Duration(seconds: 10);
      final response = await dio.get<List<dynamic>>(
        'https://api.github.com/repos/$_repo/releases?per_page=1',
        options: Options(
          headers: {
            'Accept': 'application/vnd.github+json',
            'User-Agent': 'DaySpark/$_version',
          },
        ),
      );
      if (!mounted) return;
      final releases = response.data ?? const [];
      if (releases.isEmpty) {
        setState(() {
          _noReleases = true;
          _checking = false;
        });
        return;
      }
      final release = releases.first as Map<String, dynamic>;
      final tag = (release['tag_name'] as String?) ?? '';
      final latest = tag.replaceFirst(RegExp(r'^v'), '');
      setState(() {
        _latestTag = tag;
        _latestUrl = release['html_url'] as String?;
        _hasUpdate = compareAppVersions(latest, _version) > 0;
        _checking = false;
      });
    } on DioException catch (error) {
      debugPrint('settings: update check failed: $error');
      if (!mounted) return;
      setState(() {
        _error = error.response?.statusCode == 403
            ? s.rateLimited
            : s.updateCheckFailed;
        _checking = false;
      });
    } catch (error) {
      debugPrint('settings: update check failed: $error');
      if (!mounted) return;
      setState(() {
        _error = s.updateCheckFailed;
        _checking = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.r9s;
    final ds = context.r9;
    final versionLabel = _versionFailed
        ? s.versionUnavailable
        : 'v$_version${_build.isEmpty ? '' : ' ($_build)'}';

    return R9SettingsScroll(
      children: [
        R9SettingsHeader(title: s.aboutTitle, intro: s.aboutIntro),
        Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: ds.ink,
                  borderRadius: BorderRadius.circular(R9Size.r5),
                ),
                alignment: Alignment.center,
                child: Text(
                  'D',
                  style: R9Type.sectionTitle.copyWith(
                    fontSize: 21,
                    color: ds.bg,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'DaySpark',
                      style: R9Type.blockTitle.copyWith(
                        fontSize: 14,
                        color: ds.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      versionLabel,
                      style: R9Type.meta.copyWith(color: ds.muted),
                    ),
                  ],
                ),
              ),
              R9Button(
                label: _checking ? s.checkingUpdate : s.checkUpdate,
                small: true,
                onPressed: _checking ? null : _checkUpdate,
              ),
            ],
          ),
        ),
        if (_error != null)
          R9SettingsNote(_error!, tone: R9SettingsNoteTone.danger),
        if (_noReleases) R9SettingsNote(s.noReleases),
        if (_latestTag != null) ...[
          if (_hasUpdate)
            R9SettingsNote(
              s.updateAvailable(_latestTag!),
              tone: R9SettingsNoteTone.success,
            )
          else
            R9SettingsNote(s.upToDate, tone: R9SettingsNoteTone.success),
          if (_hasUpdate && _latestUrl != null)
            Align(
              alignment: Alignment.centerLeft,
              child: R9Button(
                label: s.openReleasePage,
                small: true,
                onPressed: () => _openUrl(_latestUrl!),
              ),
            ),
        ],
        R9SectionHead(label: s.linksSection),
        R9SettingsCard(
          children: [
            _LinkRow(
              label: s.github,
              value: _repoUrl,
              onOpen: () => _openUrl(_repoUrl),
              onCopy: () => _copy(_repoUrl),
            ),
            _LinkRow(
              label: s.feedback,
              value: _issuesUrl,
              divider: false,
              onOpen: () => _showFeedback(),
              onCopy: () => _copy(_issuesUrl),
            ),
          ],
        ),
        R9SectionHead(label: s.licensesSection),
        R9SettingsNote(s.licensesNote),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: R9Button(
            label: s.viewLicenses,
            small: true,
            onPressed: () => showLicensePage(
              context: context,
              applicationName: 'DaySpark',
              applicationVersion: _version,
            ),
          ),
        ),
        R9SettingsNote(s.specNote),
        R9SettingsNote(s.updateNote),
      ],
    );
  }

  Future<void> _openUrl(String url) async {
    final s = context.r9s;
    try {
      final uri = Uri.parse(url);
      final launched =
          await canLaunchUrl(uri) &&
          await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched && mounted) r9Toast(context, s.couldNotOpenLink);
    } catch (error) {
      debugPrint('settings: open url failed: $error');
      if (mounted) r9Toast(context, s.couldNotOpenLink);
    }
  }

  Future<void> _copy(String value) async {
    final s = context.r9s;
    try {
      await Clipboard.setData(ClipboardData(text: value));
      if (mounted) r9Toast(context, s.linkCopied);
    } catch (error) {
      debugPrint('settings: copy failed: $error');
      if (mounted) r9Toast(context, s.copyFailed);
    }
  }

  void _showFeedback() {
    showR9SettingsSheet<void>(
      context,
      title: context.r9s.feedbackTitle,
      children: const [_FeedbackEditor()],
    );
  }
}

class _LinkRow extends StatelessWidget {
  const _LinkRow({
    required this.label,
    required this.value,
    required this.onOpen,
    required this.onCopy,
    this.divider = true,
  });

  final String label;
  final String value;
  final VoidCallback onOpen;
  final VoidCallback onCopy;
  final bool divider;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    final s = context.r9s;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 6, 8),
      decoration: BoxDecoration(
        border: divider ? Border(bottom: BorderSide(color: ds.lineSoft)) : null,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: R9Type.fieldValue.copyWith(
                    fontSize: 13,
                    color: ds.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: R9Type.micro.copyWith(color: ds.muted),
                ),
              ],
            ),
          ),
          R9Button(label: s.copyLink, small: true, onPressed: onCopy),
          const SizedBox(width: 6),
          R9IconButton(
            icon: Icons.open_in_new,
            iconSize: 15,
            tooltip: s.openInBrowser,
            onPressed: onOpen,
          ),
        ],
      ),
    );
  }
}

class _FeedbackEditor extends StatefulWidget {
  const _FeedbackEditor();

  @override
  State<_FeedbackEditor> createState() => _FeedbackEditorState();
}

class _FeedbackEditorState extends State<_FeedbackEditor> {
  final _controller = TextEditingController();
  bool _copied = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _changed(String _) {
    if (_copied) setState(() => _copied = false);
  }

  Future<void> _copy() async {
    final s = context.r9s;
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    setState(() => _copied = true);
    r9Toast(context, s.feedbackCopied);
  }

  Future<void> _openIssue() async {
    final s = context.r9s;
    final text = _controller.text.trim();
    final body = text.isEmpty ? '' : Uri.encodeComponent(text);
    final uri = Uri.parse('$_issuesUrl/new?body=$body');
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) r9Toast(context, s.couldNotOpenLink);
    } catch (error) {
      debugPrint('settings: open feedback issue failed: $error');
      if (mounted) r9Toast(context, s.couldNotOpenLink);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.r9s;
    final ds = context.r9;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _controller,
          minLines: 6,
          maxLines: 8,
          onChanged: _changed,
          style: R9Type.body.copyWith(color: ds.ink),
          decoration: InputDecoration(
            hintText: s.feedbackHint,
            hintStyle: R9Type.body.copyWith(color: ds.faint),
            filled: true,
            fillColor: ds.surface,
            contentPadding: const EdgeInsets.all(12),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(R9Size.r3),
              borderSide: BorderSide(color: ds.line),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(R9Size.r3),
              borderSide: BorderSide(color: ds.primary),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: R9Button(
                label: _copied ? s.feedbackCopied : s.copyFeedback,
                onPressed: _controller.text.trim().isEmpty ? null : _copy,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: R9Button(
                label: s.submitOnGithub,
                variant: R9ButtonVariant.primary,
                onPressed: _openIssue,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
