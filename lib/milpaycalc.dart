import 'dart:math' show pow;
import 'milpaytbl.dart';

  // void _checkAutoSwitchToBrs() {
  //   if (!_userSelectedSystem && _afadb != null && _pebd != null) {
  //     if (!_afadb!.isBefore(_brsDate) && !_pebd!.isBefore(_brsDate)) {
  //       _retirementSystem = 'brs';
  //     }
  //   }
  // }

  // // Returns the most likely previous grade for a given grade
  // String? _inferPreviousGrade(String grade) {
  //   const prevMap = {
  //     'E2': 'E1', 'E3': 'E2', 'E4': 'E3', 'E5': 'E4', 'E6': 'E5', 'E7': 'E6', 'E8': 'E7', 'E9': 'E8',
  //     'W2': 'W1', 'W3': 'W2', 'W4': 'W3', 'W5': 'W4',
  //     'O2E': 'O1E', 'O3E': 'O2E',
  //     'O2': 'O1', 'O3': 'O2', 'O4': 'O3', 'O5': 'O4', 'O6': 'O5', 'O7': 'O6', 'O8': 'O7', 'O9': 'O8', 'O10': 'O9',
  //   };
  //   return prevMap[grade];
  // }

double? _milNumYears(DateTime? start, DateTime? end) {
  // If we don't have good start and end dates, return null.
  if (start == null || end == null) return null;
  // If our arguments are flipped, flip them back.
  if (start.year > end.year || 
      start.year == end.year && start.month > end.month ||
      start.year == end.year && start.month == end.month && start.day > end.day) {
        DateTime temp = start;
        start = end;
        end = temp;
  }
  // Retirement math looks at whole calendar years and whole calendar months. Number of days is irrelevant.
  // 10 U.S.C. 1409(c): "In this section, the term 'years of creditable service' means the number of years of
  // service creditable to a member in computing the member’s retired or retainer pay (including 1⁄12 of a year
  // for each full month of service that is in addition to the number of full years of service of the member)."
  // That means we can't use a Duration and divide into days and months, because the accumulation of extra days
  // due to, e.g., leap years, CANNOT be allowed to push a partial month into a mathematical whole month.

  // CALCULATION STRATEGY: We want to be able to do end.x - start.x math, because it's straightforward.
  // IOT accomplish this, we need to adjust downward 1 year if we haven't yet reached the anniversary date (and let
  // that be 'borrowed' as 12 months in the month calculation).  We need to do the same for months if the same date 
  // hasn't yet been reached in the end month. 
  // EXAMPLE:  This means that December 31st 2020 to October 31st 2021 would count as 0 years, 10 months:
  //    lastMonthIncompleteMonthAdjustment = (31 < 31)                          ? 1 : 0    = 0;
  //    lastYearIncompleteYearAdjustment =   (10 < 12 || (10 == 12 && 31 < 31)) ? 1 : 0    = 1;
  //    lastYearIncompleteMonthAdjustment =  (10 < 12 || (10 == 12 && 31 < 31)) ? 12 : 0   = 12;
  //    elapsedWholeYears = 2021 - 2020 - lastYearIncompleteYearAdjustment = 1 - 1 = 0;
  //    elapsedAddlMonths = ((10 + lastYearIncompleteMonthAdjustment) - 12 - lastMonthIncompleteMonthAdjustment
  //                      = ((10 + 12) - 12 - 0
  //                      = 10
  // EXAMPLE:  This means that January 31st 2020 to February 28th 2021 would count as 1 year, 0 months:
  //    lastMonthIncompleteMonthAdjustment = (28 < 31)                          ? 1 : 0    = 1;
  //    lastYearIncompleteYearAdjustment =   (2  < 1  || (2  ==  1 && 28 < 31)) ? 1 : 0    = 0;
  //    lastYearIncompleteMonthAdjustment =  (2  < 1  || (2  ==  1 && 28 < 31)) ? 12 : 0   = 0;
  //    elapsedWholeYears = 2021 - 2020 - lastYearIncompleteYearAdjustment = 1 - 0 = 1;
  //    elapsedAddlMonths = ((2 + 0) - 1) - 1
  //                      = 2 - 1 - 1
  //                      = 0
  // EXAMPLE:  This means that October 6th 2000 to November 1st 2020 would count as 20 years, 0 months:
  //    lastMonthIncompleteMonthAdjustment = (1  < 6)                           ? 1 : 0    = 1;
  //    lastYearIncompleteYearAdjustment =   (11 < 10 || (11 == 10 &&  1 <  6)) ? 1 : 0    = 0;
  //    lastYearIncompleteMonthAdjustment =  (11 < 10 || (11 == 10 &&  1 <  6)) ? 12 : 0   = 0;
  //    elapsedWholeYears = 2020 - 2000 - lastYearIncompleteYearAdjustment = 20 - 0 = 20;
  //    elapsedAddlMonths = ((11 + 0) - 10) - 1
  //                      = 11 - 10 - 1
  //                      = 0
  // int lastMonthIncompleteMonthAdjustment = (end.day < start.day) ? 1 : 0;
  // int lastYearIncompleteYearAdjustment  = (end.month < start.month || (end.month == start.month && end.day < start.day)) ? 1 : 0;
  // int lastYearIncompleteMonthAdjustment  = (end.month < start.month || (end.month == start.month && end.day < start.day)) ? 12 : 0;
  // int elapsedWholeYears = end.year - start.year - lastYearIncompleteYearAdjustment;
  // int elapsedAddlMonths = ((end.month + lastYearIncompleteMonthAdjustment) - start.month) - lastMonthIncompleteMonthAdjustment;
  // return (elapsedAddlMonths/12.0) + elapsedWholeYears;

  // Simpler version. No need to manually account for end.month being less than start.month because adding a negative
  // number results in addition; borrowing 1 year -> 12 months to force wraparound is unnecessary. 
  int lastMonthComplete = (end.day >= start.day) ? 1 : 0;
  int totalMonths = (end.year - start.year) * 12 +
                    (end.month - start.month - 1) +
                    lastMonthComplete;
  int wholeYears = totalMonths ~/ 12;
  int addlMonths = totalMonths % 12;
  return addlMonths / 12.0 + wholeYears;
}


double? calcRetPay({
  required DateTime? afadb,
  required DateTime? pebd,
  required String? finalGrade,
  required DateTime? dateOfRank,
  required String? previousGrade,
  required DateTime? retirementDate,
  required String? retirementSystem,
  required bool gradeReducedForConduct,
  required bool isSeniorEnlisted
  }) {
    calcRetTISP = _milNumYears(pebd, retirementDate);
    calcRetTISS = _milNumYears(afadb, retirementDate);
    calcRetGrade = (gradeReducedForConduct) ? previousGrade : finalGrade;


}

