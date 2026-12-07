import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:music_wave_player/providers/music_audio_handler_provider.dart';
import 'package:music_wave_player/providers/playback_notifier.dart';
import 'package:music_wave_player/providers/queue_notifier.dart';
import 'package:music_wave_player/services/diag_log.dart';

part 'timer_notifier.g.dart';

enum SleepTimerMode { duration, endOfTrack, endOfQueue }

/// O que o audio handler deve fazer quando uma faixa termina com o
/// temporizador ativo.
enum TimerFinishAction {
  /// Temporizador não disparou: segue o fluxo normal da fila.
  none,

  /// Avança para a próxima faixa e deixa pausada.
  advancePaused,

  /// Reinicia a mesma faixa e deixa pausada (repetir faixa ligado).
  restartPaused,

  /// Fim da fila sem repetir: limpa a fila.
  clearQueue,
}

/// Estado imutável do temporizador de sono.
class TimerState {
  final bool isActive;
  final SleepTimerMode? mode;
  final int remainingSeconds;

  const TimerState({
    this.isActive = false,
    this.mode,
    this.remainingSeconds = 0,
  });

  String get remainingLabel {
    if (!isActive) return '';
    if (mode == SleepTimerMode.endOfTrack) return 'Fim da música';
    if (mode == SleepTimerMode.endOfQueue) return 'Fim da fila';
    final h = remainingSeconds ~/ 3600;
    final m = (remainingSeconds % 3600) ~/ 60;
    final s = remainingSeconds % 60;
    if (h > 0) return '${h}h ${m.toString().padLeft(2, '0')}min';
    if (m > 0) return '${m}min ${s.toString().padLeft(2, '0')}s';
    return '${s}s';
  }
}

/// Gerencia o temporizador de sono: por duração, fim da música atual ou
/// fim da fila. Substitui o antigo [SleepTimerService] — depende de
/// [QueueNotifier] para saber se a faixa atual é a última da fila, e de
/// [musicAudioHandlerProvider] para pausar quando o timer dispara.
@Riverpod(keepAlive: true)
class TimerNotifier extends _$TimerNotifier {
  Timer? _ticker;

  // DIAGNÓSTICO TEMPORÁRIO — compara o tempo real decorrido com o pedido,
  // pra flagrar o timer do Dart atrasado se o Android suspender o app.
  DateTime? _startedAt;
  int _requestedSeconds = 0;

  @override
  TimerState build() {
    ref.onDispose(() => _ticker?.cancel());
    return const TimerState();
  }

  /// Inicia temporizador por duração em segundos.
  void startDuration(int seconds) {
    _cancelTicker();
    _startedAt = DateTime.now();
    _requestedSeconds = seconds;
    DiagLog.player('timer: iniciado por duração (${seconds}s)');
    state = TimerState(
      isActive: true,
      mode: SleepTimerMode.duration,
      remainingSeconds: seconds,
    );
    _ticker = Timer.periodic(const Duration(seconds: 1), _onTick);
  }

  /// Pausa ao fim da música atual.
  void startEndOfTrack() {
    _cancelTicker();
    DiagLog.player('timer: iniciado — fim da música');
    state = const TimerState(isActive: true, mode: SleepTimerMode.endOfTrack);
  }

  /// Pausa ao fim da fila.
  void startEndOfQueue() {
    _cancelTicker();
    DiagLog.player('timer: iniciado — fim da fila');
    state = const TimerState(isActive: true, mode: SleepTimerMode.endOfQueue);
  }

  /// Cancela o temporizador ativo.
  void cancel() {
    DiagLog.player(
      'timer: cancelado (ativo=${state.isActive}, modo=${state.mode}, '
      'restante=${state.remainingSeconds}s)',
    );
    _cancelTicker();
    state = const TimerState();
  }

  /// Chamado pelo audio handler quando uma faixa termina. Retorna a ação
  /// que o handler deve executar (ver [TimerFinishAction]).
  TimerFinishAction onTrackFinished() {
    if (!state.isActive) return TimerFinishAction.none;

    final repeatMode =
        ref.read(playbackNotifierProvider).valueOrNull?.repeatMode ?? 'Off';

    if (state.mode == SleepTimerMode.endOfTrack) {
      DiagLog.player(
        'timer: fim da música atingido (repeat=$repeatMode) — manda pausar',
      );
      _cancelTicker();
      state = const TimerState();
      return repeatMode == 'One'
          ? TimerFinishAction.restartPaused
          : TimerFinishAction.advancePaused;
    }

    if (state.mode == SleepTimerMode.endOfQueue) {
      final queueState = ref.read(queueNotifierProvider);
      final isLast =
          queueState.currentQueueIndex >= queueState.playbackQueue.length - 1;
      DiagLog.player(
        'timer: fim da fila — última faixa=$isLast, repeat=$repeatMode',
      );
      if (!isLast) return TimerFinishAction.none;

      _cancelTicker();
      state = const TimerState();
      // Com repetir fila, a fila recomeça; sem ele, é limpa de vez.
      return repeatMode == 'All'
          ? TimerFinishAction.advancePaused
          : TimerFinishAction.clearQueue;
    }

    return TimerFinishAction.none;
  }

  void _onTick(Timer _) {
    if (state.remainingSeconds <= 1) {
      final real = _startedAt == null
          ? null
          : DateTime.now().difference(_startedAt!).inSeconds;
      DiagLog.player(
        'timer: disparou (pedido=${_requestedSeconds}s, decorridoReal=${real}s)',
      );
      _cancelTicker();
      state = const TimerState();
      // Pausa, volta a faixa pra 0:00 e descarta um avanço automático que
      // esteja acontecendo no mesmo instante (ver pauseForSleepTimer).
      ref.read(musicAudioHandlerProvider).pauseForSleepTimer();
      return;
    }
    // Batimento a cada 30 min: mostra se o timer do Dart continua andando.
    if (state.remainingSeconds % 1800 == 0) {
      DiagLog.player('timer: restante=${state.remainingSeconds}s');
    }
    state = TimerState(
      isActive: true,
      mode: state.mode,
      remainingSeconds: state.remainingSeconds - 1,
    );
  }

  void _cancelTicker() {
    _ticker?.cancel();
    _ticker = null;
  }
}
