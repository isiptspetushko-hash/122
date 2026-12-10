import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/validators.dart';
import '../models/catalog_record.dart';
import '../repositories/catalog_store.dart';

class FormExitGuard {
  final checks = <String, Future<bool> Function()>{};

  Future<bool> mayLeave(String path) async =>
      await checks[path]?.call() ?? true;
}

class CatalogForm extends StatefulWidget {
  const CatalogForm({
    super.key,
    required this.store,
    required this.kind,
    required this.guard,
    required this.path,
    required this.returnTo,
    this.id,
  });

  final CatalogStore store;
  final CatalogKind kind;
  final FormExitGuard guard;
  final String path, returnTo;
  final int? id;

  @override
  State<CatalogForm> createState() => _CatalogFormState();
}

class _CatalogFormState extends State<CatalogForm> {
  final _form = GlobalKey<FormState>();
  CatalogRecord? _record;
  final _values = <String, Object?>{};
  late final Future<bool> Function() _exitCheck = _confirmExit;
  final _errors = <String, String>{};
  bool _dirty = false;
  bool _saving = false;
  bool _loading = true;
  Future<bool>? _exitDialog;

  @override
  void initState() {
    super.initState();
    _record = widget.store.find(widget.kind, widget.id);
    _values.addAll({...?_record?.values});
    widget.guard.checks[widget.path] = _exitCheck;
    unawaited(_prepare());
  }

  Future<void> _prepare() async {
    try {
      await widget.store.loadReferences();
      if (widget.id case final id?) {
        final loaded = await widget.store.ensureRecord(widget.kind, id);
        if (!_dirty && loaded != null) {
          _record = loaded;
          _values
            ..clear()
            ..addAll(loaded.values);
        }
      }
    } catch (error) {
      if (mounted) _showError('$error');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    if (widget.guard.checks[widget.path] == _exitCheck) {
      widget.guard.checks.remove(widget.path);
    }
    super.dispose();
  }

  Future<bool> _confirmExit() async {
    if (_saving) return false;
    if (!_dirty) return true;
    if (_exitDialog case final pending?) return pending;
    final dialog = showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        constraints: const BoxConstraints(maxWidth: 420),
        title: const Text('Есть несохранённые изменения'),
        content: const Text('Выйти из формы без сохранения?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Остаться'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Выйти без сохранения'),
          ),
        ],
      ),
    ).then((value) => value ?? false);
    _exitDialog = dialog;
    try {
      return await dialog;
    } finally {
      _exitDialog = null;
    }
  }

  void _change(String key, Object? value) {
    setState(() {
      _dirty = true;
      _values[key] = value;
      _errors.remove(key);
      if (key == 'albumId') _errors.remove('trackNumber');
      if (key == 'albumId' && widget.kind == CatalogKind.concerts) {
        final field = catalogFields[widget.kind]!.firstWhere(
          (field) => field.key == 'memberIds',
        );
        final allowed = widget.store
            .options(widget.kind, field, value as int?)
            .map((row) => row.id)
            .toSet();
        _values['memberIds'] = (_values['memberIds'] as List<int>? ?? [])
            .where(allowed.contains)
            .toList();
        _errors.remove('memberIds');
      }
    });
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await widget.store.save(widget.kind, widget.id, _values);
      if (!mounted) return;
      setState(() {
        _dirty = false;
        _saving = false;
      });
      context.go(widget.returnTo);
    } on CatalogException catch (error) {
      if (!mounted) return;
      if (error.fieldErrors.isNotEmpty) {
        setState(() => _errors.addAll(error.fieldErrors));
        _form.currentState!.validate();
      } else if (error.field case final field?) {
        setState(() => _errors[field] = error.message);
      } else {
        _showError(error.message);
      }
    } catch (_) {
      if (mounted) _showError('Не удалось сохранить запись');
    } finally {
      if (mounted && _saving) setState(() => _saving = false);
    }
  }

  void _showError(String message) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(message)));

  @override
  Widget build(BuildContext context) {
    final fields = catalogFields[widget.kind]!;
    final editing = widget.id != null;
    return PopScope(
      canPop: !_dirty && !_saving,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && !_saving) context.go(widget.returnTo);
      },
      child: Scaffold(
        appBar: AppBar(
          leading: BackButton(onPressed: () => context.go(widget.returnTo)),
          title: Text(editing ? 'Редактирование записи' : 'Новая запись'),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : editing && (_record == null || _record!.isDeleted)
            ? const Center(child: Text('Запись недоступна для редактирования'))
            : SafeArea(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 720),
                    child: Form(
                      key: _form,
                      autovalidateMode: AutovalidateMode.onUserInteraction,
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              _record?.title(widget.kind) ??
                                  widget.kind.singular,
                              style: Theme.of(context).textTheme.headlineMedium,
                            ),
                            const SizedBox(height: 24),
                            for (final field in fields.where(
                              (field) => !profileKeys.contains(field.key),
                            ))
                              _field(field),
                            if (widget.kind == CatalogKind.members)
                              Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Сценический профиль',
                                        style: Theme.of(
                                          context,
                                        ).textTheme.titleLarge,
                                      ),
                                      const SizedBox(height: 16),
                                      for (final field in fields.where(
                                        (field) =>
                                            profileKeys.contains(field.key),
                                      ))
                                        _field(field),
                                    ],
                                  ),
                                ),
                              ),
                            const SizedBox(height: 16),
                            Wrap(
                              spacing: 12,
                              runSpacing: 8,
                              children: [
                                FilledButton(
                                  onPressed: _saving ? null : _save,
                                  child: Text(
                                    _saving
                                        ? 'Сохранение…'
                                        : editing
                                        ? 'Сохранить'
                                        : 'Создать',
                                  ),
                                ),
                                TextButton(
                                  onPressed: _saving
                                      ? null
                                      : () => context.go(widget.returnTo),
                                  child: const Text('Отмена'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
      ),
    );
  }

  Widget _field(FieldSpec field) {
    final value = _values[field.key];
    final error = _errors[field.key];
    final decoration = InputDecoration(
      labelText: field.label,
      hintText: field.type == FieldType.date ? 'ГГГГ-ММ-ДД' : null,
    );
    final options = field.target == null
        ? const <CatalogRecord>[]
        : widget.store.options(widget.kind, field, _values['albumId'] as int?);
    final choices = widget.store.choices(widget.kind, field);
    final child = switch (field.type) {
      FieldType.choice => DropdownButtonFormField<String>(
        initialValue: choices.containsKey(value) ? value as String : null,
        decoration: decoration,
        forceErrorText: error,
        isExpanded: true,
        items: [
          for (final entry in choices.entries)
            DropdownMenuItem(value: entry.key, child: Text(entry.value)),
        ],
        onChanged: _saving ? null : (value) => _change(field.key, value),
        validator: (value) => validateField(field, value),
      ),
      FieldType.link => DropdownButtonFormField<int>(
        initialValue: options.any((row) => row.id == value)
            ? value as int
            : null,
        decoration: decoration,
        forceErrorText: error,
        isExpanded: true,
        items: [
          for (final row in options)
            DropdownMenuItem(
              value: row.id,
              child: Text(row.title(field.target!)),
            ),
        ],
        onChanged: _saving ? null : (value) => _change(field.key, value),
        validator: (value) => validateField(field, value),
      ),
      FieldType.links => FormField<List<int>>(
        key: ValueKey((field.key, _values['albumId'])),
        initialValue: (value as List<int>? ?? [])
            .where((id) => options.any((row) => row.id == id))
            .toList(),
        forceErrorText: error,
        validator: (value) => validateField(field, value),
        builder: (state) => InputDecorator(
          decoration: decoration.copyWith(errorText: state.errorText),
          child: options.isEmpty
              ? Text(
                  _values['albumId'] == null &&
                          widget.kind == CatalogKind.concerts
                      ? 'Сначала выберите альбом'
                      : 'Нет доступных записей',
                )
              : Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final row in options)
                      FilterChip(
                        label: Text(row.title(field.target!)),
                        selected: state.value!.contains(row.id),
                        onSelected: _saving
                            ? null
                            : (selected) {
                                final updated = [...state.value!];
                                selected
                                    ? updated.add(row.id)
                                    : updated.remove(row.id);
                                state.didChange(updated);
                                _change(field.key, updated);
                              },
                      ),
                  ],
                ),
        ),
      ),
      _ => TextFormField(
        initialValue: value?.toString() ?? '',
        decoration: decoration,
        forceErrorText: error,
        enabled: !_saving,
        keyboardType: field.type == FieldType.number
            ? TextInputType.number
            : field.pattern == emailPattern
            ? TextInputType.emailAddress
            : TextInputType.text,
        maxLines: field.key == 'bio' ? 3 : 1,
        onChanged: (value) => _change(field.key, value),
        validator: (value) => validateField(field, value),
      ),
    };
    return Padding(padding: const EdgeInsets.only(bottom: 16), child: child);
  }
}
