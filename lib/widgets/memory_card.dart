import 'dart:io';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class MemoryCard extends StatelessWidget{
  final String date;
  final String title;
  final String subtitle;
  final String? imagePath;

  const MemoryCard({
    super.key,
    required this.date,
    required this.title,
    required this.subtitle,
    this.imagePath,
  });

  @override
  Widget build(BuildContext context) {
    final bool hasValidFile = imagePath!=null && File(imagePath!).existsSync();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.warmCream,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.softSand),
      ),
      child: Row(
        children: [

          //Left cover:photo or solif beetroot bg
          ClipRect(
            //borderRadius: BorderRadius.circular(10),
            
            child: hasValidFile
            ? Image.file(
              File(imagePath!),
              width: 85,
              height: 65,
              fit: BoxFit.cover,
            )
            : Container(
              width: 85,
              height: 65,
              color: AppColors.beetroot,
              child: const Icon(
                Icons.auto_stories,
                color: AppColors.warmCream,
                size: 26,
              ),
            ),
          ),

          const SizedBox(width: 12),

          //Middle text details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children:[
                Text(
                  date,
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.deepNavy.withOpacity(0.65),
                  ),
                ),

                const SizedBox(height: 2),
                
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color:AppColors.deepNavy,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),

                //Show subtitle if diary text is not empty
                if (subtitle.isNotEmpty!) ...[
                  const SizedBox(height:2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.deepNavy.withOpacity(0.85),
                    ),
                    maxLines:1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),

          //Right Arrow
          Icon(
            Icons.chevron_right,
            color: AppColors.deepNavy.withOpacity(0.65),
          ),
        ],
      ),
    );
  }
}