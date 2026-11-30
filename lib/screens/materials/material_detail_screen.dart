import 'package:flutter/material.dart';
import '../../constants/app_colors.dart';
import '../../models/study_material.dart';
import '../../services/flashcard_service.dart';
import '../../services/material_download_service.dart';
import '../../services/network_service.dart';
import 'flashcard_study_screen.dart';
import 'make_flashcards_screen.dart';

class MaterialDetailScreen extends StatefulWidget {
  final StudyMaterial material;

  const MaterialDetailScreen({
    super.key,
    required this.material,
  });

  @override
  State<MaterialDetailScreen> createState() => _MaterialDetailScreenState();
}

class _MaterialDetailScreenState extends State<MaterialDetailScreen> {
  bool _isDownloaded = false;
  bool _isLoading = true;
  bool _isOnline = true;
  StudyMaterial? _localMaterial;
  String? _savedLocation;
  int _cardCount = 0;

  @override
  void initState() {
    super.initState();
    _loadStatus();
  }

  @override
  void didUpdateWidget(MaterialDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.material.id != widget.material.id) {
      _loadStatus();
    }
  }

  Future<void> _loadStatus() async {
    final downloaded = await MaterialDownloadService.isDownloaded(widget.material.id);
    final online = await NetworkService.isOnline();
    StudyMaterial? local;
    String? location;
    if (downloaded) {
      local = await MaterialDownloadService.getDownloadedMaterial(widget.material.id);
      location = await MaterialDownloadService.getSavedLocation(widget.material.id);
    }
    final cards = await FlashcardService.getFlashcardsForMaterial(
      widget.material.id,
      seedIfNeeded: true,
    );

    if (mounted) {
      setState(() {
        _isDownloaded = downloaded;
        _isOnline = online;
        _localMaterial = local;
        _savedLocation = location;
        _cardCount = cards.length;
        _isLoading = false;
      });
    }
  }

  Future<void> _openMakeFlashcards() async {
    final activeMaterial = _localMaterial ?? widget.material;
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => MakeFlashcardsScreen(material: activeMaterial),
      ),
    );
    if (result == true) {
      await _loadStatus();
    }
  }

  Future<void> _openStudyFlashcards() async {
    final cards = await FlashcardService.getFlashcardsForMaterial(
      widget.material.id,
      seedIfNeeded: true,
    );
    if (cards.isEmpty) return;
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => FlashcardStudyScreen(
          title: widget.material.title,
          cards: cards,
        ),
      ),
    );
    await _loadStatus();
  }

  Future<void> _toggleDownload() async {
    if (_isDownloaded) {
      await MaterialDownloadService.removeDownloadedMaterial(widget.material.id);
      if (mounted) {
        setState(() {
          _isDownloaded = false;
          _localMaterial = null;
          _savedLocation = null;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Removed from offline downloads'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    } else {
      await MaterialDownloadService.downloadMaterial(widget.material);
      final local = await MaterialDownloadService.getDownloadedMaterial(widget.material.id);
      final location = await MaterialDownloadService.getSavedLocation(widget.material.id);
      if (mounted) {
        setState(() {
          _isDownloaded = true;
          _localMaterial = local;
          _savedLocation = location;
        });
        final locationMsg = location != null && location.isNotEmpty ? ' • Saved to $location' : '';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Downloaded$locationMsg'),
            duration: const Duration(seconds: 3),
            backgroundColor: AppColors.success,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: AppColors.backgroundLight,
        body: Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      );
    }

    // Material to display: prioritize the local copy when downloaded
    final activeMaterial = _localMaterial ?? widget.material;

    // If offline and NOT downloaded, indicate that internet is needed
    final bool cannotDisplayContent = !_isOnline && !_isDownloaded;

    return Scaffold(
      backgroundColor: context.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: context.cardColor,
        elevation: 0,
        leading: IconButton(
          tooltip: 'Back',
          icon: Icon(Icons.arrow_back, color: context.textColor),
          onPressed: () => Navigator.pop(context, _isDownloaded),
        ),
        title: Text(
          'Material Details',
          style: TextStyle(
            color: context.textColor,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: _isDownloaded ? 'Remove from offline downloads' : 'Download for offline use',
            icon: Icon(
              _isDownloaded ? Icons.check_circle : Icons.download_outlined,
              color: _isDownloaded ? AppColors.success : context.textColor,
            ),
            onPressed: _toggleDownload,
          ),
        ],
      ),
      body: SafeArea(
        child: cannotDisplayContent
            ? _buildOfflineNoContentState()
            : SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header card with title & metadata
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: context.cardColor,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: context.borderColor),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Text(
                                  activeMaterial.title,
                                  style: TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                    color: context.textColor,
                                    height: 1.25,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: _isDownloaded
                                      ? AppColors.success.withOpacity(0.12)
                                      : AppColors.border.withOpacity(0.4),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      _isDownloaded
                                          ? Icons.offline_pin_rounded
                                          : Icons.wifi,
                                      size: 14,
                                      color: _isDownloaded
                                          ? AppColors.success
                                          : AppColors.textSecondary,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      _isDownloaded ? 'Downloaded' : 'Needs Internet',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: _isDownloaded
                                            ? AppColors.success
                                            : AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            activeMaterial.meta,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 16),
                          // Download Action Button
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: _toggleDownload,
                              icon: Icon(
                                _isDownloaded
                                    ? Icons.check_circle_outline
                                    : Icons.download_rounded,
                                size: 18,
                              ),
                              label: Text(
                                _isDownloaded
                                    ? 'Downloaded • Save offline'
                                    : 'Download for Offline Reading',
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _isDownloaded
                                    ? AppColors.backgroundDark
                                    : AppColors.accent,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                elevation: 0,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          // Flashcards Action Row
                          Row(
                            children: [
                              Expanded(
                                child: Semantics(
                                  button: true,
                                  label: 'Make Flashcards',
                                  child: OutlinedButton.icon(
                                    key: const Key('make_flashcards_button'),
                                    onPressed: _openMakeFlashcards,
                                    icon: const Icon(Icons.style_outlined, size: 18),
                                    label: const Text('Make Flashcards'),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: AppColors.primary,
                                      side: const BorderSide(color: AppColors.primary),
                                      padding: const EdgeInsets.symmetric(vertical: 12),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              if (_cardCount > 0) ...[
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Semantics(
                                    button: true,
                                    label: 'Study Flashcards',
                                    child: ElevatedButton.icon(
                                      key: const Key('study_flashcards_button'),
                                      onPressed: _openStudyFlashcards,
                                      icon: const Icon(Icons.school_outlined, size: 18),
                                      label: Text('Study ($_cardCount)'),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppColors.primary,
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(vertical: 12),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        elevation: 0,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Offline status indicator banner
                    if (_isDownloaded)
                      Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 20),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.success.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.success.withOpacity(0.25),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.offline_pin,
                              color: AppColors.success,
                              size: 18,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Loaded from local copy. Available without wifi.',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: AppColors.textDark,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  if (_savedLocation != null && _savedLocation!.isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      'Saved to $_savedLocation',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textSecondary,
                                        fontWeight: FontWeight.w400,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                    // Content Section
                    Text(
                      'Study Content',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: context.textColor,
                      ),
                    ),
                    const SizedBox(height: 10),

                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: context.cardColor,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: context.borderColor),
                      ),
                      child: Text(
                        activeMaterial.content,
                        style: TextStyle(
                          fontSize: 15,
                          height: 1.65,
                          color: context.textColor,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ),

                    const SizedBox(height: 30),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildOfflineNoContentState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.border.withOpacity(0.3),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.wifi_off_rounded,
                size: 48,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Internet Connection Required',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.textDark,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            const Text(
              'This material has not been downloaded for offline reading. Please connect to the internet to view or download it.',
              style: TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  _isLoading = true;
                });
                _loadStatus();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
              child: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }
}
