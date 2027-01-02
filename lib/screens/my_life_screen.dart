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

}