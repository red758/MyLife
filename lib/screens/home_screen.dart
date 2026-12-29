import 'package:flutter/material.dart';
import 'package:my_life/screens/memory_detail_screen.dart';
import '../database/db_helper.dart';
import '../theme/app_theme.dart';
import '../widgets/memory_card.dart';
import '../utils/date_formatter.dart';
import 'new_entry_screen.dart';

class HomeScreen extends StatefulWidget{
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState()=>_HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>{
  List<Map<String, dynamic>> recentMemories=[];

  @override
  void initState(){
    super.initState();
    loadData();
  }

  Future<void> loadData() async{
    final data = await getRecentlyAdded();
    setState((){
      recentMemories=data;
    });
  }

  @override
  Widget build(BuildContext context){
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children:[
            //To hero image and card of new entry
            Stack(
              children:[
                SizedBox(
                  height:230,
                  width:double.infinity,

                  //To stack hero image, with black gradient, and text
                  child:Stack(
                    fit:StackFit.expand,
                    children:[
                      //Beetroot placeholder until a hero image for app is choosen
                      Container(color: AppColors.beetroot),

                      //For black gradient to elevate the text
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.black.withOpacity(0.65),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),

                      const Padding(
                        padding: EdgeInsets.only(top:50, left:20, right:20),
                        child:Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children:[
                            Text(
                              'My Life',
                              style: TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                                
                            Text(
                              'My life, my memories.',
                              style: TextStyle(color: Colors.white70),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                //Overlapping action card
                Padding(
                  padding: const EdgeInsets.only(top: 170, left: 16, right: 16),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.warmCream,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.softSand),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children:[
                        const Text(
                          'Preserve a moment',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.deepNavy,
                          ),
                        ),

                        const SizedBox(height: 4),

                        const Text(
                          'Something happen today? save it!',
                          style: TextStyle(color: AppColors.deepNavy),
                        ),

                        const SizedBox(height: 14),

                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.deepNavy,
                              foregroundColor: AppColors.warmCream,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: () async {
                              final saved = await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => NewEntryScreen(),
                                ),
                              );

                              if (saved == true) {
                                loadData();
                              }
                            },

                            child: const Text("+ Add a new entry"),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

            //On this day section
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children:[
                      
                      const Text(
                        'On this day',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.deepNavy,
                        ),
                      ),

                      TextButton(
                        onPressed: () {},
                        child: const Text(
                          "See all -->",
                          style: TextStyle(color: AppColors.deepNavy),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 4),

                  const MemoryCard(
                    date: '26 December 2024',
                    title: 'A day with friends',
                    subtitle: 'One of the best days...',
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            //Recently added section
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children:[
                  const Text(
                    'Recently Added',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.deepNavy,
                    ),
                  ),

                  const SizedBox(height: 16),

                  if(recentMemories.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      child: Center(
                        child: Text(
                          'No memories yet. Tap "+ Add a new entry" to start!',
                          style: TextStyle(
                            color: AppColors.deepNavy.withOpacity(0.65),
                          ),
                        ),
                      ),
                    )
                  else
                    for (var memory in recentMemories)
                      GestureDetector(
                        onTap: () async{
                          final wasModified = await Navigator.push(
                            context, 
                            MaterialPageRoute(
                              builder: (context) => MemoryDetailScreen(
                                memoryId: memory['id'],
                              ),
                            ),
                          );

                          if(wasModified == true){
                            loadData();
                          }
                        },
                        child: MemoryCard(
                          date: formatDisplayDate(memory['date']),
                          title: memory['title'],
                          subtitle: memory['description'],
                          imagePath: memory['image'],
                        ),
                      ),
                ],
              ),
            ),

            const SizedBox(height: 24),
          ],
        ),
      ),

      bottomNavigationBar: BottomNavigationBar(
        items: const[
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.calendar_today), label: 'My Life'),
        ],
      ),
    );
  }
}