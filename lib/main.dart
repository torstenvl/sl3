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

class PaySimulatorApp extends StatelessWidget {
  const PaySimulatorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Pay Simulator',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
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
  int _selectedDate = 20260101;
  String _selectedGrade = 'O4';
  int _selectedTis = 10;
  bool _useSpecialRate = false;

  @override
  Widget build(BuildContext context) {
    // 1. Retrieve the active record based on exact match
    final row = findRow(_selectedDate, gradeFromString(_selectedGrade));

    // 2. Automatically uncheck and hide the special rate if the newly selected grade doesn't have one
    final hasSpecial = row != null && row[SPECIAL] != -1;
    if (!hasSpecial && _useSpecialRate) {
      _useSpecialRate = false;
    }

    // 3. Calculate final pay value
    final calculatedPay = row != null
        ? getPay(row, tisColumn(_selectedTis), _useSpecialRate)
        : null;

    return Scaffold(
      appBar: AppBar(title: const Text('Basic Pay Lookup')),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text('Effective Date: '),
                const SizedBox(width: 16),
                DropdownButton<int>(
                  value: _selectedDate,
                  items: const [
                    DropdownMenuItem(value: 20260101, child: Text('2026-01-01')),
                    DropdownMenuItem(value: 20250101, child: Text('2025-01-01')),
                    DropdownMenuItem(value: 20240101, child: Text('2024-01-01')),
                    DropdownMenuItem(value: 20230101, child: Text('2023-01-01')),
                  ],
                  onChanged: (val) => setState(() => _selectedDate = val!),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Text('Pay Grade: '),
                const SizedBox(width: 16),
                DropdownButton<String>(
                  value: _selectedGrade,
                  items: const [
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
                    DropdownMenuItem(value: 'O0', child: Text('Cadet/MIDN')),
                    DropdownMenuItem(value: 'O1', child: Text('O-1')),
                    DropdownMenuItem(value: 'O2', child: Text('O-2')),
                    DropdownMenuItem(value: 'O3', child: Text('O-3')),
                    DropdownMenuItem(value: 'O4', child: Text('O-4')),
                    DropdownMenuItem(value: 'O5', child: Text('O-5')),
                    DropdownMenuItem(value: 'O6', child: Text('O-6')),
                    DropdownMenuItem(value: 'O7', child: Text('O-7')),
                    DropdownMenuItem(value: 'O8', child: Text('O-8')),
                    DropdownMenuItem(value: 'O9', child: Text('O-9')),
                    DropdownMenuItem(value: 'O10', child: Text('O-10'))
                  ],
                  onChanged: (val) => setState(() => _selectedGrade = val!),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Text('Years of Service: $_selectedTis'),
                Expanded(
                  child: Slider(
                    value: _selectedTis.toDouble(),
                    min: 0,
                    max: 40,
                    divisions: 40,
                    label: _selectedTis.toString(),
                    onChanged: (val) => setState(() => _selectedTis = val.toInt()),
                  ),
                ),
              ],
            ),
            
            // Conditionally render the special checkbox based on the selected row
            if (hasSpecial) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Checkbox(
                    value: _useSpecialRate,
                    onChanged: (val) => setState(() => _useSpecialRate = val ?? false),
                  ),
                  const Text('Apply Special Modifier (e.g., E-1 < 4 Months or SEA)'),
                ],
              ),
            ],

            const Divider(height: 48),
            Text(
              'Calculated Basic Pay:',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              calculatedPay != null 
                  ? '\$${calculatedPay.toStringAsFixed(2)} / mo' 
                  : 'N/A (Data missing)',
              style: Theme.of(context).textTheme.displaySmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: calculatedPay != null ? Colors.green[800] : Colors.red,
              ),
            ),
          ],
        ),
      ),
    );
  }
}