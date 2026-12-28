import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../database/db_helper.dart';
import '../theme/app_theme.dart';
import '../utils/date_formatter.dart';

class NewEntryScreen extends StatefulWidget{
  const NewEntryScreen({super.key});

  State<NewEntryScreen> createState() => _NewEntryScreenState();
}

class _NewEntryScreenState extends State<NewEntryScreen>{
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _diaryController = TextEditingController();
  final ImagePicker _picker = ImagePicker();

  DateTime _selectedDate = DateTime.now();
  final List<String> _selectedPhotoPaths = [];
  bool _isSaving = false;

  static const int _maxPhotos = 10;

  @override
  void dispose(){
    _titleController.dispose();
    _diaryController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async{
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(1950),
      lastDate: DateTime.now(),
    );

    if(picked != null){
      setState((){
        _selectedDate = picked;
      });
    }
  }

  Future<void> _pickPhotos() async{
    final int remaining = _maxPhotos - _selectedPhotoPaths.length;
    if(remaining < 0) return; 

    final List<XFile> pickedImages = await _picker.pickMultiImage();
    if(pickedImages.isNotEmpty){
      setState((){
        final imagesToAdd = pickedImages.take(remaining).map((e)=>e.path);
        _selectedPhotoPaths.addAll(imagesToAdd);
      });
    }
  }

  void _removePhoto(int index){
    setState((){
      _selectedPhotoPaths.removeAt(index);
    });
  }

  Future<void> _handleSave() async{
    if(_isSaving) return;

    final String title = _titleController.text.trim();
    final String description = _diaryController.text.trim();

    if(title.isEmpty){
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a title for your day')),
      );
      return;
    }

    setState((){
      _isSaving = true;
    });

    await saveMemory(
      title: title,
      description: description,
      memoryDate: _selectedDate,
      tempPhotoPaths: _selectedPhotoPaths,
    );

    if(!mounted) return;

    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context){
    final String isoDate = _selectedDate.toIso8601String().split('T')[0];
    final int photoCount = _selectedPhotoPaths.length;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.warmCream,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,

        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new,
            size: 20,
            color: AppColors.deepNavy,
          ),
          onPressed: ()=> Navigator.pop(context),
        ),

        title: const Text(
          'New Entry',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.bold,
            color: AppColors.deepNavy,
          ),
        ),

        actions:[
          TextButton(
            onPressed: _isSaving ? null : _handleSave,
            child: const Text(
              'Save',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.warmGold,
              ),
            ),
          ),
        ],
      ),

      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(16, 8, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children:[
              //Title section
              const Text(
                'Title',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: AppColors.deepNavy,
                ),
              ),

              const SizedBox(height:8),

              TextField(
                controller: _titleController,
                textCapitalization: TextCapitalization.sentences,
                
                style: const TextStyle(
                  fontSize: 16,
                  color: AppColors.deepNavy,
                ),
                
                decoration:  InputDecoration(
                  hintText: 'A day worth remembering',
                  
                  hintStyle: TextStyle(
                    color: AppColors.deepNavy.withOpacity(0.45),
                  ),
                  
                  filled: true,
                  fillColor: AppColors.warmCream,
                  
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),

                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.softSand),
                  ),

                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: AppColors.deepNavy,
                      width: 1.5,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 18),

              //Diary section
              const Text(
                'Your Diary',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: AppColors.deepNavy,
                ),
              ),

              const SizedBox(height: 8),

              TextField(
                controller: _diaryController,
                textCapitalization: TextCapitalization.sentences,
                maxLines: 5,
                
                style: const TextStyle(
                  fontSize: 15,
                  height: 1.4,
                  color: AppColors.deepNavy,
                ),

                decoration: InputDecoration(
                  hintText: 'Write about your day',
                  hintStyle: TextStyle(
                    color: AppColors.deepNavy.withOpacity(0.45),
                  ),

                  filled: true,
                  fillColor: AppColors.warmCream,
                  contentPadding: const EdgeInsets.all(14),

                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.softSand),
                  ),

                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: AppColors.deepNavy,
                      width: 1.5,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 18),

              //When did it happen (date selection) section
              const Text(
                'When did it happen',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: AppColors.deepNavy,
                ),
              ),

              const SizedBox(height: 8),

              InkWell(
                onTap: _pickDate,
                borderRadius: BorderRadius.circular(12),

                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),

                  decoration: BoxDecoration(
                    color: AppColors.warmCream,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.softSand),                    
                  ),

                  child: Row(
                    children:[
                      const Icon(
                        Icons.calendar_today_outlined,
                        size: 20,
                        color: AppColors.deepNavy,
                      ),

                      const SizedBox(width: 12),

                      Expanded(
                        child: Text(
                          formatDisplayDate(isoDate),

                          style: const TextStyle(
                            fontSize: 15,
                            color: AppColors.deepNavy,
                          ),
                        ),
                      ),

                      Icon(
                        Icons.chevron_right,
                        color: AppColors.deepNavy.withOpacity(0.65),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 18),

              //Add photos section
              const Text(
                'Add Photos (Optional)',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: AppColors.deepNavy,
                ),
              ),

              const SizedBox(height: 10),

              SizedBox(
                height: 82,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: photoCount < _maxPhotos 
                    ? photoCount + 1
                    : _maxPhotos,
                  
                  separatorBuilder: (_, __) => SizedBox(width: 10),

                  itemBuilder: (context, index){
                    //Render the '+' add tile at the end when under 10 photos
                    if(index == photoCount && photoCount < _maxPhotos){
                      return InkWell(
                        onTap: _pickPhotos,
                        borderRadius: BorderRadius.circular(12),
                        
                        child: Container(
                          width: 82,
                          height: 82,
                          
                          decoration: BoxDecoration(
                            color:AppColors.warmCream,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.softSand),
                          ),

                          child: const Icon(
                            Icons.add,
                            size: 26,
                            color: AppColors.deepNavy,
                          ),
                        ),
                      );
                    }

                    //Render selected photo thumbnail with top-right 'X' button
                    return Stack(
                      clipBehavior: Clip.none,
                      children:[
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.file(
                            File(_selectedPhotoPaths[index]),
                            width: 82,
                            height: 82,
                            fit: BoxFit.cover,
                          ),
                        ),

                        Positioned(
                          top: 4,
                          right: 4,
                          child: GestureDetector(
                            onTap: ()=> _removePhoto(index),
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
                  },
                ),
              ),

              const SizedBox(height: 8),

              Text(
                '$photoCount ${photoCount == 1 ? 'photo' : 'photos'} selected • You can add up to $_maxPhotos',
                style: TextStyle(
                  fontSize: 12.5,
                  color: AppColors.deepNavy.withOpacity(0.75),
                ),
              ),

              const SizedBox(height: 24),

              //Bottom save entry button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.deepNavy,
                    foregroundColor: AppColors.warmCream,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),

                  onPressed: _isSaving ? null : _handleSave,

                  child: Text(
                    _isSaving ? 'Saving...' : 'Save Entry',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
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