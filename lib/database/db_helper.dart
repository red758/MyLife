import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

//Open or create the database and its tables
Future<Database> openMyDatabase() async{
  final folder = await getDatabasesPath();
  final path = p.join(folder, 'my_life.db');

  return openDatabase(
    path,
    version: 1,
    onCreate: (db, version) async{
      await db.execute('''
        create table memories(
          id integer primary key autoincrement,
          title text not null,
          description text,
          date text not null,
          year integer not null,
          month integer not null,
          day integer not null,
          created_at text not null,
          updated_at text not null
        )  
      ''');

      await db.execute('''
        create table memory_photos(
          id integer primary key autoincrement,
          memory_id integer not null,
          file_path text not null,
          sort_order integer not null
        )
      ''');
    }
  );
}

//Copy 1 photo at a time into apps permanent folder
Future<String> copyPhotoToAppFolder(String tempPath) async{
  final appFolder = await getApplicationDocumentsDirectory();
  final fileName = 'img_${DateTime.now().microsecondsSinceEpoch}.jpg';
  final newPath = p.join(appFolder.path, fileName);

  final savedFile = await File(tempPath).copy(newPath);
  return savedFile.path;
}

//Copy photos first, then save data in both tables safely in a single transaction
Future<void> saveMemory({
  required String title,
  required String description,
  required DateTime memoryDate,
  required List<String> tempPhotoPaths,
}) async{
  final List<String> savedPhotoPaths=[];
  for (String tempPath in tempPhotoPaths){
    final permanentPath = await copyPhotoToAppFolder(tempPath);
    savedPhotoPaths.add(permanentPath);
  }

  final db = await openMyDatabase();
  final now = DateTime.now().toIso8601String();

  await db.transaction((txn) async{
    final memoryId = await txn.insert('memories', {
      'title': title,
      'description': description,
      'date': memoryDate.toIso8601String().split('T')[0],
      'year': memoryDate.year,
      'month': memoryDate.month,
      'day': memoryDate.day,
      'created_at': now,
      'updated_at': now,
    });

    for (int i=0; i<savedPhotoPaths.length; i++){
      await txn.insert('memory_photos',{
        'memory_id': memoryId,
        'file_path': savedPhotoPaths[i],
        'sort_order': i,
      });
    }
  });
}

//Fetch the latest 10 memories for recently added section in homeScreen
Future<List<Map<String, dynamic>>> getRecentlyAdded() async{
  final db = await openMyDatabase();
  
  final memories = await db.query(
    'memories',
    orderBy: 'created_at desc, id desc',
    limit: 10,
  );

  final List<Map<String, dynamic>> finalResult=[];

  for (var memory in memories){
    final id = memory['id'];

    final photos = await db.query(
      'memory_photos',
      where: 'memory_id = ?',
      whereArgs: [id],
      orderBy: 'sort_order asc',
    );

    String? coverPhoto;

    if(photos.isNotEmpty){
      coverPhoto = photos[0]['file_path'] as String;
    }

    finalResult.add({
      'id': id,
      'title': memory['title'],
      'description': memory['description'] ?? '',
      'date': memory['date'],
      'image': coverPhoto,
    });
  }

  return finalResult;
}

//Get memory by id
Future<Map<String, dynamic>?> getMemoryById(int id) async{
  final db = await openMyDatabase();

  final memories = await db.query(
    'memories',
    where: 'id = ?',
    whereArgs: [id],
    limit: 1,
  );

  if(memories.isEmpty) return null;

  final photos = await db.query(
    'memory_photos',
    where: 'memory_id = ?',
    whereArgs: [id],
    orderBy: 'sort_order asc',
  );

  final List<String> photoPaths = photos.map((row) => row['file_path'] as String).toList();

  return{
    'id': memories[0]['id'],
    'title': memories[0]['title'],
    'description': memories[0]['description'] ?? '',
    'date': memories[0]['date'],
    'created_at': memories[0]['created_at'],
    'photos': photoPaths,
  };
}

//Update memory by id
Future<void> updateMemory({
  required int id,
  required String title,
  required String description,
  required List<String> currentPhotoPaths,
}) async{

  final appFolder = await getApplicationDocumentsDirectory();
  final List<String> finalPhotoPaths = [];
  
  for(String path in currentPhotoPaths){
    //Only copying new picked photos that arent in app storage
    if(path.startsWith(appFolder.path)){
      finalPhotoPaths.add(path);
    } else {
      final permanentPath = await copyPhotoToAppFolder(path);
      finalPhotoPaths.add(permanentPath);
    }
  }

  final db = await openMyDatabase();
  final now = DateTime.now().toIso8601String();

  await db.transaction((txn) async{
    await txn.update(
      'memories',
      {
        'title': title,
        'description': description,
        'updated_at': now,
      },
      where: 'id = ?',
      whereArgs: [id],
    );

    await txn.delete(
      'memory_photos',
      where: 'memory_id = ?',
      whereArgs: [id],
    );

    for(int i = 0; i < finalPhotoPaths.length; i++){
      await txn.insert(
        'memory_photos',
        {
          'memory_id': id,
          'file_path': finalPhotoPaths[i],
          'sort_order': i,
        }
      );
    }
  }); 
}


Future<List<Map<String, dynamic>>> _attachCoverAndCount(Database db, List<Map<String, dynamic>> memories) async{
  final List<Map<String, dynamic>> result = [];

  for(var memory in memories){
    final int id = memory['id'] as int;

    final photos = await db.query(
      'memory_photos',
      where: 'memory_id = ?',
      whereArgs: [id],
      orderBy: 'sort_order asc',
    );

    result.add({
      'id': id,
      'title': memory['title'],
      'description': memory['description'] ?? '',
      'date': memory['date'],
      'year': memory['year'],
      'month': memory['month'],
      'day': memory['day'],
      'image': photos.isNotEmpty ? photos[0]['file_path'] as String : null,
      'photoCount': photos.length,
    });
  }
  return result;
}

List<int> getAvailableYears(){
  final int currentYear = DateTime.now().year;
  const int startYear = 1950;

  return List.generate(
    currentYear - startYear + 1,
    (index) => currentYear - index,
  );
}

Future<List<Map<String, dynamic>>> getMemoriesByYearAndMonth(int year, int month) async{
  final db = await openMyDatabase();

  final memories = await db.query(
    'memories',
    where: 'year = ? AND month = ?',
    whereArgs: [year, month],
    orderBy: 'day DESC, id DESC',
  );

  return _attachCoverAndCount(db, memories);
}

Future<List<Map<String, dynamic>>> searchMemories(String query) async{
  final db = await openMyDatabase();
  final clean = query.trim();
  if(clean.isEmpty) return [];

  final memories = await db.query(
    'memories',
    where: 'title LIKE ? OR description LIKE ?',
    whereArgs: ['%$clean%', '%$clean%'],
    orderBy: 'year DESC, month DESC, day DESC, id DESC',
  );

  return _attachCoverAndCount(db, memories);
}