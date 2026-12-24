import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:markdown_code_blocks/markdown_code_blocks.dart';

/// Streams a canned reply word by word, the way a language model would.
///
/// Nothing is sent anywhere: replace [_cannedReply] with your own stream.
class ChatDemoView extends StatefulWidget {
  /// Creates a [ChatDemoView].
  const ChatDemoView({super.key, required this.config});

  /// How the code blocks look.
  final CodeBlockConfig config;

  @override
  State<ChatDemoView> createState() => _ChatDemoViewState();
}

class _ChatDemoViewState extends State<ChatDemoView> {
  final ScrollController _scroll = ScrollController();
  StreamSubscription<String>? _subscription;
  String _reply = '';

  @override
  void initState() {
    super.initState();
    _start();
  }

  void _start() {
    unawaited(_subscription?.cancel());
    setState(() => _reply = '');
    _subscription = _cannedReply().listen((token) {
      setState(() => _reply += token);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) {
          _scroll.jumpTo(_scroll.position.maxScrollExtent);
        }
      });
    }, onDone: () => setState(() => _subscription = null));
  }

  @override
  void dispose() {
    unawaited(_subscription?.cancel());
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ListView(
      controller: _scroll,
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        Align(
          alignment: Alignment.centerRight,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: colors.primaryContainer,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Text(
                'How do I debounce a search field?',
                style: TextStyle(color: colors.onPrimaryContainer),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        MarkdownBody(
          key: ValueKey<CodeBlockConfig>(widget.config),
          data: _reply,
          styleSheet: MarkdownStyleSheet(
            codeblockDecoration: const BoxDecoration(),
          ),
          builders: MarkdownCodeBlocks.builders(widget.config),
        ),
        const SizedBox(height: 12),
        if (_subscription == null)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: _start,
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Replay (simulated reply)'),
            ),
          ),
      ],
    );
  }
}

Stream<String> _cannedReply() async* {
  for (final token in _reply.split(RegExp('(?<=[ \n])'))) {
    await Future<void>.delayed(const Duration(milliseconds: 35));
    yield token;
  }
}

const String _reply = r'''
Keep a `Timer` and restart it on every keystroke, so the search only runs once typing pauses:

```dart {8-9} title="search_field.dart"
class _SearchFieldState extends State<SearchField> {
  Timer? _debounce;

  void _onChanged(String query) {
    // Each keystroke cancels the previous timer.
    _debounce?.cancel();

    _debounce = Timer(const Duration(milliseconds: 300), () {
      widget.onSearch(query);
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(onChanged: _onChanged);
  }
}
```

Cancelling in `dispose` matters: otherwise the timer can fire after the widget is gone.
''';
