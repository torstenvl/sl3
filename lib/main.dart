import 'dart:math' show pow;
import 'package:flutter/material.dart';
import 'paytbl.dart';

void main() {
  runApp(const PaySimulatorApp());
}

// Map grade string to paytbl constant
int gradeFromString(String s) {
  const map = {
    'E1': E1, 'E2': E2, 'E3': E3, 'E4': E4, 'E5': E5, 'E6': E6, 'E7': E7, 'E8': E8, 'E9': E9,
    'W1': W1, 'W2': W2, 'W3': W3, 'W4': W4, 'W5': W5,
    'O1E': O1E, 'O2E': O2E, 'O3E': O3E,
    'O0': O0, 'O1': O1, 'O2': O2, 'O3': O3, 'O4': O4, 'O5': O5, 'O6': O6, 'O7': O7, 'O8': O8, 'O9': O9, 'O10': O10,
  };
  return map[s]!;
}

// Map years of service to TIS column index
int tisColumn(int years) {
  if (years < 2) return UNDER2;
  if (years < 3) return OVER2;
  if (years < 4) return OVER3;
  if (years < 6) return OVER4;
  if (years < 8) return OVER6;
  if (years < 10) return OVER8;
  if (years < 12) return OVER10;
  if (years < 14) return OVER12;
  if (years < 16) return OVER14;
  if (years < 18) return OVER16;
  if (years < 20) return OVER18;
  if (years < 22) return OVER20;
  if (years < 24) return OVER22;
  if (years < 26) return OVER24;
  if (years < 28) return OVER26;
  if (years < 30) return OVER28;
  if (years < 32) return OVER30;
  if (years < 34) return OVER32;
  if (years < 36) return OVER34;
  if (years < 38) return OVER36;
  if (years < 40) return OVER38;
  return OVER40;
}

// Find row matching date and grade
List<int>? findRow(int date, int grade) {
  for (final row in paytable) {
    if (row[0] == date && row[1] == grade) return row;
  }
  return null;
}

// Get pay from row; returns null if -1 sentinel
double? getPay(List<int> row, int tisCol, bool useSpecial) {
  final val = useSpecial ? row[SPECIAL] : row[tisCol];
  if (val == -1) return null;
  return val / 100.0;
}

// Calculate whole years of service as of a date (strict > for TIS thresholds)
int tisYearsAsOf(DateTime date, DateTime pebd) {
  int years = date.year - pebd.year;
  // Subtract 1 if we haven't passed the anniversary yet
  if (date.month < pebd.month || (date.month == pebd.month && date.day <= pebd.day)) {
    years -= 1;
  }
  return years < 0 ? 0 : years;
}

// Get the pay table key for a given date (Jan 1 of that year)
int tableKeyForDate(DateTime date) => date.year * 10000 + 101;

// Most recent year in the pay table
const int latestPayTableYear = 2026;
const double assumedAnnualRaise = 0.03; // 3% YOY

// Days in a given month
int daysInMonth(int year, int month) => DateTime(year, month + 1, 0).day;

// Calculate monthly pay for a specific month, handling TIS anniversary proration
double? monthlyPay({
  required int year,
  required int month,
  required DateTime pebd,
  required String grade,
  required bool useSpecialRate,
}) {
  final totalDays = daysInMonth(year, month);
  final gradeInt = gradeFromString(grade);
  
  // If year is beyond our data, use latest year and project forward
  final int effectiveYear = year > latestPayTableYear ? latestPayTableYear : year;
  final tableKey = tableKeyForDate(DateTime(effectiveYear, month, 1));
  final int yearsAhead = year - effectiveYear;
  final double projection = yearsAhead > 0 
      ? pow(1 + assumedAnnualRaise, yearsAhead).toDouble() 
      : 1.0;
  
  // Find the row for this grade and year
  final row = findRow(tableKey, gradeInt);
  if (row == null) return null;
  
  // Check if PEBD anniversary falls in this month
  if (pebd.month == month && pebd.day <= totalDays) {
    // Anniversary is on pebd.day; TIS increases the day AFTER (strict >)
    // Days 1 through pebd.day use old TIS, days pebd.day+1 through end use new TIS
    final splitDay = pebd.day; // last day of old TIS
    final daysOldTis = splitDay;
    final daysNewTis = totalDays - splitDay;
    
    final tisBeforeAnniversary = tisYearsAsOf(DateTime(year, month, 1), pebd);
    final tisAfterAnniversary = tisBeforeAnniversary + 1;
    
    final payOld = getPay(row, tisColumn(tisBeforeAnniversary), useSpecialRate);
    final payNew = getPay(row, tisColumn(tisAfterAnniversary), useSpecialRate);
    
    if (payOld == null || payNew == null) return null;
    
    return ((payOld * daysOldTis + payNew * daysNewTis) / totalDays) * projection;
  } else {
    // No anniversary this month, use TIS as of first of month
    final tis = tisYearsAsOf(DateTime(year, month, 1), pebd);
    final pay = getPay(row, tisColumn(tis), useSpecialRate);
    return pay != null ? pay * projection : null;
  }
}

// Calculate High-3: average of highest 36 months of basic pay
// For most retirees, this is the final 36 months before retirement
double? calculateHigh3({
  required DateTime retirementDate,
  required DateTime pebd,
  required DateTime dateOfRank,
  required String finalGrade,
  required String previousGrade,
  required bool isSeniorEnlisted,
}) {
  double total = 0;
  int validMonths = 0;
  
  // Start from retirement month and go back 36 months
  int year = retirementDate.year;
  int month = retirementDate.month;
  
  for (int i = 0; i < 36; i++) {
    // Move back one month
    month -= 1;
    if (month < 1) {
      month = 12;
      year -= 1;
    }
    
    // Determine grade for this month (DOR is always 1st of month)
    final monthStart = DateTime(year, month, 1);
    final isInFinalGrade = !monthStart.isBefore(dateOfRank);
    final grade = isInFinalGrade ? finalGrade : previousGrade;
    
    // Only use special rate if in final grade AND senior enlisted
    final useSpecialRate = isInFinalGrade && isSeniorEnlisted && grade == 'E9';
    
    final pay = monthlyPay(
      year: year,
      month: month,
      pebd: pebd,
      grade: grade,
      useSpecialRate: useSpecialRate,
    );
    
    if (pay == null) return null;
    
    total += pay;
    validMonths += 1;
  }
  
  if (validMonths != 36) return null;
  return total / 36;
}

class PaySimulatorApp extends StatelessWidget {
  const PaySimulatorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Pay Simulator',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
        checkboxTheme: CheckboxThemeData(
          fillColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return Colors.yellow[100];
            }
            return Colors.yellow[50];
          }),
          checkColor: WidgetStateProperty.all(Colors.black),
          side: const BorderSide(color: Colors.black, width: 1),
        ),
      ),
      home: const PayLookupScreen(),
    );
  }
}

class PayLookupScreen extends StatefulWidget {
  const PayLookupScreen({super.key});

  @override
  State<PayLookupScreen> createState() => _PayLookupScreenState();
}

class _PayLookupScreenState extends State<PayLookupScreen> {
  String _retirementSystem = 'high3';
  bool _userSelectedSystem = false;
  String? _finalGrade;
  String? _previousGrade;
  DateTime? _retirementDate;
  DateTime? _dateOfRank;
  DateTime? _afadb;
  DateTime? _pebd;
  bool _isSeniorEnlisted = false;
  bool _gradeReducedForConduct = false;

  static final DateTime _brsDate = DateTime(2018, 1, 1);

  void _checkAutoSwitchToBrs() {
    if (!_userSelectedSystem && _afadb != null && _pebd != null) {
      if (!_afadb!.isBefore(_brsDate) && !_pebd!.isBefore(_brsDate)) {
        _retirementSystem = 'brs';
      }
    }
  }

  // Returns the most likely previous grade for a given grade
  String? _inferPreviousGrade(String grade) {
    const prevMap = {
      'E2': 'E1', 'E3': 'E2', 'E4': 'E3', 'E5': 'E4', 'E6': 'E5', 'E7': 'E6', 'E8': 'E7', 'E9': 'E8',
      'W2': 'W1', 'W3': 'W2', 'W4': 'W3', 'W5': 'W4',
      'O2E': 'O1E', 'O3E': 'O2E',
      'O2': 'O1', 'O3': 'O2', 'O4': 'O3', 'O5': 'O4', 'O6': 'O5', 'O7': 'O6', 'O8': 'O7', 'O9': 'O8', 'O10': 'O9',
    };
    return prevMap[grade];
  }

  Future<void> _pickDate(DateTime? current, ValueChanged<DateTime> onPicked) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: current ?? DateTime.now(),
      firstDate: DateTime(1980),
      lastDate: DateTime(2050),
    );
    if (picked != null) onPicked(picked);
  }

  String _formatDate(DateTime? d) => d == null
      ? '(select)'
      : '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  int? _dateToTableKey(DateTime? d) => d == null ? null : d.year * 10000 + 101; // Jan 1 of that year

  @override
  Widget build(BuildContext context) {
    // Calculate retired pay
    double? retiredPay;
    
    if (_gradeReducedForConduct) {
      // Grade reduced for conduct: simple formula based on AFADB
      if (_retirementDate != null && _afadb != null && _finalGrade != null && _pebd != null) {
        final basicPay = monthlyPay(
          year: _retirementDate!.year,
          month: _retirementDate!.month,
          pebd: _pebd!,
          grade: _finalGrade!,
          useSpecialRate: false,
        );
        
        if (basicPay != null) {
          final pct = _retirementSystem == 'brs' ? 0.02 : 0.025;
          // 10 U.S.C. 1409(c): "In this section, the term “years of creditable service” means the
          // number of years of service creditable to a member in computing the member’s retired or
          // retainer pay (including 1⁄12 of a year for each full month of service that is in
          // addition to the number of full years of service of the member)."
          final totalMonths = (_retirementDate!.year - _afadb!.year) * 12 + (_retirementDate!.month - _afadb!.month) - (_retirementDate!.day >= _afadb!.day ? 0 : 1);          final wholeYears = totalMonths ~/ 12;
          final extraMonths = totalMonths % 12;
          final multiplier = (wholeYears + (extraMonths / 12)) * pct;
          retiredPay = multiplier * basicPay;
          // 10 U.S.C. § 8333(b)(1): "Retired pay or retainer pay computed under this section, if not
          // a multiple of $1, shall be rounded to the next lower multiple of $1."
          retiredPay = retiredPay.floorToDouble(); 
        }
      }
    } else {
      // Normal high-3 calculation
      if (_retirementDate != null && _pebd != null && _dateOfRank != null && 
          _finalGrade != null && _previousGrade != null) {
        final high3 = calculateHigh3(
          retirementDate: _retirementDate!,
          pebd: _pebd!,
          dateOfRank: _dateOfRank!,
          finalGrade: _finalGrade!,
          previousGrade: _previousGrade!,
          isSeniorEnlisted: _isSeniorEnlisted,
        );
        
        if (high3 != null) {
          // Multiplier: 2.5% per year for High-3, 2.0% for BRS
          final pct = _retirementSystem == 'brs' ? 0.02 : 0.025;
          // 10 U.S.C. 1409(c): "In this section, the term “years of creditable service” means the
          // number of years of service creditable to a member in computing the member’s retired or
          // retainer pay (including 1⁄12 of a year for each full month of service that is in
          // addition to the number of full years of service of the member)."
          final tisYears = tisYearsAsOf(_retirementDate!, _afadb!);
          final totalMonths = (_retirementDate!.year - _afadb!.year) * 12 + (_retirementDate!.month - _afadb!.month) - (_retirementDate!.day >= _afadb!.day ? 0 : 1);          final wholeYears = totalMonths ~/ 12;
          final extraMonths = totalMonths % 12;
          final multiplier = (tisYears + (extraMonths / 12)) * pct;
          retiredPay = multiplier * high3;
          // 10 U.S.C. § 8333(b)(1): "Retired pay or retainer pay computed under this section, if not
          // a multiple of $1, shall be rounded to the next lower multiple of $1."
          retiredPay = retiredPay.floorToDouble();
        }
      }
    }

    const gradeItems = [
      DropdownMenuItem(value: 'E1', child: Text('E-1')),
      DropdownMenuItem(value: 'E2', child: Text('E-2')),
      DropdownMenuItem(value: 'E3', child: Text('E-3')),
      DropdownMenuItem(value: 'E4', child: Text('E-4')),
      DropdownMenuItem(value: 'E5', child: Text('E-5')),
      DropdownMenuItem(value: 'E6', child: Text('E-6')),
      DropdownMenuItem(value: 'E7', child: Text('E-7')),
      DropdownMenuItem(value: 'E8', child: Text('E-8')),
      DropdownMenuItem(value: 'E9', child: Text('E-9')),
      DropdownMenuItem(value: 'W1', child: Text('W-1')),
      DropdownMenuItem(value: 'W2', child: Text('W-2')),
      DropdownMenuItem(value: 'W3', child: Text('W-3')),
      DropdownMenuItem(value: 'W4', child: Text('W-4')),
      DropdownMenuItem(value: 'W5', child: Text('W-5')),
      DropdownMenuItem(value: 'O1E', child: Text('O-1E')),
      DropdownMenuItem(value: 'O2E', child: Text('O-2E')),
      DropdownMenuItem(value: 'O3E', child: Text('O-3E')),
      DropdownMenuItem(value: 'O1', child: Text('O-1')),
      DropdownMenuItem(value: 'O2', child: Text('O-2')),
      DropdownMenuItem(value: 'O3', child: Text('O-3')),
      DropdownMenuItem(value: 'O4', child: Text('O-4')),
      DropdownMenuItem(value: 'O5', child: Text('O-5')),
      DropdownMenuItem(value: 'O6', child: Text('O-6')),
      DropdownMenuItem(value: 'O7', child: Text('O-7')),
      DropdownMenuItem(value: 'O8', child: Text('O-8')),
      DropdownMenuItem(value: 'O9', child: Text('O-9')),
      DropdownMenuItem(value: 'O10', child: Text('O-10')),
    ];

    const labelStyle = TextStyle(fontSize: 13);
    const fieldStyle = TextStyle(fontSize: 13, color: Colors.black);
    final inputDecoration = BoxDecoration(
      color: Colors.yellow[50],
      border: Border.all(color: Colors.black, width: 1),
    );

    Widget dateField(DateTime? value, ValueChanged<DateTime> onPicked) {
      return GestureDetector(
        onTap: () => _pickDate(value, onPicked),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: inputDecoration,
          child: Text(_formatDate(value), style: fieldStyle),
        ),
      );
    }

    Widget gradeDropdown(String? value, ValueChanged<String?> onChanged) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: inputDecoration,
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String?>(
            value: value,
            hint: Text('(select)', style: fieldStyle),
            style: fieldStyle,
            isDense: true,
            items: gradeItems,
            onChanged: onChanged,
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'HIGH-3 RETIREMENT CALC',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            letterSpacing: 1.5,
            color: Colors.white,
          ),
        ),
        centerTitle: true,
        toolbarHeight: 40,
        backgroundColor: Colors.red[900],
      ),
      body: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Retirement System
            Row(
              children: [
                SizedBox(width: 100, child: Text('System:', style: labelStyle)),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: inputDecoration,
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _retirementSystem,
                      style: fieldStyle,
                      isDense: true,
                      items: const [
                        DropdownMenuItem(value: 'high3', child: Text('High-3')),
                        DropdownMenuItem(value: 'brs', child: Text('BRS')),
                      ],
                      onChanged: (val) => setState(() {
                        _retirementSystem = val!;
                        _userSelectedSystem = true;
                      }),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),

            // AFADB
            Row(
              children: [
                SizedBox(width: 100, child: Text('AFADB:', style: labelStyle)),
                dateField(_afadb, (d) => setState(() {
                  _afadb = d;
                  if (_pebd == null) {
                    _pebd = d;
                  }
                  _checkAutoSwitchToBrs();
                })),
              ],
            ),
            const SizedBox(height: 4),

            // PEBD
            Row(
              children: [
                SizedBox(width: 100, child: Text('PEBD:', style: labelStyle)),
                dateField(_pebd, (d) => setState(() {
                  _pebd = d;
                  _checkAutoSwitchToBrs();
                })),
              ],
            ),
            const SizedBox(height: 4),

            // Retirement Date
            Row(
              children: [
                SizedBox(width: 100, child: Text('Retirement Date:', style: labelStyle)),
                dateField(_retirementDate, (d) => setState(() => _retirementDate = d)),
              ],
            ),
            const SizedBox(height: 4),

            // Final Grade
            Row(
              children: [
                SizedBox(width: 100, child: Text('Final Grade:', style: labelStyle)),
                gradeDropdown(_finalGrade, (val) => setState(() {
                  _finalGrade = val;
                  if (val != null && _previousGrade == null) {
                    _previousGrade = _inferPreviousGrade(val);
                  }
                  if (val != 'E9') {
                    _isSeniorEnlisted = false;
                  }
                })),
              ],
            ),

            // Senior Enlisted Advisor checkbox (E-9 only)
            if (_finalGrade == 'E9') ...[
              Row(
                children: [
                  SizedBox(
                    height: 24,
                    width: 24,
                    child: Checkbox(
                      value: _isSeniorEnlisted,
                      onChanged: (val) => setState(() => _isSeniorEnlisted = val ?? false),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Senior Enlisted Advisor', style: TextStyle(fontSize: 13)),
                      Text('SEAC/SMA/MCPON/CSAF/CMC/MCPOCG', style: TextStyle(fontSize: 9, color: Colors.grey)),
                    ],
                  ),
                ],
              ),
            ],
            const SizedBox(height: 1),

            // Grade reduced for conduct checkbox
            Row(
              children: [
                SizedBox(
                  height: 24,
                  width: 24,
                  child: Checkbox(
                    value: _gradeReducedForConduct,
                    onChanged: (val) => setState(() => _gradeReducedForConduct = val ?? false),
                  ),
                ),
                const SizedBox(width: 8),
                const Text('Retired grade reduced due to conduct', style: TextStyle(fontSize: 13)),
              ],
            ),
            const SizedBox(height: 1),

            // Date of Rank (hidden if grade reduced for conduct)
            if (!_gradeReducedForConduct) ...[
              Row(
                children: [
                  SizedBox(width: 100, child: Text('Date of Rank:', style: labelStyle)),
                  dateField(_dateOfRank, (d) => setState(() => _dateOfRank = d)),
                ],
              ),
              const SizedBox(height: 4),

              // Previous Grade
              Row(
                children: [
                  SizedBox(width: 100, child: Text('Previous Grade:', style: labelStyle)),
                  gradeDropdown(_previousGrade, (val) => setState(() => _previousGrade = val)),
                ],
              ),
            ],

            const Divider(height: 16),
            Text(
              'Retired Pay:',
              style: labelStyle.copyWith(fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 4),
            Text(
              retiredPay != null
                  ? '\$${retiredPay.toStringAsFixed(2)} / mo'
                  : 'N/A',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: retiredPay != null ? Colors.green[800] : Colors.red,
              ),
            ),
            if (retiredPay != null) ...[
              const SizedBox(height: 4),
              Text(
                '\$${(retiredPay * 12).toStringAsFixed(2)} / yr',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.green[800],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}