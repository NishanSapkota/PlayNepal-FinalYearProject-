import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_colors.dart';
import '../../auth/data/auth_models.dart';
import '../../auth/services/api_service.dart';
import '../../auth/widgets/auth_text_field.dart';
import '../../auth/widgets/primary_button.dart';

class CreateActivityScreen extends StatefulWidget {
  const CreateActivityScreen({super.key, this.user});

  final AuthUser? user;

  @override
  State<CreateActivityScreen> createState() => _CreateActivityScreenState();
}

class _CreateActivityScreenState extends State<CreateActivityScreen> {
  final _formKey = GlobalKey<FormState>();

  final List<String> _sportTypes = [
    'Futsal',
    'Cricket',
    'Basketball',
    'Football',
    'Volleyball',
    'Trekking/Hiking',
    'Other',
  ];

  late String _selectedSport;
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _dateController = TextEditingController();
  final TextEditingController _timeController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();
  final TextEditingController _playersNeededController =
      TextEditingController(text: '4');
  final TextEditingController _descriptionController = TextEditingController();

  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;

  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _selectedSport = _sportTypes.first;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _dateController.dispose();
    _timeController.dispose();
    _locationController.dispose();
    _playersNeededController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? now,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.pitch,
              onPrimary: Colors.white,
              onSurface: AppColors.text,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _selectedDate = picked;
        _dateController.text =
            '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
      });
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime ?? TimeOfDay.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.pitch,
              onPrimary: Colors.white,
              onSurface: AppColors.text,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _selectedTime = picked;
        final hour = picked.hour.toString().padLeft(2, '0');
        final minute = picked.minute.toString().padLeft(2, '0');
        _timeController.text = '$hour:$minute:00';
      });
    }
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() => _errorMessage = null);

    if (!_formKey.currentState!.validate()) {
      return;
    }

    final user = widget.user;
    if (user == null || user.token == null || user.token!.isEmpty) {
      setState(() {
        _errorMessage =
            'You must be logged in to create an activity. Please log in again.';
      });
      return;
    }

    final players = int.tryParse(_playersNeededController.text.trim());
    if (players == null || players <= 0) {
      setState(() {
        _errorMessage = 'Number of players needed must be at least 1.';
      });
      return;
    }

    setState(() => _isLoading = true);

    try {
      final response = await ApiService.createActivity(
        token: user.token!,
        title: _titleController.text.trim(),
        sportType: _selectedSport,
        date: _dateController.text.trim(),
        time: _timeController.text.trim(),
        location: _locationController.text.trim(),
        playersNeeded: players,
        description: _descriptionController.text.trim(),
      );

      if (!mounted) return;

      final activity = response['activity'] as Map<String, dynamic>?;
      final activityTitle = activity?['title'] ?? _titleController.text.trim();

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          icon: const Icon(Icons.check_circle_outline, color: AppColors.pitch, size: 48),
          title: const Text('Activity Created!'),
          content: Text(
            '"$activityTitle" has been published. Other players can now discover and join your match.',
          ),
          actions: [
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.pitch),
              onPressed: () {
                Navigator.of(ctx).pop();
                Navigator.of(context).pop(true);
              },
              child: const Text('Done'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.sand,
      appBar: AppBar(
        title: const Text('Create Sports Activity'),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              if (_errorMessage != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline, color: AppColors.error, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: const TextStyle(color: AppColors.error, fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // 1. Sport Type
              const Text(
                'Sport Type',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: _selectedSport,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.sports_soccer, color: AppColors.pitch),
                  filled: true,
                  fillColor: AppColors.card,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.stroke),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.stroke),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.pitch, width: 2),
                  ),
                ),
                items: _sportTypes.map((sport) {
                  return DropdownMenuItem<String>(
                    value: sport,
                    child: Text(
                      sport,
                      style: const TextStyle(color: AppColors.text, fontSize: 15),
                    ),
                  );
                }).toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _selectedSport = val);
                },
              ),
              const SizedBox(height: 16),

              // 2. Activity Title
              AuthTextField(
                controller: _titleController,
                label: 'Activity Title',
                hint: 'e.g. Saturday Futsal at Dhanyentari',
                prefixIcon: Icons.title,
                textInputAction: TextInputAction.next,
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Please enter an activity title.';
                  }
                  if (val.trim().length < 3) {
                    return 'Title must be at least 3 characters.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // 3. Date & Time Row
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: _pickDate,
                      child: IgnorePointer(
                        child: AuthTextField(
                          controller: _dateController,
                          label: 'Date',
                          hint: 'YYYY-MM-DD',
                          prefixIcon: Icons.calendar_today_outlined,
                          validator: (val) {
                            if (val == null || val.trim().isEmpty) {
                              return 'Select date.';
                            }
                            return null;
                          },
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: InkWell(
                      onTap: _pickTime,
                      child: IgnorePointer(
                        child: AuthTextField(
                          controller: _timeController,
                          label: 'Time',
                          hint: 'HH:MM',
                          prefixIcon: Icons.access_time_outlined,
                          validator: (val) {
                            if (val == null || val.trim().isEmpty) {
                              return 'Select time.';
                            }
                            return null;
                          },
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // 4. Location
              AuthTextField(
                controller: _locationController,
                label: 'Location / Venue',
                hint: 'e.g. Dhanyentari Futsal, Chabahil, Kathmandu',
                prefixIcon: Icons.location_on_outlined,
                textInputAction: TextInputAction.next,
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Please enter the activity location.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // 5. Number of Players Needed
              AuthTextField(
                controller: _playersNeededController,
                label: 'Number of Players Needed',
                hint: 'e.g. 4',
                prefixIcon: Icons.group_outlined,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Enter number of players.';
                  }
                  final n = int.tryParse(val.trim());
                  if (n == null || n <= 0) {
                    return 'Must be greater than 0.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // 6. Description
              TextFormField(
                controller: _descriptionController,
                maxLines: 4,
                textInputAction: TextInputAction.done,
                style: const TextStyle(color: AppColors.text, fontSize: 15),
                decoration: InputDecoration(
                  labelText: 'Description (Optional)',
                  hintText:
                      'Mention skill level, cost sharing, equipment needed, or any guidelines...',
                  alignLabelWithHint: true,
                  prefixIcon: const Padding(
                    padding: EdgeInsets.only(bottom: 56),
                    child: Icon(Icons.notes_outlined, color: AppColors.pitch),
                  ),
                  filled: true,
                  fillColor: AppColors.card,
                  contentPadding: const EdgeInsets.all(16),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.stroke),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.stroke),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.pitch, width: 2),
                  ),
                ),
              ),
              const SizedBox(height: 28),

              // 7. Submit Button
              PrimaryButton(
                label: 'Create Activity',
                isLoading: _isLoading,
                onPressed: _submit,
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}
