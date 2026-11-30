import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Abre la hoja de búsqueda por voz y regresa lo que dijo el usuario
/// (o null si la cerró sin decir nada).
Future<String?> showVoiceSearch(BuildContext context) {
  return showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    builder: (_) => const _VoiceSearchSheet(),
  );
}

enum _VoiceState { starting, listening, noMatch, error }

class _VoiceSearchSheet extends StatefulWidget {
  const _VoiceSearchSheet();

  @override
  State<_VoiceSearchSheet> createState() => _VoiceSearchSheetState();
}

class _VoiceSearchSheetState extends State<_VoiceSearchSheet> {
  final _speech = SpeechToText();
  _VoiceState _state = _VoiceState.starting;
  String _words = '';
  String _errorText = '';
  double _level = 0; // volumen de la voz, mueve el anillo del micrófono
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    setState(() {
      _state = _VoiceState.starting;
      _words = '';
      _level = 0;
    });

    // Pide permiso de micrófono la primera vez
    final available = await _speech.initialize(
      onError: _onError,
      onStatus: _onStatus,
    );
    if (!mounted) return;
    if (!available) {
      _showError(
        'No se pudo usar el micrófono. Revisa que la app tenga permiso '
        'de micrófono en los ajustes del teléfono.',
      );
      return;
    }

    await _speech.listen(
      onResult: _onResult,
      onSoundLevelChange: (level) {
        if (mounted) setState(() => _level = level);
      },
      listenOptions: SpeechListenOptions(
        localeId: await _spanishLocale(),
        partialResults: true,
        cancelOnError: true,
        listenMode: ListenMode.search,
        listenFor: const Duration(seconds: 15),
        pauseFor: const Duration(seconds: 3),
      ),
    );
    // Solo si no hubo un error mientras arrancaba
    if (mounted && _state == _VoiceState.starting) {
      setState(() => _state = _VoiceState.listening);
    }
  }

  // Español de México si el teléfono lo tiene; si no, cualquier español
  Future<String?> _spanishLocale() async {
    final locales = await _speech.locales();
    String? fallback;
    for (final l in locales) {
      final id = l.localeId.replaceAll('-', '_').toLowerCase();
      if (id == 'es_mx') return l.localeId;
      if (id.startsWith('es')) fallback ??= l.localeId;
    }
    return fallback;
  }

  void _onResult(SpeechRecognitionResult result) {
    if (!mounted) return;
    setState(() => _words = result.recognizedWords);
    if (result.finalResult && _words.trim().isNotEmpty) _finish();
  }

  void _onStatus(String status) {
    if (status != SpeechToText.doneStatus || !mounted) return;
    if (_words.trim().isNotEmpty) {
      _finish(); // por si el resultado final no llegó marcado como final
    } else if (_state == _VoiceState.listening) {
      setState(() => _state = _VoiceState.noMatch); // no reconoció nada
    }
  }

  void _onError(SpeechRecognitionError error) {
    if (!mounted) return;
    final msg = error.errorMsg;
    if (msg.contains('permission')) {
      _showError(
        'La app no tiene permiso para usar el micrófono. '
        'Actívalo en Ajustes > Apps > Permisos.',
      );
    } else if (msg.contains('network')) {
      _showError('Se necesita internet para reconocer la voz.');
    } else {
      // error_no_match, error_speech_timeout, etc.
      setState(() => _state = _VoiceState.noMatch);
    }
  }

  void _showError(String text) {
    setState(() {
      _state = _VoiceState.error;
      _errorText = text;
    });
  }

  // Muestra un instante lo que se entendió y cierra con el texto limpio
  Future<void> _finish() async {
    if (_closing) return;
    _closing = true;
    await _speech.stop();
    await Future.delayed(const Duration(milliseconds: 450));
    if (!mounted) return;
    final text = _words.trim().replaceAll(RegExp(r'[.,;:¿?¡!]+$'), '');
    Navigator.pop(context, text);
  }

  @override
  void dispose() {
    _speech.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final listening = _state == _VoiceState.listening;
    final failed = _state == _VoiceState.noMatch || _state == _VoiceState.error;

    final (String title, String subtitle) = switch (_state) {
      _VoiceState.starting => ('Preparando micrófono…', ' '),
      _VoiceState.listening => (
        'Te escucho',
        'Di el nombre de un producto, por ejemplo "atún"',
      ),
      _VoiceState.noMatch => (
        'No te entendí',
        'Habla cerca del teléfono e inténtalo otra vez',
      ),
      _VoiceState.error => ('Micrófono no disponible', _errorText),
    };

    // El anillo crece con el volumen de la voz (nivel aprox. de -2 a 10)
    final ring = listening ? 1 + (_level.clamp(0, 10) / 10) * 0.45 : 1.0;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 28),
            SizedBox(
              height: 140,
              child: Center(
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    AnimatedScale(
                      scale: ring,
                      duration: const Duration(milliseconds: 120),
                      child: Container(
                        width: 104,
                        height: 104,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: (failed ? scheme.error : scheme.primary)
                              .withValues(alpha: 0.16),
                        ),
                      ),
                    ),
                    Material(
                      shape: const CircleBorder(),
                      color: failed ? scheme.errorContainer : scheme.primary,
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        // Tocar el micrófono: detener o volver a intentar
                        onTap: listening
                            ? (_words.trim().isEmpty ? _speech.stop : _finish)
                            : (failed ? _start : null),
                        child: SizedBox(
                          width: 80,
                          height: 80,
                          child: Icon(
                            failed ? Icons.mic_off_rounded : Icons.mic_rounded,
                            size: 38,
                            color: failed
                                ? scheme.onErrorContainer
                                : scheme.onPrimary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Texto reconocido en vivo
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 150),
              child: Text(
                _words.isEmpty ? ' ' : '"$_words"',
                key: ValueKey(_words),
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: scheme.primary,
                ),
              ),
            ),
            const SizedBox(height: 20),
            if (failed)
              FilledButton.icon(
                onPressed: _start,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Intentar de nuevo'),
              )
            else
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancelar'),
              ),
          ],
        ),
      ),
    );
  }
}
