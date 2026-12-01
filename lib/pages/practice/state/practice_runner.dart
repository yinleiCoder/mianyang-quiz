// 一次练习的会话状态机。
//
// **它不是 ViewModel**：由 PracticePage 自己 new 出来、随页面销毁、不进 provider、
// 不被任何其他 feature import。它只是"恰好要通知界面所以是 ChangeNotifier"的页面状态。
// 因此它不持有 BuildContext、不 import material_ui、不认识任何 Widget。
//
// 职责：
//   · 维护每一题的运行时状态（作答、判定、用时）
//   · 即时模式：本地判分抢先显示 → 异步提交 → 用服务端结果对账
//   · 批量模式：只记草稿，交卷时才逐题提交
//   · 计时与进度
//   · **认得出会话已经结束**（见 [ended]/[syncEndedState]）：服务端只接受 status = active
//     的会话，认不出来的话用户会在一个死会话里白答一整场
//
// 不负责：界面、导航、提示文案。

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:mianyang_quiz/utils/utils.dart';
import 'package:mianyang_quiz/entity/entity.dart';
import 'package:mianyang_quiz/apis/apis.dart';
import 'package:mianyang_quiz/state/state.dart';
import 'package:mianyang_quiz/pages/practice/state/question_runtime.dart';

class PracticeRunner extends ChangeNotifier {
  // 私有命名参数（`required this._repository`）是 Dart 3.13 起支持的写法
  PracticeRunner({
    required this._repository,
    required PracticeSessionSnapshot snapshot,
    required this.mode,
    bool shuffleOptions = false,
    this._reasons = const {},
    DateTime Function()? clock,
  }) : _clock = _resolveClock(clock),
       _startedAt = _resolveClock(clock)(),
       _sessionId = snapshot.sessionId,
       _ended = snapshot.isActive ? null : snapshot,
       _runtimes = buildQuestionRuntimes(snapshot, shuffleOptions: shuffleOptions) {
    // 续练时定位到第一道未作答的题；全答完则停在最后一题。
    // **用 isAnswered 而不是 isSubmitted**：批量练习的草稿没有判定，
    // 只看 isSubmitted 会把人送回第 1 题。
    final pending = _runtimes.indexWhere((r) => !r.isAnswered);
    _index = pending < 0 ? 0 : pending;
  }

  static DateTime Function() _resolveClock(DateTime Function()? clock) =>
      clock ?? DateTime.now;

  final PracticeRepository _repository;
  final PracticeMode mode;
  final String _sessionId;

  /// 逐题的推荐依据（0137）。解释性数据，缺失时不影响作答。
  ///
  /// 非 final：它**晚于会话到达**（见 [setReasons]）。等它一起再开练，等于让
  /// 一个附加请求挡在"正在准备练习…"前面——跨境网络下一次就是 0.5~1.5s。
  Map<String, PracticeReason> _reasons;

  PracticeReason? reasonFor(String questionId) => _reasons[questionId];

  /// 补上推荐依据（页面在会话到达、练习已经可答之后才取到它）。
  /// 空表没有可显示的东西，连通知都不发。
  void setReasons(Map<String, PracticeReason> reasons) {
    if (reasons.isEmpty) return;
    _reasons = reasons;
    _notify();
  }

  /// 取"现在"的方式。默认 DateTime.now；测试注入假时钟才能断言
  /// 「暂停的那段时间既不算进显示、也不算进结算」。
  final DateTime Function() _clock;

  /// 元素会被替换（每次变更都换新的不可变实例），但列表本身不重新赋值。
  final List<QuestionRuntime> _runtimes;
  int _index = 0;
  final DateTime _startedAt;

  /// 会话结束时的快照；为 null 表示还能作答。
  ///
  /// 两种来源：进页面时取回的会话本来就不是 active（首页「继续练习」卡片用的是
  /// 看板缓存，可以指到一场早就结束的练习），以及作答途中会话在别处被结束
  /// （同一账号在另一台设备上开始了新练习——服务端每人只允许一套进行中，
  /// 开新的会**静默作废**旧的）。
  ///
  /// 非空之后**一个字都不能再提交**：服务端 submit/finish 两处守卫都要求
  /// status = 'active'，再提交只会换来一句「本次练习已结束」。
  PracticeSessionSnapshot? _ended;

  /// 页面是否已经关掉。提交是异步的：用户完全可能在"检查"发出后、结果回来前
  /// 退出练习页，此时 Runner 已 dispose，再调 notifyListeners() 会在 debug 下抛
  /// 「A ChangeNotifier was used after being disposed」。判定结果仍照常写回
  /// `_runtimes`（历史要留在库里），只是不再通知界面。
  bool _disposed = false;

  void _notify() {
    if (!_disposed) super.notifyListeners();
  }

  String get sessionId => _sessionId;

  /// 会话已结束时的快照；非空即"不能再答"（界面据此换成结束态）。见 [_ended]。
  PracticeSessionSnapshot? get ended => _ended;

  int get index => _index;

  int get total => _runtimes.length;

  int get answeredCount => _runtimes.where((r) => r.isAnswered).length;

  QuestionRuntime get current => _runtimes[_index];

  /// 第 [index] 题的运行时（答题卡要读全卷状态）。越界退化为当前题，调用方不必判空。
  QuestionRuntime runtimeAt(int index) =>
      index >= 0 && index < _runtimes.length ? _runtimes[index] : current;

  /// 第 [index] 题的题目（答题卡按题型分组用）。
  PracticeItem itemAt(int index) => runtimeAt(index).item;

  /// 本次作答的开始时刻（页面打开时）。
  ///
  /// 计时器以它为起点，**不用库里会话的 started_at**：隔天点「继续练习」时，
  /// 那个时间戳会让顶部直接显示"练了 20 小时"。
  DateTime get startedAt => _startedAt;

  // ─────────────────────── 计时与暂停（单一事实来源） ───────────────────────
  //
  // **为什么暂停状态放在这里，而不是放在计时组件里**：顶栏显示的那个数字与交卷
  // 结算送上去的用时（见 [finish]）必须是同一个来源。两边各算各的，用户暂停过之后
  // 就会看到「顶栏显示 12 分钟、成绩单写 25 分钟」——而两个数字都"没错"，只是口径不同，
  // 这种不一致极难归因。所以规则只有一条：**已过时长一律读 [elapsed]**。
  //
  // 语义：暂停期间时间既不走进 [elapsed]，也不走进交卷时长。学生接个电话回来，
  // 那一场不该被判成"练了半小时"。

  /// 是否处于暂停中。
  bool _paused = false;

  /// 本次暂停的开始时刻（未暂停时为 null）。
  DateTime? _pausedAt;

  /// 历次暂停累计的时长。
  Duration _pausedTotal = Duration.zero;

  bool get isPaused => _paused;

  /// 已过时长：从 [startedAt] 起算，**扣掉全部暂停时间**。
  ///
  /// 每次现算而不是秒数自增：切后台 / 窗口最小化时定时器会被节流甚至暂停，
  /// 自增回来就少算了。暂停时停在 [_pausedAt] 那一刻，所以显示是冻住的。
  Duration get elapsed {
    final end = _pausedAt ?? _clock();
    final value = end.difference(_startedAt) - _pausedTotal;
    return value.isNegative ? Duration.zero : value;
  }

  void pause() {
    if (_paused) return;
    _paused = true;
    _pausedAt = _clock();
    _notify();
  }

  void resume() {
    final since = _pausedAt;
    if (!_paused || since == null) return;
    _pausedTotal += _clock().difference(since);
    _pausedAt = null;
    _paused = false;
    _notify();
  }

  /// 顶栏那颗按钮按一下：暂停 ↔ 继续。
  void togglePause() => _paused ? resume() : pause();

  bool get isFirst => _index == 0;

  bool get isLast => _index == _runtimes.length - 1;

  double get progress => total == 0 ? 0 : answeredCount / total;

  /// 切题时结算本题用时（毫秒）。页面在 setDraft 前调用。
  ///
  /// [elapsedMs] 必须取自 [elapsed] 的差分（或与它同源的时钟），不要另起一个
  /// `DateTime.now()` 起算——那会让"暂停了多久"在整卷用时与单题用时上加倍计入。
  void markQuestionSpent(int questionIndex, int elapsedMs) {
    _runtimes[questionIndex] =
        _runtimes[questionIndex].copyWith(durationMs: elapsedMs);
  }

  // ─────────────── 作答草稿同步（0144，跨设备续练） ───────────────
  //
  // 即时练习**不走这里**：每答一题 submit_practice_answer 已经把作答写进
  // practice_answers 了。需要草稿的是批量练习（交卷前啥都不提交）与顺序讲练
  // （0090 规定一个答案都不许提交）。
  //
  // 草稿只进 practice_sessions.draft_answers，**不进 practice_answers**，
  // 所以统计口径一个字没变：进度能同步，错题本/正确率/遗忘曲线看不见它。

  /// 还没送到服务端的草稿：question_id → {answer, is_correct, self_mastered}。
  final Map<String, Map<String, dynamic>> _pendingDrafts = {};
  Timer? _draftTimer;

  void _scheduleDraftSave(QuestionRuntime runtime) {
    if (mode == PracticeMode.instant) return;
    // 空作答发空 Map：服务端据此把这道题从草稿里删掉。
    // 发 {'answer': null} 会留下一条"答了但内容为空"的记录，续练时进度条会多算一格。
    final empty = runtime.draft == null &&
        runtime.verdict == null &&
        runtime.selfMastered == null;
    _pendingDrafts[runtime.item.questionId] = empty
        ? const <String, dynamic>{}
        : {
            'answer': runtime.draft?.toJson(),
            'is_correct': runtime.verdict,
            'self_mastered': runtime.selfMastered,
          };
    _draftTimer?.cancel();
    _draftTimer = Timer(const Duration(milliseconds: 800), _flushDrafts);
  }

  /// 把攒下的草稿推给服务端。失败就把它们放回队列，下次改动时一起重试。
  void _flushDrafts() {
    _draftTimer?.cancel();
    _draftTimer = null;
    if (_pendingDrafts.isEmpty) return;
    final batch = Map<String, Map<String, dynamic>>.of(_pendingDrafts);
    _pendingDrafts.clear();
    unawaited(
      _repository.saveProgress(sessionId: _sessionId, answers: batch).catchError(
        (Object error) {
          debugPrint('练习进度同步失败：$error');
          _pendingDrafts.addAll(batch);
        },
      ),
    );
  }

  /// 切后台 / 离开页面时立刻把节流窗口里的草稿送出去。
  /// 硬杀进程不会走 dispose，所以页面在 onPause 时也要叫一次。
  void flushDrafts() => _flushDrafts();

  void setDraft(SubmittedAnswer? answer) {
    final before = current.draft;
    _runtimes[_index] = current.copyWith(draft: answer, clearDraft: answer == null);
    _scheduleDraftSave(_runtimes[_index]);
    // 填空是**逐键**上抛的：输入框自己已经刷新，而进度、答题卡、按钮态
    // 在第一次输入后就不再变化。不通知，整道题就不会每敲一个字重建一次。
    if (isTypingOnlyEdit(before, answer)) return;
    _notify();
  }

  /// 主观题自评。root 题的掌握与否通过 p_self_mastered 传给服务端。
  void setSelfMastered(bool mastered) {
    _runtimes[_index] = current.copyWith(selfMastered: mastered, verdict: mastered);
    _scheduleDraftSave(_runtimes[_index]);
    _notify();
  }

  /// 即时模式：判定当前题。
  ///
  /// 先用本地镜像**立即**出结果（保证"选完就知道"的手感），再提交给服务端，
  /// 收到返回后用它的 is_correct **覆盖**本地结果——服务端是权威。
  /// 两者不一致说明本地镜像有 bug，会打日志（差分测试就是为了让它不发生）。
  /// [onLocalVerdict] 在**本地判定写回并通知之后、提交给服务端之前**调用：
  /// 音效与「答对后 1 秒自动跳题」不必等跨境往返（服务端结果仍会覆盖本地判定，
  /// 自动跳题的计时器触发时会再核对一次 verdict）。
  Future<SubmitResult> check({void Function(bool verdict)? onLocalVerdict}) async {
    // **下标必须在 await 之前锁定**：等待期间用户可能切走（答题卡跳转、退出练习），
    // 回来时 _index 已不是发起判定的那题 —— 那时写 _runtimes[_index] 会把判定结果
    // 落到**别的题**上，而真正作答的那题永远停在 submitting=true（按钮一直转圈）。
    final index = _index;
    final runtime = _runtimes[index];
    final answer = runtime.draft;
    if (answer == null) {
      throw StateError('未作答就调用 check');
    }

    // 主观题不由本地判分（gradeAnswer 返回 null），其结论来自自评
    final local = runtime.item.type.isSelfAssessed
        ? runtime.selfMastered
        : gradeAnswer(runtime.item.qtype, runtime.item.content.toJson(), answer.toJson());

    if (local != null) {
      _runtimes[index] = runtime.copyWith(verdict: local, submitting: true);
      _notify();
      // 音效与自动跳题从这里开始，不等下面的 RPC
      onLocalVerdict?.call(local);
    }

    // 顺序练习：**一个字节都不往服务端送**（0090）。统计全部派生自 practice_answers，
    // 不写就是干净；结论用上面那个本地镜像。local 为 null 只可能出现在"主观题答了却没自评"
    // 这种极端情况（正常路径上「我会了/没掌握」与作答是同一个动作，见 short_answer_input_view），
    // 那时退回服务端判一次——宁可让这一题进统计，也不能让学生看一句错的反馈。
    if (mode == PracticeMode.sequential && local != null) {
      _runtimes[index] = _runtimes[index].copyWith(submitting: false);
      // 判定只在本机，但草稿要同步：换台设备/关掉软件再回来时，
      // 继续讲练得知道哪几道已经过过、当时判得对不对。
      _scheduleDraftSave(_runtimes[index]);
      _notify();
      return SubmitResult(isCorrect: local, grading: 'auto');
    }

    final SubmitResult result;
    try {
      result = await _submit(runtime);
    } catch (error) {
      // 失败要把 submitting 收回来。留着它，「检查」按钮会一直转圈，
      // 用户看不出这一题还能再点一次，于是它再也交不上去。
      _runtimes[index] = _runtimes[index].copyWith(submitting: false);
      _notify();
      rethrow;
    }

    if (local != null && local != result.isCorrect) {
      debugPrint(
        '判分不一致：本地=$local 服务端=${result.isCorrect} '
        '题=${runtime.item.questionId} 题型=${runtime.item.qtype} '
        '—— 这是 utils/answer_grader.dart 的 bug，请对照数据库函数修正',
      );
    }
    // 写回发起时的那一道题，而不是"现在这"一道
    _runtimes[index] = _runtimes[index].copyWith(
      verdict: result.isCorrect,
      submitting: false,
    );
    _notify();
    // 本地镜像给不出判定的极端情况（见上）：服务端结果到了再补一次音效/自动跳题。
    if (local == null) onLocalVerdict?.call(result.isCorrect);
    return result;
  }

  /// 把一道题的作答送给服务端。单题判定与整卷提交共用这一处：
  /// 两边参数完全一致，分开写迟早会漂移（比如新增 RPC 参数只改了一边）。
  /// selfMastered 只对主观题传。
  Future<SubmitResult> _submit(QuestionRuntime runtime) => _repository.submitAnswer(
    sessionId: _sessionId,
    questionId: runtime.item.questionId,
    answer: runtime.draft!,
    durationMs: runtime.durationMs,
    selfMastered: runtime.item.type.isSelfAssessed ? runtime.selfMastered : null,
  );

  /// 提交失败后回查会话状态，确认"是不是这场练习已经结束了"。
  ///
  /// 为什么要在**失败之后**多问一次服务端，而不是直接拿错误文案去认：
  /// 文案是给人看的（服务端 raise 的中文），拿它做分支迟早会因为改一句话而失效。
  /// 状态本身才是事实，而事实只能查。调用点都在已经失败的路径上，不欠正常作答的时间。
  ///
  /// 回查自己也失败（断网）就什么都不做：拿不到结论就不要乱改界面，
  /// 上层照常把那句错误提示显示出来。
  Future<void> syncEndedState() async {
    if (_ended != null) return;
    try {
      final snapshot = await _repository.fetchSession(_sessionId);
      if (snapshot.isActive) return;
      _ended = snapshot;
      _notify();
    } catch (error) {
      debugPrint('回查会话状态失败：${mapError(error).message}');
    }
  }

  /// 批量模式：交卷前把整卷未提交的作答一次送上去（0158）。
  ///
  /// 服务端把整批只锁一次会话、只重算一次计数；单题失败只影响该题
  /// （结果里 `ok:false`），不再像原来那样逐题打 20 次 RPC。
  /// 老服务端没有这个 RPC（PGRST202/42883）时退回 [_submitAllSerial]。
  Future<void> submitAll() async {
    final pending = <(int, QuestionRuntime)>[];
    for (var i = 0; i < _runtimes.length; i++) {
      // 会话已经结束：每一题都注定被拒，别再打——界面正在换成结束态
      if (_ended != null) return;
      final runtime = _runtimes[i];
      if (runtime.isSubmitted || runtime.draft == null) continue;
      pending.add((i, runtime));
    }
    if (pending.isEmpty) return;

    try {
      final outcome = await _repository.submitAnswersBulk(
        sessionId: _sessionId,
        answers: [
          for (final (_, runtime) in pending)
            PendingPracticeAnswer(
              questionId: runtime.item.questionId,
              answer: runtime.draft!,
              durationMs: runtime.durationMs,
              selfMastered: runtime.item.type.isSelfAssessed
                  ? runtime.selfMastered
                  : null,
            ),
        ],
      );
      if (outcome == null) {
        await _submitAllSerial(pending);
        return;
      }
      for (final (index, runtime) in pending) {
        final result = outcome.results[runtime.item.questionId];
        if (result != null) {
          _runtimes[index] = _runtimes[index].copyWith(
            verdict: result.isCorrect,
          );
        } else {
          final message = outcome.errors[runtime.item.questionId] ?? '提交失败';
          debugPrint('提交失败（题 ${runtime.item.questionId}）：$message');
        }
      }
      _notify();
    } catch (error) {
      // 整批失败：会话结束是例外——必须当场认出来并停下。
      // 其余错误交给交卷流程提示（草稿仍在本地，用户可重试），不走逐题兜底：
      // 整批失败时再打 N 次，只会把一次失败放大成 N 次。
      final mapped = mapError(error);
      debugPrint('批量提交失败：${mapped.message}');
      if (mapped is! NetworkException) await syncEndedState();
      if (_ended != null) return;
      rethrow;
    }
  }

  /// 老服务端的兜底：逐题串行（行为与 0158 之前完全一致）。
  Future<void> _submitAllSerial(List<(int, QuestionRuntime)> pending) async {
    for (final (index, runtime) in pending) {
      if (_ended != null) return;
      try {
        final result = await _submit(runtime);
        _runtimes[index] = _runtimes[index].copyWith(verdict: result.isCorrect);
      } catch (error) {
        // 单题失败不中断整卷：已提交的仍然算数，把失败的留给用户重试。
        // **但会话结束是例外**——那不是"这一题"的问题，整卷都送不进去了。
        final mapped = mapError(error);
        debugPrint('提交失败（题 ${runtime.item.questionId}）：${mapped.message}');
        // 断网就不必回查了：查也查不通，只会让"整卷失败"变成"两倍的失败请求"
        if (mapped is! NetworkException) await syncEndedState();
      }
      _notify();
    }
  }

  void advance() {
    if (isLast) return;
    _index++;
    _notify();
  }

  void retreat() {
    if (isFirst) return;
    _index--;
    _notify();
  }

  void jumpTo(int target) {
    if (target < 0 || target >= total || target == _index) return;
    _index = target;
    _notify();
  }

  /// 交卷。批量模式会先把未提交的作答送上去。
  ///
  /// 返回 null 表示**这次交卷没有结果可给**：会话在 [submitAll] 那一步就被发现已经结束
  /// （见 [ended]）。此时再去打一次交卷必然被服务端拒（它要求 status = 'active'），
  /// 换回来的只是一句错误提示，而界面正在换成结束态——调用方看到 null 就别再导航了。
  ///
  /// 用时取 [elapsed]（**已扣掉暂停**），与顶栏显示的是同一个数——成绩单上的
  /// 「用时」不会因为学生接了个电话就多出十几分钟。
  ///
  /// 顺序练习（[PracticeMode.sequential]）另走一支：这一轮没往服务端交过任何作答，
  /// 服务端那份结算只会算出 0/N，所以**成绩单按本机状态算**；但会话仍然要打一次
  /// finish 把它关掉——不关就一直是"进行中"，下次开始练习时会弹出「上次的练习还没做完」，
  /// 记录页也会一直挂着一行进行中。两者用的是同一个 [elapsed]。
  Future<FinishSummary?> finish() async {
    // 交卷之后草稿就没用了：先停掉节流，免得最后一批在交卷后才发出去
    _draftTimer?.cancel();
    _draftTimer = null;
    _pendingDrafts.clear();
    if (mode == PracticeMode.batch) await submitAll();
    if (_ended != null) return null;
    if (mode == PracticeMode.sequential) {
      final local = _localSummary();
      // 关会话；失败不抛——成绩单是本机算的，关不上顶多留一行"进行中"，
      // 不该让"看一眼自己的成绩"这件事失败。下次开始练习会自动作废它。
      try {
        await _repository.finishSession(
          sessionId: _sessionId,
          durationMs: elapsed.inMilliseconds,
        );
      } catch (error) {
        debugPrint('顺序练习关会话失败（成绩照常显示）：$error');
      }
      return local;
    }
    return _repository.finishSession(
      sessionId: _sessionId,
      durationMs: elapsed.inMilliseconds,
    );
  }

  /// 本机结算：口径与服务端 finish_practice_session 一致
  /// （正确率分母是**总题数**，不是已答数），只是数据来自本机判定。
  FinishSummary _localSummary() {
    final total = _runtimes.length;
    final answered = _runtimes.where((r) => r.isAnswered).length;
    final correct = _runtimes.where((r) => r.verdict == true).length;
    return FinishSummary(
      total: total,
      answered: answered,
      correct: correct,
      wrong: answered - correct,
      omitted: total - answered,
      accuracy: total > 0 ? correct / total : 0,
      durationMs: elapsed.inMilliseconds,
      // 结果页据此加一句"本轮不计入统计"——这个数字只在本机有意义，
      // 别让学生以为它能进错题本
      scored: false,
    );
  }

  /// 放弃本次练习。**已作答的记录仍留在库里并计入统计**——这是服务端行为。
  Future<void> abandon() => _repository.abandonSession(_sessionId);

  @override
  void dispose() {
    // 离开页面时把节流窗口里还没送出的草稿立刻推一次（本机已经没有别的副本了）
    _flushDrafts();
    // 只置标志，不撤销在途请求：提交已经发出去了，结果仍要写回 _runtimes。
    _disposed = true;
    super.dispose();
  }
}
