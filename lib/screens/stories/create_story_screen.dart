import 'dart:io';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../services/supabase_service.dart';
import '../../store/app_state.dart';
import '../../theme/app_theme.dart';
import '../../utils/prompts.dart';
import '../../widgets/shared_widgets.dart';

class CreateStoryScreen extends StatefulWidget {
  const CreateStoryScreen({super.key});
  @override
  State<CreateStoryScreen> createState() => _CreateStoryScreenState();
}

class _CreateStoryScreenState extends State<CreateStoryScreen> {
  final _titleCtrl = TextEditingController();
  final _promptCtrl = TextEditingController();
  final _contentCtrl = TextEditingController();
  final _tagCtrl = TextEditingController();

  List<String> _tags = [];
  File? _imageFile;
  bool _loading = false;
  List<String> _suggestedPrompts = StoryPrompts.getRandom(3);

  @override
  void dispose() {
    _titleCtrl.dispose();
    _promptCtrl.dispose();
    _contentCtrl.dispose();
    _tagCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
        source: ImageSource.gallery, maxWidth: 1200, imageQuality: 85);
    if (picked != null) setState(() => _imageFile = File(picked.path));
  }

  void _addTag() {
    final tag = _tagCtrl.text.trim().toLowerCase();
    if (tag.isNotEmpty && !_tags.contains(tag) && _tags.length < 8) {
      setState(() {
        _tags.add(tag);
        _tagCtrl.clear();
      });
    }
  }

  Future<void> _submit() async {
    if (_titleCtrl.text.trim().isEmpty) {
      _snack('Please add a title');
      return;
    }
    if (_contentCtrl.text.trim().isEmpty) {
      _snack('Please write your story');
      return;
    }
    final appState = context.read<AppState>();
    final family = appState.family;
    final userId = appState.user?.id;
    if (family == null || userId == null) {
      _snack('You need to be in a family first');
      return;
    }

    setState(() => _loading = true);
    try {
      final story = await SupabaseService.createStory(
        familyId: family.id,
        authorId: userId,
        title: _titleCtrl.text.trim(),
        prompt: _promptCtrl.text.trim().isEmpty
            ? null
            : _promptCtrl.text.trim(),
        content: _contentCtrl.text.trim(),
        tags: _tags,
      );

      if (_imageFile != null) {
        await SupabaseService.uploadStoryImage(story.id, _imageFile!);
      }

      await appState.refreshProfile();
      if (mounted) {
        _snack('Story shared! 🎉 +20 points');
        context.pop();
        context.push('/stories/${story.id}');
      }
    } catch (e) {
      if (mounted) _snack('Failed to share story: ${e.toString()}');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _snack(String msg) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(msg)));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(
        title: const Text('Share a Story'),
        backgroundColor: AppColors.cream,
        elevation: 0,
        actions: [
          TextButton(
            onPressed: _loading ? null : _submit,
            child: _loading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: AppColors.warmOrange))
                : const Text('Share',
                    style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.warmOrange,
                        fontSize: 16)),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image picker
            GestureDetector(
              onTap: _pickImage,
              child: Container(
                height: 180,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: AppColors.creamDark,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                      color: AppColors.creamDarker,
                      width: 2,
                      style: BorderStyle.solid),
                ),
                clipBehavior: Clip.antiAlias,
                child: _imageFile != null
                    ? Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.file(_imageFile!, fit: BoxFit.cover),
                          Positioned(
                            top: 8,
                            right: 8,
                            child: GestureDetector(
                              onTap: () =>
                                  setState(() => _imageFile = null),
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: Colors.black54,
                                  borderRadius:
                                      BorderRadius.circular(20),
                                ),
                                child: const Icon(Icons.close,
                                    color: Colors.white, size: 18),
                              ),
                            ),
                          ),
                        ],
                      )
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          Icon(Icons.add_photo_alternate_outlined,
                              size: 40, color: AppColors.textMuted),
                          SizedBox(height: 8),
                          Text('Add a cover photo (optional)',
                              style: TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 14)),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 20),

            // Prompt suggestions
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text('💡 Need inspiration?',
                            style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                                fontFamily: 'Georgia')),
                        const Spacer(),
                        TextButton(
                          onPressed: () => setState(() =>
                              _suggestedPrompts =
                                  StoryPrompts.getRandom(3)),
                          style: TextButton.styleFrom(
                              padding: EdgeInsets.zero,
                              minimumSize: Size.zero,
                              tapTargetSize:
                                  MaterialTapTargetSize.shrinkWrap),
                          child: const Text('Refresh',
                              style: TextStyle(fontSize: 12)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ..._suggestedPrompts.asMap().entries.map((e) =>
                        GestureDetector(
                          onTap: () {
                            setState(() =>
                                _promptCtrl.text = e.value);
                            _snack('Prompt applied!');
                          },
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.cream,
                              borderRadius:
                                  BorderRadius.circular(10),
                              border: Border.all(
                                  color: AppColors.creamDarker),
                            ),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 10,
                                  backgroundColor:
                                      AppColors.warmOrange,
                                  child: Text('${e.key + 1}',
                                      style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 10,
                                          fontWeight:
                                              FontWeight.w700)),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(e.value,
                                      style: const TextStyle(
                                          fontSize: 13,
                                          color:
                                              AppColors.textSecondary,
                                          height: 1.4)),
                                ),
                              ],
                            ),
                          ),
                        )),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Form fields
            TextField(
              controller: _promptCtrl,
              decoration: const InputDecoration(
                labelText: 'Story Prompt (optional)',
                hintText: 'What inspired this story?',
                prefixIcon: Icon(Icons.edit_outlined),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _titleCtrl,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Story Title *',
                hintText: 'Give your story a title…',
                prefixIcon: Icon(Icons.title),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _contentCtrl,
              maxLines: 12,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Your Story *',
                hintText:
                    'Tell your story here… share the details, the feelings, the memories that matter.',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 8),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: _contentCtrl,
              builder: (_, value, __) => Align(
                alignment: Alignment.centerRight,
                child: Text(
                  '${value.text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length} words',
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textMuted),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Tags
            const Text('Tags',
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ..._tags.map((t) => TagChip(
                    tag: t,
                    onRemove: () =>
                        setState(() => _tags.remove(t)))),
                SizedBox(
                  width: 140,
                  child: TextField(
                    controller: _tagCtrl,
                    onSubmitted: (_) => _addTag(),
                    decoration: const InputDecoration(
                      hintText: 'Add tag…',
                      contentPadding: EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      isDense: true,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'Press enter to add a tag. e.g. childhood, recipe, travel',
              style:
                  TextStyle(fontSize: 11, color: AppColors.textMuted),
            ),
            const SizedBox(height: 32),

            // Tips
            Card(
              color: AppColors.forestGreen.withOpacity(0.06),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('✍️ Writing Tips',
                        style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                            fontFamily: 'Georgia')),
                    const SizedBox(height: 10),
                    ...[
                      'Include specific details — dates, places, names',
                      'Share how you felt, not just what happened',
                      'Even small moments make wonderful stories',
                      'Add a photo to bring your story to life',
                    ].map((tip) => Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              const Text('✓ ',
                                  style: TextStyle(
                                      color: AppColors.forestGreen,
                                      fontWeight: FontWeight.w700)),
                              Expanded(
                                  child: Text(tip,
                                      style: const TextStyle(
                                          fontSize: 13,
                                          color:
                                              AppColors.textSecondary,
                                          height: 1.4))),
                            ],
                          ),
                        )),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}
