import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../constants/app_colors.dart';
import '../../services/supabase_service.dart';

/// Edit Profile screen matching Figma frame 40.
class EditProfileScreen extends StatefulWidget {
  final String initialDisplayName;
  final List<String>? initialSubjects;

  const EditProfileScreen({
    super.key,
    this.initialDisplayName = '',
    this.initialSubjects,
  });

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late final TextEditingController _nameController;
  late final Set<String> _selectedSubjects;
  bool _isLoading = false;
  bool _isFetchingProfile = false;
  String? _loadError;
  String? _errorMessage;

  static const List<String> _availableSubjects = [
    'Calculus',
    'Biology',
    'History',
    'Physics',
  ];

  bool get _isSignedIn =>
      SupabaseService.instance.currentUser != null &&
      SupabaseService.instance.isInitialized;

  @override
  void initState() {
    super.initState();
    if (_isSignedIn) {
      _nameController = TextEditingController();
      _selectedSubjects = <String>{};
      _isFetchingProfile = true;
    } else {
      _nameController = TextEditingController(text: widget.initialDisplayName);
      final defaults = widget.initialSubjects;
      _selectedSubjects = Set.from(
        defaults != null && defaults.isNotEmpty
            ? defaults
            : ['Calculus', 'Biology'],
      );
    }
    _loadCurrentProfile();
  }

  Future<void> _loadCurrentProfile() async {
    final user = SupabaseService.instance.currentUser;
    if (user != null && SupabaseService.instance.isInitialized) {
      try {
        final profile = await SupabaseService.instance.getProfile(user.id);
        if (profile == null) {
          if (mounted) {
            setState(() {
              _isFetchingProfile = false;
              _loadError = 'Could not load your profile from the server.';
            });
          }
          return;
        }

        final remoteName = (profile['display_name'] as String?)?.trim() ?? '';
        final rawSubjects = profile['subjects'];
        final remoteSubjects = rawSubjects is List
            ? rawSubjects
                .map((e) => e.toString().trim())
                .where((e) => e.isNotEmpty)
                .toList()
            : <String>[];

        if (mounted) {
          setState(() {
            _nameController.text = remoteName;
            _selectedSubjects
              ..clear()
              ..addAll(remoteSubjects);
            _isFetchingProfile = false;
            _loadError = null;
          });
        }
      } catch (e) {
        if (mounted) {
          setState(() {
            _isFetchingProfile = false;
            _loadError = 'Failed to load profile: $e';
          });
        }
      }
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final localName = prefs.getString('user_display_name');
    final localSubjects = prefs.getStringList('user_subjects');

    if (mounted) {
      if (_nameController.text.isEmpty && localName != null) {
        _nameController.text = localName;
      }
      if (localSubjects != null && localSubjects.isNotEmpty) {
        setState(() {
          _selectedSubjects
            ..clear()
            ..addAll(localSubjects);
        });
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  String _getInitials(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return 'SN';
    final parts = trimmed.split(RegExp(r'\s+'));
    if (parts.length == 1) {
      return parts[0].substring(0, parts[0].length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  Future<void> _handleSave() async {
    final newName = _nameController.text.trim();
    if (newName.isEmpty) {
      setState(() => _errorMessage = 'Display name cannot be empty.');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final subjectsList = _selectedSubjects.toList();

      // 1. Update Supabase first for signed-in accounts so remote failure
      // prevents false local success or dismissal.
      final user = SupabaseService.instance.currentUser;
      if (user != null && SupabaseService.instance.isInitialized) {
        await SupabaseService.instance.updateProfile(
          userId: user.id,
          displayName: newName,
          subjects: subjectsList,
        );
      }

      // 2. Persist locally once remote update succeeded (or for guest mode)
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('user_display_name', newName);
      await prefs.setStringList('user_subjects', subjectsList);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Profile updated successfully!',
            style: TextStyle(
              color: context.isDark ? AppColors.navy : AppColors.textLight,
            ),
          ),
          backgroundColor: context.isDark
              ? context.emeraldTextColor
              : AppColors.emeraldInkLight,
          duration: const Duration(seconds: 2),
        ),
      );
      if (Navigator.canPop(context)) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _errorMessage = 'Failed to save profile: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final initials = _getInitials(_nameController.text);

    return Scaffold(
      backgroundColor: context.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: context.cardColor,
        elevation: 0,
        leading: IconButton(
          tooltip: 'Back',
          icon: Icon(Icons.arrow_back, color: context.textColor),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Edit Profile',
          style: TextStyle(
            color: context.textColor,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ),
      body: SafeArea(
        child: _isFetchingProfile
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              )
            : _loadError != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.error_outline_rounded,
                            size: 48,
                            color: context.errorTextColor,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            _loadError!,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 14,
                              color: context.textColor,
                            ),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: () {
                              setState(() {
                                _isFetchingProfile = true;
                                _loadError = null;
                              });
                              _loadCurrentProfile();
                            },
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  )
                : SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Avatar preview
              Center(
                child: Column(
                  children: [
                    Container(
                      width: 84,
                      height: 84,
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        initials,
                        style: const TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Avatar initials update automatically',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 32),

              // Display Name Field
              Text(
                'Display Name',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: context.textColor,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _nameController,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: 'Display Name',
                  hintText: 'Enter your name',
                  filled: true,
                  fillColor: context.cardColor,
                  prefixIcon: const Icon(Icons.person_outline, color: AppColors.textSecondary),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: context.borderColor),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: context.borderColor),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: AppColors.accent, width: 2),
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // Subjects
              Text(
                'Subjects of Interest',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: context.textColor,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Select the subjects you are actively studying',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 12),

              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _availableSubjects.map((subj) {
                  final isSelected = _selectedSubjects.contains(subj);
                  return FilterChip(
                    label: Text(subj),
                    selected: isSelected,
                    selectedColor: AppColors.accent,
                    backgroundColor: context.cardColor,
                    labelStyle: TextStyle(
                      color: isSelected ? (context.isDark ? AppColors.textDark : Colors.white) : context.textColor,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                      side: BorderSide(
                        color: isSelected ? AppColors.accent : context.borderColor,
                      ),
                    ),
                    onSelected: (selected) {
                      setState(() {
                        if (selected) {
                          _selectedSubjects.add(subj);
                        } else {
                          if (_selectedSubjects.length > 1) {
                            _selectedSubjects.remove(subj);
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Please select at least one subject.'),
                                duration: Duration(seconds: 1),
                              ),
                            );
                          }
                        }
                      });
                    },
                  );
                }).toList(),
              ),

              if (_errorMessage != null) ...[
                const SizedBox(height: 20),
                Text(
                  _errorMessage!,
                  style: TextStyle(
                    color: context.errorTextColor,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],

              const SizedBox(height: 36),

              // Save Button
              SizedBox(
                width: double.infinity,
                height: 52,
                child: Semantics(
                  button: true,
                  label: 'Save profile',
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.accent,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                    onPressed: _isLoading ? null : _handleSave,
                    child: _isLoading
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'Save Changes',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
