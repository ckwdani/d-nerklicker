import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'save_store.dart';

/// Blocking onboarding content; the caller owns persistence and dismissal.
class PlayerNamePrompt extends StatefulWidget {
  const PlayerNamePrompt({super.key, required this.onSubmitted});

  final ValueChanged<String> onSubmitted;

  @override
  State<PlayerNamePrompt> createState() => _PlayerNamePromptState();
}

class _PlayerNamePromptState extends State<PlayerNamePrompt> {
  static const _blue = Color(0xff123b80);
  static const _red = Color(0xffb71614);
  final _controller = TextEditingController();
  bool _showError = false;

  bool get _hasName =>
      SaveData.normalizePlayerName(_controller.text).isNotEmpty;

  void _submit() {
    final name = SaveData.normalizePlayerName(_controller.text);
    if (name.isEmpty) {
      setState(() => _showError = true);
      return;
    }
    widget.onSubmitted(name);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0xc918130f),
    child: AnimatedPadding(
      duration: const Duration(milliseconds: 180),
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xff6c6255),
                      Color(0xfff2ede2),
                      Color(0xff827e76),
                      Color(0xffddd7cd),
                    ],
                    stops: [0, .32, .65, 1],
                  ),
                  border: Border.all(color: const Color(0xff42392e), width: 2),
                  borderRadius: BorderRadius.circular(9),
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black54,
                      blurRadius: 28,
                      offset: Offset(0, 12),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(7),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0xffffe775),
                          Color(0xffffc400),
                          Color(0xffd89708),
                        ],
                      ),
                      border: Border.all(color: const Color(0xff826214)),
                      borderRadius: BorderRadius.circular(3),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(22, 26, 22, 24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            'DEIN NAME.\nDEIN LADEN.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 35,
                              height: 1,
                              fontWeight: FontWeight.w900,
                              color: _red,
                              letterSpacing: -.8,
                            ),
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            'Dönerimbiss',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: _blue,
                              fontSize: 28,
                              fontWeight: FontWeight.w900,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 20),
                            child: Divider(
                              color: _red,
                              thickness: 4,
                              height: 4,
                            ),
                          ),
                          TextField(
                            controller: _controller,
                            autofocus: true,
                            maxLength: SaveData.maxPlayerNameLength,
                            maxLengthEnforcement: MaxLengthEnforcement.enforced,
                            textCapitalization: TextCapitalization.words,
                            textInputAction: TextInputAction.done,
                            style: const TextStyle(
                              color: Color(0xff201b16),
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                            ),
                            decoration: InputDecoration(
                              labelText: 'Wie heißt der Chef?',
                              helperText: 'Max. 12 Zeichen',
                              errorText: _showError
                                  ? 'Bitte gib deinen Namen ein.'
                                  : null,
                              filled: true,
                              fillColor: const Color(0xfffff8df),
                              labelStyle: const TextStyle(color: _blue),
                              helperStyle: const TextStyle(
                                color: Color(0xff332716),
                              ),
                              counterStyle: const TextStyle(
                                color: Color(0xff332716),
                              ),
                              errorStyle: const TextStyle(
                                color: Color(0xff730b09),
                              ),
                              border: const OutlineInputBorder(),
                              focusedBorder: const OutlineInputBorder(
                                borderSide: BorderSide(color: _blue, width: 2),
                              ),
                            ),
                            onChanged: (_) =>
                                setState(() => _showError = false),
                            onSubmitted: (_) => _submit(),
                          ),
                          const SizedBox(height: 18),
                          ElevatedButton(
                            onPressed: _hasName ? _submit : null,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _blue,
                              foregroundColor: Colors.white,
                              disabledBackgroundColor: const Color(0xffd6b85e),
                              disabledForegroundColor: const Color(0xff65532f),
                              minimumSize: const Size(0, 52),
                              elevation: 3,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(5),
                              ),
                              textStyle: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            child: const Text('Laden eröffnen'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
