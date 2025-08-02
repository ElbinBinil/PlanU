import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/optimized_event_provider.dart';
import '../models/event_model.dart';

class CreateEventScreen extends StatefulWidget {
  const CreateEventScreen({super.key});

  @override
  State<CreateEventScreen> createState() => _CreateEventScreenState();
}

class _CreateEventScreenState extends State<CreateEventScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _locationController = TextEditingController();
  final _organizerEmailController = TextEditingController();
  final _maxRegistrationsController = TextEditingController();

  DateTime _selectedDateTime = DateTime.now().add(const Duration(hours: 1));
  DateTime? _selectedRegistrationDeadline;
  bool _registrationEnabled = false;
  EventCategory _selectedCategory = EventCategory.academic;
  Color _selectedColor = const Color(0xFF667eea);
  IconData _selectedIcon = Icons.event;

  final List<Map<String, dynamic>> _categories = [
    {
      'category': EventCategory.academic,
      'icon': Icons.school,
      'color': const Color(0xFF667eea)
    },
    {
      'category': EventCategory.social,
      'icon': Icons.people,
      'color': const Color(0xFF4CAF50)
    },
    {
      'category': EventCategory.sports,
      'icon': Icons.sports,
      'color': const Color(0xFFFF5722)
    },
    {
      'category': EventCategory.cultural,
      'icon': Icons.palette,
      'color': const Color(0xFF9C27B0)
    },
    {
      'category': EventCategory.workshop,
      'icon': Icons.computer,
      'color': const Color(0xFF2196F3)
    },
  ];

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<OptimizedEventProvider>(
      builder: (context, eventProvider, child) {
        // Security check: Only allow admin users
        if (!eventProvider.isAdmin) {
          return Scaffold(
            appBar: AppBar(
              title: const Text('Access Denied'),
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            body: const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.lock,
                    size: 64,
                    color: Colors.red,
                  ),
                  SizedBox(height: 16),
                  Text(
                    'Access Denied',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.red,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'You need administrator privileges to create events.',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          );
        }

        return Scaffold(
          appBar: AppBar(
            title: const Text('Create Event'),
            backgroundColor: const Color(0xFF667eea),
            foregroundColor: Colors.white,
            elevation: 0,
          ),
          body: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF667eea),
                  Colors.white,
                ],
                stops: [0.0, 0.3],
              ),
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Title Field
                    _buildSectionTitle('Event Title'),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _titleController,
                      decoration: _buildInputDecoration('Enter event title'),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter event title';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 24),

                    // Description Field
                    _buildSectionTitle('Description'),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _descriptionController,
                      decoration:
                          _buildInputDecoration('Enter event description'),
                      maxLines: 4,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter event description';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 24),

                    // Location Field
                    _buildSectionTitle('Location'),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _locationController,
                      decoration: _buildInputDecoration('Enter event location'),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter event location';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 24),

                    // Date and Time
                    _buildSectionTitle('Date & Time'),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey[300]!),
                      ),
                      child: InkWell(
                        onTap: _selectDateTime,
                        child: Row(
                          children: [
                            Icon(Icons.calendar_today, color: Colors.grey[600]),
                            const SizedBox(width: 12),
                            Text(
                              '${_selectedDateTime.day}/${_selectedDateTime.month}/${_selectedDateTime.year} at ${_selectedDateTime.hour}:${_selectedDateTime.minute.toString().padLeft(2, '0')}',
                              style: const TextStyle(fontSize: 16),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Category Selection
                    _buildSectionTitle('Category'),
                    const SizedBox(height: 8),
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey[300]!),
                      ),
                      child: Column(
                        children: _categories.map((category) {
                          final isSelected =
                              _selectedCategory == category['category'];
                          return Container(
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? category['color'].withOpacity(0.1)
                                  : null,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: ListTile(
                              leading: Icon(
                                category['icon'],
                                color: isSelected
                                    ? category['color']
                                    : Colors.grey[600],
                              ),
                              title: Text(
                                _getCategoryDisplayName(category['category']),
                                style: TextStyle(
                                  fontWeight: isSelected
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                  color: isSelected
                                      ? category['color']
                                      : Colors.black87,
                                ),
                              ),
                              trailing: isSelected
                                  ? Icon(Icons.check_circle,
                                      color: category['color'])
                                  : null,
                              onTap: () {
                                setState(() {
                                  _selectedCategory = category['category'];
                                  _selectedColor = category['color'];
                                  _selectedIcon = category['icon'];
                                });
                              },
                            ),
                          );
                        }).toList(),
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Registration Settings
                    _buildSectionTitle('Registration Settings'),
                    const SizedBox(height: 8),

                    // Enable Registration Switch
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey[300]!),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.app_registration,
                              color: Color(0xFF667eea)),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Text(
                              'Enable Registration',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          Switch(
                            value: _registrationEnabled,
                            onChanged: (value) {
                              setState(() {
                                _registrationEnabled = value;
                                if (!value) {
                                  _selectedRegistrationDeadline = null;
                                  _organizerEmailController.clear();
                                  _maxRegistrationsController.clear();
                                }
                              });
                            },
                            activeColor: const Color(0xFF667eea),
                          ),
                        ],
                      ),
                    ),

                    // Registration Fields (shown only when enabled)
                    if (_registrationEnabled) ...[
                      const SizedBox(height: 16),

                      // Organizer Email
                      TextFormField(
                        controller: _organizerEmailController,
                        keyboardType: TextInputType.emailAddress,
                        decoration:
                            _buildInputDecoration('Organizer email address'),
                        validator: (value) {
                          if (_registrationEnabled) {
                            if (value == null || value.isEmpty) {
                              return 'Please enter organizer email';
                            }
                            if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$')
                                .hasMatch(value)) {
                              return 'Please enter a valid email address';
                            }
                          }
                          return null;
                        },
                      ),

                      const SizedBox(height: 16),

                      // Registration Deadline
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey[300]!),
                        ),
                        child: InkWell(
                          onTap: () => _selectRegistrationDeadline(),
                          child: Row(
                            children: [
                              const Icon(Icons.schedule,
                                  color: Color(0xFF667eea)),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Registration Deadline',
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: Colors.grey,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      _selectedRegistrationDeadline != null
                                          ? _formatDateTime(
                                              _selectedRegistrationDeadline!)
                                          : 'Tap to select deadline',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w500,
                                        color: _selectedRegistrationDeadline !=
                                                null
                                            ? Colors.black87
                                            : Colors.grey,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(Icons.arrow_forward_ios,
                                  size: 16, color: Colors.grey),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Maximum Registrations (Optional)
                      TextFormField(
                        controller: _maxRegistrationsController,
                        keyboardType: TextInputType.number,
                        decoration: _buildInputDecoration(
                          'Maximum registrations (optional)',
                        ),
                        validator: (value) {
                          if (value != null && value.isNotEmpty) {
                            final number = int.tryParse(value);
                            if (number == null || number <= 0) {
                              return 'Please enter a valid number';
                            }
                          }
                          return null;
                        },
                      ),
                    ],

                    const SizedBox(height: 40),

                    // Create Button
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: Consumer<OptimizedEventProvider>(
                        builder: (context, eventProvider, child) {
                          return ElevatedButton(
                            onPressed:
                                eventProvider.isLoading ? null : _createEvent,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF667eea),
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            child: eventProvider.isLoading
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Text(
                                    'Create Event',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: Color(0xFF2D3748),
      ),
    );
  }

  InputDecoration _buildInputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey[300]!),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey[300]!),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF667eea), width: 2),
      ),
      contentPadding: const EdgeInsets.all(16),
    );
  }

  Future<void> _selectDateTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDateTime,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (date != null && mounted) {
      final time = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(_selectedDateTime),
      );

      if (time != null) {
        setState(() {
          _selectedDateTime = DateTime(
            date.year,
            date.month,
            date.day,
            time.hour,
            time.minute,
          );
        });
      }
    }
  }

  Future<void> _selectRegistrationDeadline() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedRegistrationDeadline ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: _selectedDateTime
          .subtract(const Duration(hours: 1)), // Before event time
    );

    if (date != null && mounted) {
      final time = await showTimePicker(
        context: context,
        initialTime: _selectedRegistrationDeadline != null
            ? TimeOfDay.fromDateTime(_selectedRegistrationDeadline!)
            : const TimeOfDay(hour: 23, minute: 59),
      );

      if (time != null) {
        setState(() {
          _selectedRegistrationDeadline = DateTime(
            date.year,
            date.month,
            date.day,
            time.hour,
            time.minute,
          );
        });
      }
    }
  }

  String _formatDateTime(DateTime dateTime) {
    return '${dateTime.day}/${dateTime.month}/${dateTime.year} at ${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}';
  }

  Future<void> _createEvent() async {
    if (!_formKey.currentState!.validate()) return;

    // Validate registration fields if enabled
    if (_registrationEnabled) {
      if (_organizerEmailController.text.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                'Please enter organizer email when registration is enabled'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      if (_selectedRegistrationDeadline == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                'Please set registration deadline when registration is enabled'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      if (_selectedRegistrationDeadline!.isAfter(_selectedDateTime)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Registration deadline must be before event date'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }
    }

    final event = Event(
      id: '', // Will be generated by Firestore
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      dateTime: _selectedDateTime,
      location: _locationController.text.trim(),
      category: _selectedCategory,
      color: _selectedColor,
      icon: _selectedIcon,
      // Registration fields
      organizerEmail:
          _registrationEnabled ? _organizerEmailController.text.trim() : null,
      registrationEnabled: _registrationEnabled,
      registrationDeadline: _selectedRegistrationDeadline,
      maxRegistrations: _maxRegistrationsController.text.trim().isNotEmpty
          ? int.tryParse(_maxRegistrationsController.text.trim())
          : null,
      registeredUsers: const [], // Empty initially
    );

    try {
      final eventProvider =
          Provider.of<OptimizedEventProvider>(context, listen: false);
      await eventProvider.createEvent(event);

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_registrationEnabled
                ? 'Event created successfully with registration enabled!'
                : 'Event created successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error creating event: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  String _getCategoryDisplayName(EventCategory category) {
    switch (category) {
      case EventCategory.academic:
        return 'ACADEMIC';
      case EventCategory.social:
        return 'SOCIAL';
      case EventCategory.sports:
        return 'SPORTS';
      case EventCategory.cultural:
        return 'CULTURAL';
      case EventCategory.workshop:
        return 'WORKSHOP';
    }
  }
}
