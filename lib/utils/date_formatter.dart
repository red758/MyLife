String formatDisplayDate(String rawDate){
  const months=[
    '',
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
  final parts=rawDate.split('-');

  if(parts.length != 3) return rawDate;

  final year=parts[0];
  final monthIndex=int.tryParse(parts[1]) ?? 0;
  final day=int.tryParse(parts[2]) ?? 0;

  if(monthIndex<1 || monthIndex>12) return rawDate;

  return '$day ${months[monthIndex]} $year';
}

String getMonthName(int monthIndex){
  const months = [
    '',
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December'
  ];

  if (monthIndex < 1 || monthIndex > 12) return '';
  
  return months[monthIndex];
}

String fomatWeekdayHeader(int year, int month, int day){
  const weekdays = [
    '',
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday'
  ];
  final date = DateTime(year, month, day);
  final monthUpper = getMonthName(month).toUpperCase();
  final weekdayUpper = weekdays[date.weekday];

  return '$day $monthUpper • $weekdayUpper';
}