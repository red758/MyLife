import 'dart:io';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import '../database/db_helper.dart';
import '../theme/app_theme.dart';
import '../utils/date_formatter.dart';

class MemoryDetailScreen extends StatefulWidget{
  final int memoryId;

  const MemoryDetailScreen({super.key, required this.memoryId});

  @override
  State<MemoryDetailScreen> createState() => _MemoryDetailScreenState();
}

class _MemoryDetailScreenState extends State<MemoryDetailScreen>{
  
  final PageController _heroPageController = PageController();
  
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();

  final ImagePicker _picker = ImagePicker();

  Timer? _autoSlideTimer;
  Map<String, dynamic>? _memory;
  
  bool _isLoading = true;
  bool _isEditing = false;
  bool _isSaving = false;
  bool _wasModified = false;

  int _activeHeroIndex = 0;
  List<String> _editablePhotos = [];

  static const int _maxPhotos = 10;

  @override
  void initState(){
    super.initState();
    _loadMemory();
  } 

  @override
  void dispose(){
    _autoSlideTimer?.cancel();
    _heroPageController.dispose();
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _loadMemory() async{
    try{
      final data = await getMemoryById(widget.memoryId);
      if(!mounted) return;

      setState((){
        _memory = data;
        _isLoading = false;

        if(data != null){
          _titleController.text = data['title'] ?? '';
          _descriptionController.text = data['description'] ?? '';
          _editablePhotos = List<String>.from(data['photos']);
        }
      });

      _startAutoSlideTimer();
    } catch(e){
      debugPrint('Error loading memory: $e');
      if(!mounted) return;
      setState((){
        _isLoading = false;
      });
    }
  }

  void _startAutoSlideTimer(){
    _autoSlideTimer?.cancel();
    if(_memory == null) return;

    final List<String> photos = List<String>.from(_memory!['photos']);
    if(photos.length <= 1) return;

    _autoSlideTimer = Timer.periodic(const Duration(seconds: 4), (_){
      if(!mounted || !_heroPageController.hasClients || _isEditing) return;

      final int nextPage = (_activeHeroIndex + 1) % photos.length;

      _heroPageController.animateToPage(
        nextPage,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeInOut,
      );
    });
  }

  void _enterEditMode(){
    _autoSlideTimer?.cancel();

    setState((){
      _isEditing = true;
      _titleController.text = _memory!['title'] ?? '';
      _descriptionController.text = _memory!['description'] ?? '';
      _editablePhotos = List<String>.from(_memory!['photos']);
    });
  }

  void _cancelEditMode(){
    setState((){
      _isEditing = false;
      _titleController.text = _memory!['title'] ?? '';
      _descriptionController.text = _memory!['description'] ?? '';
      _editablePhotos = List<String>.from(_memory!['photos']);
    });

    _startAutoSlideTimer();
  }

  Future<void> _pickMorePhotos() async{
    final int remaining = _maxPhotos - _editablePhotos.length;

    if(remaining <= 0) return;

    final List<XFile> picked = await _picker.pickMultiImage();
    if(picked.isNotEmpty){
      setState((){
        _editablePhotos.addAll(picked.take(remaining).map((e)=> e.path));
      });
    }
  }

  void _removeEditablePhoto(int index){
    setState((){
      _editablePhotos.removeAt(index);
    });
  }

  Future<void> _saveEdits() async{
    if(_isSaving) return;

    final String newTitle = _titleController.text.trim();
    final String newDescription = _descriptionController.text.trim();

    if(newTitle.isEmpty){
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Title cannot be empty')),
      );
      return;
    }

    setState((){
      _isSaving = true;
    });

    try{
      await updateMemory(
        id: widget.memoryId, 
        title: newTitle, 
        description: newDescription, 
        currentPhotoPaths: _editablePhotos,
      );

      _wasModified = true;
      _activeHeroIndex = 0;

      if(!mounted) return;

      setState((){
        _isEditing = false;
      });

      await _loadMemory();
    } catch(e){
      debugPrint('Error updating memory: $e');
      if(!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save changes')),
      );
    } finally {
      if(mounted){
        setState((){
          _isSaving = false;
        });
      }
    }
  }

  void _openPhotoViewer(List<String> photos, int initialIndex){
    if(photos.isEmpty) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => _FullScreenPhotoViewer(
          photos: photos,
          initialIndex: initialIndex,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context){
    if(_isLoading){
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: AppColors.deepNavy),
        )
      );
    }

    if(_memory == null){
      return Scaffold(
        appBar: AppBar(backgroundColor: AppColors.warmCream, elevation: 0),
        body: const Center(
          child: Text('Memory not found'),
        )
      );
    }

    final List<String> savedPhotos = List<String>.from(_memory!['photos']);
    final String formattedDate = formatDisplayDate(_memory!['date']);
    final String createdIso = (_memory!['created_at'] as String).split('T')[0];
    final String savedOnDate = formatDisplayDate(createdIso);
    final String description = (_memory!['description'] as String).trim();

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _){
        if(didPop) return;
        Navigator.pop(context, _wasModified);
      },

      child: Scaffold(
        body: Column(
          children:[
            //Scrollable content (hero + title + photos + description)
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [
                    //Top hero section
                    SizedBox(
                      height: 250,
                      width: double.infinity,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          if(savedPhotos.isEmpty) Container(color: AppColors.beetroot)
                          else
                            PageView.builder(
                              controller: _heroPageController,
                              itemCount: savedPhotos.length,
                              
                              onPageChanged: (index){
                                setState((){
                                  _activeHeroIndex = index;
                                });
                                //Reset auto slide timer when manual slide is done
                                _startAutoSlideTimer();
                              },

                              itemBuilder: (context, index){
                                return GestureDetector(
                                  onTap: () => _openPhotoViewer(savedPhotos, index),

                                  child: Image.file(
                                    File(savedPhotos[index]),
                                    fit: BoxFit.cover,
                                  ),
                                );
                              },
                            ),

                          //Top dark gradient for icons to appear properly
                          Positioned(
                            top: 0,
                            left: 0,
                            right: 0,
                            height: 120,
                            child: IgnorePointer(
                              child: Container(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors:[
                                      Colors.black.withOpacity(0.6),
                                      Colors.transparent,
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),

                          //Top action row
                          SafeArea(
                            bottom: false,
                            child: Padding(
                              padding: const EdgeInsets.only(
                                top: 8,
                                left: 8,
                                right: 12,
                              ),
                              child: Align(
                                alignment: Alignment.topCenter,
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    IconButton(
                                      icon: Icon(
                                        _isEditing ? Icons.close : Icons.arrow_back,
                                        color: Colors.white,
                                      ),
                                      onPressed: (){
                                        if(_isEditing){
                                          _cancelEditMode();
                                        } else{
                                          Navigator.pop(context, _wasModified);
                                        } 
                                      },
                                    ),

                                    if(_isEditing)
                                      TextButton(
                                        onPressed: _isSaving ? null : _saveEdits,
                                        child: Text(
                                          _isSaving ? 'Saving...' : 'Save',
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            color: AppColors.warmGold,
                                          ),
                                        ),
                                      )
                                    else
                                      IconButton(
                                        icon: const Icon(
                                          Icons.edit_outlined,
                                          color: Colors.white,
                                        ),
                                        onPressed: _enterEditMode,
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),

                          //Bottom of hero section dots indicator
                          if(savedPhotos.length > 1 && !_isEditing)
                            Positioned(
                              bottom: 12,
                              left: 0,
                              right: 0,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: List.generate(savedPhotos.length, (index){
                                  final bool isActive = index == _activeHeroIndex;
                                  return Container(
                                    margin: const EdgeInsets.symmetric(horizontal: 3,),
                                    width: isActive ? 8 : 6,
                                    height: isActive ? 8 : 6,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: isActive ? Colors.white : Colors.white.withOpacity(0.5),
                                    ),
                                  );
                                }),
                              ),
                            ),
                        ],
                      ),
                    ),

                    //Body of page
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18,18,18,24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          //Date label
                          Text(
                            formattedDate.toUpperCase(),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.6,
                              color: AppColors.deepNavy.withOpacity(0.65),
                            ),
                          ),

                          const SizedBox(height: 6),

                          //Title (view & edit mode)
                          if(_isEditing)
                            TextField(
                              controller: _titleController,
                              textCapitalization: TextCapitalization.sentences,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: AppColors.deepNavy,
                              ),
                              decoration: InputDecoration(
                                filled: true,
                                fillColor: AppColors.warmCream,
                                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12,),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: const BorderSide(
                                    color: AppColors.softSand,
                                  ),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: const BorderSide(
                                    color: AppColors.softSand,
                                  ),
                                ),
                              ),
                            )
                          else
                            Text(
                              _memory!['title'],
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: AppColors.deepNavy,
                              ),
                            ),

                          //Photos section (horizontal)
                          if(_isEditing) ...[
                            const SizedBox(height: 18),
                            Text(
                              'Photos (${_editablePhotos.length}/$_maxPhotos)',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: AppColors.deepNavy,
                              ),
                            ),

                            const SizedBox(height: 10),

                            //Multi row grid arrangement for photos in edit view
                            Wrap(
                              spacing: 10,
                              runSpacing: 10,
                              children:[
                                ...List.generate(_editablePhotos.length, (index){
                                  return Stack(
                                    children:[
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(10),
                                        child: Image.file(
                                          File(_editablePhotos[index]),
                                          width: 82,
                                          height: 82,
                                          fit: BoxFit.cover,
                                        ),
                                      ),

                                      Positioned(
                                        top:4,
                                        right:4,
                                        child: GestureDetector(
                                          onTap: () => _removeEditablePhoto(index),
                                          child: Container(
                                            width: 20,
                                            height: 20,
                                            decoration: const BoxDecoration(
                                              color: AppColors.deepNavy,
                                              shape: BoxShape.circle,
                                            ),

                                            child: const Icon(
                                              Icons.close,
                                              size: 13,
                                              color: AppColors.warmCream,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  );
                                }),

                                if(_editablePhotos.length < _maxPhotos)
                                  InkWell(
                                    onTap: _pickMorePhotos,
                                    borderRadius: BorderRadius.circular(10),
                                    child: Container(
                                      width: 82,
                                      height: 82,
                                      decoration: BoxDecoration(
                                        color: AppColors.warmCream,
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: AppColors.softSand
                                        ),
                                      ),
                                      child: const Icon(
                                        Icons.add,
                                        size: 26,
                                        color: AppColors.deepNavy,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ] else if (savedPhotos.isNotEmpty) ...[

                            const SizedBox(height: 16),
                            
                            //Responsive screen width so elements and final arrow add dynamically as per screen
                            LayoutBuilder(
                              builder: (context, constraints){
                                const double thumbWidth = 86;
                                const double spacing = 10;
                                const double arrowSlot = 36;

                                final double availableForThumbs = constraints.maxWidth - arrowSlot;
                                final int maxFit = ((availableForThumbs + spacing) / (thumbWidth + spacing)).floor().clamp(1, savedPhotos.length);

                                return Row(
                                  children: [
                                    for (int i = 0; i < maxFit; i++) ...[
                                      GestureDetector(
                                        onTap: () => _openPhotoViewer(savedPhotos, i),
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.circular(10),
                                          child: Image.file(
                                            File(savedPhotos[i]),
                                            width: thumbWidth,
                                            height: 76,
                                            fit: BoxFit.cover,
                                          ),
                                        ),
                                      ),

                                      if(i < maxFit-1)
                                        const SizedBox(width: spacing),
                                    ],
                                      const Spacer(),
                                      SizedBox(
                                        width: 28,
                                        height: 28,
                                        child: IconButton(
                                          padding: EdgeInsets.zero,
                                          icon: Icon(
                                            Icons.chevron_right,
                                            color: AppColors.deepNavy.withOpacity(0.7),
                                          ),
                                          onPressed: () => _openPhotoViewer(savedPhotos, 0),
                                        ),
                                      ),
                                  ],
                                );
                              },
                            ),
                          ],

                          const SizedBox(height: 20),

                          //What happened section(description)
                          const Text(
                            'What happened',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: AppColors.deepNavy,
                            ),
                          ),

                          const SizedBox(height: 8),

                          if(_isEditing)
                            TextField(
                              controller: _descriptionController,
                              maxLines: 6,
                              textCapitalization: TextCapitalization.sentences,
                              style: const TextStyle(
                                fontSize: 15,
                                height: 1.5,
                                color: AppColors.deepNavy,
                              ),
                              decoration: InputDecoration(
                                filled: true,
                                fillColor: AppColors.warmCream,
                                contentPadding: const EdgeInsets.all(14),
                                
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: const BorderSide(
                                    color: AppColors.softSand,
                                  ),
                                ),

                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: const BorderSide(
                                    color: AppColors.softSand,
                                  ),
                                ),
                              ),
                            )
                          else
                            Text(
                              description.isEmpty ? 'No notes written for this memory' : description,
                              style: TextStyle(
                                fontSize: 15,
                                height: 1.5,
                                color: AppColors.deepNavy.withOpacity(0.85),
                              ),
                            ),
                        ],
                      ), 
                    ),
                  ],
                ),
              ),
            ),

            //Bottom footer
            Container(
              decoration: const BoxDecoration(
                color: AppColors.warmCream,
                border: Border(
                  top: BorderSide(color: AppColors.softSand),
                ),
              ),
              child: SafeArea(
                top: false,
                bottom: true,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),

                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,

                    children:[
                      Text(
                        'Saved on $savedOnDate',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.deepNavy.withOpacity(0.75),
                        ),
                      ),

                      Text(
                        savedPhotos.isEmpty ? 'No Photos' : '${savedPhotos.length} ${savedPhotos.length == 1 ? 'photo' : 'photos'}',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.deepNavy.withOpacity(0.85),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

//Screen 6 to view photos in full screen
class _FullScreenPhotoViewer extends StatefulWidget{
  final List photos;
  final int initialIndex;

  const _FullScreenPhotoViewer({
    required this.photos,
    required this.initialIndex,
  });

  @override
  State <_FullScreenPhotoViewer> createState() => _FullScreenPhotoViewerState();
}

class _FullScreenPhotoViewerState extends State<_FullScreenPhotoViewer> {
  late PageController _pageController;
  late int _currentIndex;

  @override
  void initState(){
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose(){
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context){
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),

        centerTitle: true,

        title: Text(
          '${_currentIndex + 1} of ${widget.photos.length}',
          style: const TextStyle(color: Colors.white, fontSize: 16),
        ),
      ),

      body: Column(
        children:[
          Expanded(
            child: PageView.builder(
              controller: _pageController,
              itemCount: widget.photos.length,
              onPageChanged: (index){
                setState((){
                  _currentIndex = index;
                });
              },
              itemBuilder: (context, index){
                return InteractiveViewer(
                  child: Center(
                    child: Image.file(
                      File(widget.photos[index]),
                      fit: BoxFit.contain,
                    ),
                  ),
                );
              },
            ),
          ),

          if (widget.photos.length > 1)
            SafeArea(
              top: false,
              child: const Padding(
                padding: EdgeInsets.only(bottom: 18),
                child: Text(
                  'Swipe to see more photos',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ),
            ),
        ],
      ),

    );
  }
}