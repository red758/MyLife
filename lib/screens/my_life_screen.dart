import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import '../database/db_helper.dart';
import '../theme/app_theme.dart';
import '../utils/date_formatter.dart';
import 'memory_detail_screen.dart';

class MyLifeScreen extends StatefulWidget{
  final int refreshTrigger;
  final VoidCallback onDataChanged;

  const MyLifeScreen({
    super.key,
    required this.refreshTrigger,
    required this.onDataChanged,
  });

  @override
  State<MyLifeScreen> createState() => _MyLifeScreenState();
}

class _MyLifeScreenState extends State<MyLifeScreen>{
  final TextEditingController _searchController= TextEditingController();
  Timer? _debounceTimer;

  int _selectedYear = DateTime.now().year;
  int _selectedMonth = DateTime.now().month;
  List<int> _availableYears = [DateTime.now().year];
  List<Map<String, dynamic>> _memories = [];

  bool _isLoading = true;
  bool _isSearching = false;

  @override
  void initState(){
    super.initState();
    _initScreen();
  }

  @override
  void didUpdateWidget(covariant MyLifeScreen oldWidget){
    super.didUpdateWidget(oldWidget);
    if(oldWidget.refreshTrigger != widget.refreshTrigger){
      _refreshCurrentView();
    }
  }

  @override
  void dispose(){
    _debounceTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _initScreen() async{
    final years = await getAvailableYears();
    setState((){
      _availableYears = years;
      if(!_availableYears.contains(_selectedYear)){
        _selectedYear = _availableYears.first;
      }
    });
    
    await _loadMonthMemories();
  }

  Future<void> _loadMonthMemories() async{
    setState(() => _isLoading = true);
    final data = await getMemoriesByYearAndMonth(_selectedYear, _selectedMonth);
    if(!mounted) return;

    setState((){
      _memories = data;
      _isLoading = false;
    });
  }

  Future<void> _refreshCurrentView() async{
    final years = getAvailableYears();
    setState((){
      _availableYears = years;
    });

    if(_isSearching && _searchController.text.trim().isNotEmpty){
      final results = await searchMemories(_searchController.text);
      if(!mounted) return;
      setState(() => _memories = results);
    } else if(!_isSearching){
      await _loadMonthMemories();
    }
  }

  void _startSearch(){
    setState((){
      _isSearching = true;
      _memories = [];
      _isLoading = false;
    });
  }

  void _closeSearch(){
    _debounceTimer?.cancel();
    _searchController.clear();
    setState((){
      _isSearching = false;
    });
    _loadMonthMemories();
  }

  void _onSearchChanged(String value){
    _debounceTimer?.cancel();
    final trimmed = value.trim();

    if(trimmed.isEmpty){
      setState((){
        _memories = [];
        _isLoading = false;
      });
      return;
    }

    setState(() => _isLoading = true);

    _debounceTimer = Timer(const Duration(milliseconds: 300), () async{
      final results = await searchMemories(trimmed);
      if(!mounted) return;
      setState((){
        _memories = results;
        _isLoading = false;
      });
    });
  }

  @override
  Widget build(BuildContext context){
    final String monthTitle = '${getMonthName(_selectedMonth)} $_selectedYear';
    final int entryCount = _memories.length;

    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children:[
            //Header of top
            SizedBox(
              height: 48,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'My Life',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: AppColors.deepNavy,
                    ),
                  ),

                  if(!_isSearching)
                    IconButton(
                      icon: const Icon(
                        Icons.search,
                        size: 26,
                        color: AppColors.deepNavy,
                      ),
                      onPressed: _startSearch,
                    ),
                ],
              ),
            ),

            const SizedBox(height: 4),

            //Area for filter pills and search bar
            SizedBox(
              height: 46,
              child: _isSearching
                //The search field
                ? Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  
                  decoration: BoxDecoration(
                    color: AppColors.warmCream,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.softSand),
                  ),
                  
                  child: Row(
                    children: [
                      Icon(
                        Icons.search,
                        size: 20,
                        color: AppColors.deepNavy.withOpacity(0.60),
                      ),

                      const SizedBox(width: 10),

                      Expanded(
                        child: TextField(
                          controller: _searchController,
                          autofocus: true,
                          onChanged: _onSearchChanged,
                          style: const TextStyle(
                            fontSize: 15,
                            color: AppColors.deepNavy,
                          ),
                          decoration: InputDecoration(
                            hintText: 'Search titles or diary notes...',
                            hintStyle: TextStyle(
                              color: AppColors.deepNavy.withOpacity(0.45),
                            ),
                            border: InputBorder.none,
                            isDense: true,
                          ),
                        ),
                      ),

                      IconButton(
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        icon: const Icon(
                          Icons.close,
                          size: 20,
                          color: AppColors.deepNavy,
                        ),
                        onPressed: _closeSearch,
                      ),
                    ],
                  ),
                )

                //The date and year filter
                : Row(
                  children: [
                    _buildFilterPill(
                      icon: Icons.calendar_today_outlined,
                      
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<int>(
                          value: _selectedYear,
                          
                          isDense: true,
                          
                          icon: const Icon(
                            Icons.keyboard_arrow_down,
                            size: 18,
                            color: AppColors.deepNavy,
                          ),

                          dropdownColor: AppColors.warmCream,

                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.deepNavy,
                          ),

                          items: _availableYears.map((year){
                            return DropdownMenuItem<int>(
                              value: year,
                              child: Text('$year'),
                            );
                          }).toList(),

                          onChanged: (val){
                            if(val != null && val != _selectedYear){
                              setState(() => _selectedYear = val);
                              _loadMonthMemories();
                            }
                          },
                        ),
                      ),
                    ),

                    const SizedBox(width: 12),

                    _buildFilterPill(
                      icon: Icons.date_range_outlined,

                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<int>(
                          value: _selectedMonth,

                          isDense: true,

                          icon: const Icon(
                            Icons.keyboard_arrow_down,
                            size: 18,
                            color: AppColors.deepNavy,
                          ),

                          dropdownColor: AppColors.warmCream,

                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.deepNavy,
                          ),

                          items: List.generate(12, (index){
                            final monthNum = index + 1;
                            return DropdownMenuItem<int>(
                              value: monthNum,
                              child: Text(getMonthName(monthNum)),
                            );
                          }),

                          onChanged: (val){
                            if(val != null && val != _selectedMonth){
                              setState(() => _selectedMonth = val);
                              _loadMonthMemories();
                            }
                          },
                        ),
                      ),
                    ),
                  ],
                ),
            ),

            const SizedBox(height: 18),

            //Date Header (formatted month + year)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _isSearching ? 'Search Results' : monthTitle,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppColors.deepNavy,
                  ),
                ),

                Text(
                  '$entryCount ${entryCount == 1 ? 'entry' : 'entries'}',
                  style: TextStyle(
                    fontSize: 14,
                    color: AppColors.deepNavy.withOpacity(0.75),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            //List view builder
            Expanded(
              child: _isLoading
                ? const Center(
                  child: CircularProgressIndicator(
                    color: AppColors.deepNavy,
                  ),
                )
                : _memories.isEmpty
                    ? Center(
                      child: Text(
                        _isSearching 
                          ? (_searchController.text.trim().isEmpty
                              ? 'Type a keyword to search you memories.'
                              : 'No matching memories found'
                            )
                          : 'No memories recorded for $monthTitle',

                        style: TextStyle(
                          fontSize: 15,
                          color: AppColors.deepNavy.withOpacity(0.65),
                        ),
                      ),
                    )
                    : ListView.builder(
                        padding: const EdgeInsets.only(bottom: 24),
                        itemCount: _memories.length,
                        itemBuilder: (context, index){
                          return _buildTimelineCard(_memories[index]);
                        },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}