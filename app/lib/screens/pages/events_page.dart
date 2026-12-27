import 'package:flutter/cupertino.dart' show CupertinoDatePicker, CupertinoDatePickerMode, CupertinoPicker, CupertinoTheme, CupertinoThemeData;
import 'package:flutter/material.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../../services/api.dart';
import '../../widgets/app_widgets.dart';

String isoDate(DateTime d) => d.toIso8601String().substring(0, 10);

/// Calendar with flagged days. Admin and staff manage the events.
class EventsPage extends StatefulWidget {
  final SessionUser user;
  const EventsPage({super.key, required this.user});

  @override
  State<EventsPage> createState() => _EventsPageState();
}

class _EventsPageState extends State<EventsPage> {
  List<Map<String, dynamic>> items = [];
  DateTime month = DateTime(DateTime.now().year, DateTime.now().month);
  bool loading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final list = await Api.events();
      if (!mounted) return;
      setState(() {
        items = list;
        error = null;
      });
    } catch (e) {
      if (e is ApiException && (e.status == 401 || e.status == 422)) {
        if (mounted) await goToLogin(context);
        return;
      }
      if (mounted) setState(() => error = errorText(e));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> openForm([Map<String, dynamic>? item]) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => EventForm(item: item)),
    );
    if (saved == true) await load();
  }

  Future<void> delete(int id) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete event?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await Api.deleteEvent(id);
      await load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(errorText(e))));
    }
  }

  // ISO dates compare correctly as text
  bool covers(Map<String, dynamic> e, String first, String last) =>
      '${e['start_date']}'.compareTo(last) <= 0 &&
      '${e['end_date']}'.compareTo(first) >= 0;

  Widget calendar() {
    final days = DateTime(month.year, month.month + 1, 0).day;
    final blanks = month.weekday - 1; // week starts on Monday
    return Column(children: [
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        IconButton(
          icon: const Icon(Icons.chevron_left),
          onPressed: () => setState(
              () => month = DateTime(month.year, month.month - 1)),
        ),
        Text(
          MaterialLocalizations.of(context).formatMonthYear(month),
          style: const TextStyle(
              color: AppColors.ink, fontWeight: FontWeight.bold),
        ),
        IconButton(
          icon: const Icon(Icons.chevron_right),
          onPressed: () => setState(
              () => month = DateTime(month.year, month.month + 1)),
        ),
      ]),
      GridView.count(
        crossAxisCount: 7,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        children: [
          for (final w in ['M', 'T', 'W', 'T', 'F', 'S', 'S'])
            Center(
                child:
                    Text(w, style: const TextStyle(color: AppColors.hint))),
          for (var i = 0; i < blanks; i++) const SizedBox(),
          for (var n = 1; n <= days; n++)
            dayCell(isoDate(DateTime(month.year, month.month, n)), n),
        ],
      ),
    ]);
  }

  Widget dayCell(String day, int n) {
    final flagged = items.any((e) => covers(e, day, day));
    return Container(
      margin: const EdgeInsets.all(3),
      alignment: Alignment.center,
      decoration: flagged
          ? const BoxDecoration(color: AppColors.pink, shape: BoxShape.circle)
          : null,
      child: Text('$n',
          style: TextStyle(color: flagged ? Colors.white : AppColors.ink)),
    );
  }

  Widget tile(Map<String, dynamic> e) {
    final start = '${e['start_date']}', end = '${e['end_date']}';
    var when = start == end ? start : '$start to $end';
    if (e['start_time'] != null) {
      when += ', ${e['start_time']}';
      if (e['end_time'] != null) when += ' to ${e['end_time']}';
    } else {
      when += ', all day';
    }
    final details = '${e['details']}';
    return ListTile(
      title: Text('${e['title']}',
          style: const TextStyle(
              color: AppColors.ink, fontWeight: FontWeight.bold)),
      subtitle: Text(details.isEmpty ? when : '$when\n$details',
          style: const TextStyle(color: AppColors.hint)),
      trailing: widget.user.isManager
          ? PopupMenuButton<String>(
              onSelected: (v) =>
                  v == 'edit' ? openForm(e) : delete(e['id'] as int),
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'edit', child: Text('Edit')),
                PopupMenuItem(value: 'delete', child: Text('Delete')),
              ],
            )
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final first = isoDate(month);
    final last = isoDate(DateTime(month.year, month.month + 1, 0));
    final shown = items.where((e) => covers(e, first, last)).toList();
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: widget.user.isManager
          ? FloatingActionButton.extended(
              onPressed: openForm,
              icon: const Icon(Icons.add),
              label: const Text('Event'),
            )
          : null,
      body: PagePanel(
        child: loading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: load,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(8, 8, 8, 88),
                  children: [
                    if (error != null) ErrorBanner(error!),
                    calendar(),
                    if (shown.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(16),
                        child: Center(child: Text('No events this month')),
                      ),
                    ...shown.map(tile),
                  ],
                ),
              ),
      ),
    );
  }
}

class EventForm extends StatefulWidget {
  final Map<String, dynamic>? item;
  const EventForm({super.key, this.item});

  @override
  State<EventForm> createState() => _EventFormState();
}

class _EventFormState extends State<EventForm> {
  late final title =
      TextEditingController(text: '${widget.item?['title'] ?? ''}');
  late final details =
      TextEditingController(text: '${widget.item?['details'] ?? ''}');
  late DateTimeRange range = DateTimeRange(
    start: DateTime.tryParse('${widget.item?['start_date']}') ??
        DateUtils.dateOnly(DateTime.now()),
    end: DateTime.tryParse('${widget.item?['end_date']}') ??
        DateUtils.dateOnly(DateTime.now()),
  );
  late String? startTime = widget.item?['start_time'] as String?;
  late String? endTime = widget.item?['end_time'] as String?;
  bool saving = false;
  String? error;

  @override
  void dispose() {
    title.dispose();
    details.dispose();
    super.dispose();
  }

  /// Day / month / year wheels in a small white sheet.
  Future<void> pickDate({required bool isStart}) async {
    FocusScope.of(context).unfocus();
    var chosen = isStart ? range.start : range.end;
    final ok = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.white,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          SizedBox(
            height: 216,
            child: CupertinoTheme(
              data: const CupertinoThemeData(brightness: Brightness.light),
              child: CupertinoDatePicker(
                mode: CupertinoDatePickerMode.date,
                initialDateTime: chosen,
                minimumYear: 2020,
                maximumYear: 2035,
                onDateTimeChanged: (d) => chosen = d,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Done'),
            ),
          ),
        ]),
      ),
    );
    if (ok != true || !mounted) return;
    setState(() {
      final d = DateUtils.dateOnly(chosen);
      // moving one date past the other drags the other along
      range = isStart
          ? DateTimeRange(start: d, end: range.end.isBefore(d) ? d : range.end)
          : DateTimeRange(
              start: range.start.isAfter(d) ? d : range.start, end: d);
      if (oneDay && to.compareTo(from) <= 0) endTime = '24:00';
    });
  }

  // "HH:MM" text compares correctly; no time chosen means the whole day
  String get from => startTime ?? '00:00';
  String get to => endTime ?? '24:00';
  bool get oneDay => DateUtils.isSameDay(range.start, range.end);

  /// Hour and minute wheels. Only the end time may be 24:00.
  Future<void> pickTime({required bool isStart}) async {
    FocusScope.of(context).unfocus();
    final now = isStart ? from : to;
    var h = int.parse(now.substring(0, 2));
    var m = int.parse(now.substring(3));
    String two(int n) => n.toString().padLeft(2, '0');

    Widget wheel(int count, int first, ValueChanged<int> onPick) => SizedBox(
          width: 90,
          child: CupertinoPicker(
            itemExtent: 36,
            looping: true,
            scrollController: FixedExtentScrollController(initialItem: first),
            onSelectedItemChanged: onPick,
            children: [
              for (var i = 0; i < count; i++)
                Center(
                  child: Text(two(i),
                      style: const TextStyle(
                          color: AppColors.ink, fontSize: 20)),
                ),
            ],
          ),
        );

    final ok = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.white,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const SizedBox(height: 12),
          Text(isStart ? 'Start time (hour : minute)' : 'End time (hour : minute)',
              style: const TextStyle(color: AppColors.hint)),
          SizedBox(
            height: 200,
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              wheel(isStart ? 24 : 25, h, (i) => h = i),
              const Text(':',
                  style: TextStyle(color: AppColors.ink, fontSize: 20)),
              wheel(60, m, (i) => m = i),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Done'),
            ),
          ),
        ]),
      ),
    );
    if (ok != true || !mounted) return;
    if (h == 24) m = 0;
    final picked = '${two(h)}:${two(m)}';
    setState(() {
      error = null;
      if (isStart) {
        startTime = picked;
        endTime = to;
        if (oneDay && to.compareTo(picked) <= 0) endTime = '24:00';
      } else if (oneDay && picked.compareTo(from) <= 0) {
        error = 'On a single day, the end time must be after $from';
      } else {
        startTime = from;
        endTime = picked;
      }
    });
  }

  Widget row(IconData icon, String label, String value, VoidCallback onTap) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          clipBehavior: Clip.antiAlias,
          child: ListTile(
            leading: Icon(icon, color: AppColors.pink),
            title: Text(label, style: const TextStyle(color: AppColors.hint)),
            trailing: Text(value,
                style: const TextStyle(color: AppColors.ink, fontSize: 16)),
            onTap: onTap,
          ),
        ),
      );

  String pretty(DateTime d) =>
      MaterialLocalizations.of(context).formatMediumDate(d) + ' ${d.year}';

  Future<void> save() async {
    setState(() => saving = true);
    try {
      await Api.saveEvent(widget.item?['id'] as int?, {
        'title': title.text,
        'details': details.text,
        'start_date': isoDate(range.start),
        'end_date': isoDate(range.end),
        'start_time': from == '00:00' && to == '24:00' ? null : from,
        'end_time': from == '00:00' && to == '24:00' ? null : to,
      });
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          error = errorText(e);
          saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          title: Text(widget.item == null ? 'New event' : 'Edit event')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (error != null) ErrorBanner(error!),
          formField(title, 'Title'),
          formField(details, 'Details (optional)'),
          row(Icons.event, 'Start date', pretty(range.start),
              () => pickDate(isStart: true)),
          row(Icons.event, 'End date', pretty(range.end),
              () => pickDate(isStart: false)),
          row(Icons.schedule, 'Start time', from,
              () => pickTime(isStart: true)),
          row(Icons.schedule, 'End time', to,
              () => pickTime(isStart: false)),
          TextButton(
            onPressed: () => setState(() => startTime = endTime = null),
            child: const Text('Reset to whole day (00:00 to 24:00)'),
          ),
          FilledButton(
            onPressed: saving ? null : save,
            child: Text(saving ? 'Saving...' : 'Save event'),
          ),
        ],
      ),
    );
  }
}
