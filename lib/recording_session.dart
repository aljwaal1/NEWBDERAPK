import 'dart:async';
import 'dart:io';

enum RecordingPhase { idle, starting, recording, saving, cancelling }

/// One local microphone session. The public clip is replaced only after the
/// native recorder confirms a real result; failed takes remain disposable.
class RecordingSession {
  RecordingSession(this._call, {this.onChanged});

  final Future<bool> Function(String method, String? path) _call;
  final void Function(RecordingPhase phase)? onChanged;
  var phase = RecordingPhase.idle;
  String? itemId;
  int _generation = 0;
  File? _destination;
  File? _pending;

  void _change(RecordingPhase value) {
    phase = value;
    onChanged?.call(value);
  }

  Future<bool> begin(
    String id,
    FutureOr<File> Function() destination, {
    Future<void> Function()? prepare,
  }) async {
    if (phase != RecordingPhase.idle) return false;
    final generation = ++_generation;
    itemId = id;
    _change(RecordingPhase.starting);
    try {
      if (!await _call('ensurePermission', null) || generation != _generation)
        return false;
      await prepare?.call();
      if (generation != _generation) return false;
      final target = await destination();
      if (generation != _generation) return false;
      _destination = target;
      _pending = File('${target.path}.pending');
      await _discard(_pending);
      if (generation != _generation) return false;
      final success = await _call('start', _pending!.path);
      if (!success || generation != _generation) return false;
      _change(RecordingPhase.recording);
      return true;
    } finally {
      if (generation == _generation && phase == RecordingPhase.starting) {
        await _discard(_pending);
        if (generation == _generation) _clear();
      }
    }
  }

  Future<bool> finish(String id) async {
    if (phase != RecordingPhase.recording || itemId != id) return false;
    final generation = _generation;
    final pending = _pending!;
    final destination = _destination!;
    _change(RecordingPhase.saving);
    try {
      if (!await _call('stop', null) || generation != _generation) return false;
      if (!await pending.exists() ||
          await pending.length() == 0 ||
          generation != _generation) return false;
      // The generation check and same-directory promotion must not yield to
      // a cancellation between validation and the final rename.
      pending.renameSync(destination.path);
      return true;
    } finally {
      if (generation == _generation) {
        await _discard(_pending);
        if (generation == _generation) _clear();
      }
    }
  }

  Future<void> cancel() async {
    if (phase == RecordingPhase.idle || phase == RecordingPhase.cancelling)
      return;
    ++_generation;
    final pending = _pending;
    _change(RecordingPhase.cancelling);
    try {
      try {
        await _call('cancel', null);
      } catch (_) {
        // A detached platform channel has no remaining visible session.
      }
      await _discard(pending);
    } finally {
      _clear();
    }
  }

  void _clear() {
    itemId = null;
    _destination = null;
    _pending = null;
    _change(RecordingPhase.idle);
  }

  static Future<void> _discard(File? file) async {
    if (file == null) return;
    try {
      if (await file.exists()) await file.delete();
    } on FileSystemException {
      // Never replace or delete a previously saved recording on cleanup.
    }
  }
}
