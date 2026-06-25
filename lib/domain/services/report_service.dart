import 'dart:io';

import 'package:excel/excel.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../../core/utils/formatters.dart';
import '../entities/client.dart';
import '../entities/loan.dart';
import '../entities/payment.dart';
import '../enums/loan_status.dart';

class ReportService {
  Future<void> exportClientsPdf(List<Client> clients) async {
    final doc = pw.Document();
    doc.addPage(
      pw.MultiPage(
        build: (context) => [
          pw.Header(level: 0, child: pw.Text('Client Report')),
          pw.TableHelper.fromTextArray(
            headers: const ['ID', 'Name', 'Surname', 'Phone', 'Email'],
            data: clients
                .map(
                  (c) => [
                    '${c.id ?? '-'}',
                    c.name,
                    c.surname,
                    c.phone,
                    c.email,
                  ],
                )
                .toList(),
          ),
        ],
      ),
    );
    await _sharePdf(doc, 'client_report.pdf');
  }

  Future<void> exportLoansPdf(
    List<Loan> loans, {
    Map<int, String> clientNames = const {},
  }) async {
    final doc = pw.Document();
    doc.addPage(
      pw.MultiPage(
        build: (context) => [
          pw.Header(level: 0, child: pw.Text('Loan Report')),
          pw.TableHelper.fromTextArray(
            headers: const [
              'Loan ID',
              'Client',
              'Amount',
              'Fee',
              'Start',
              'End',
              'Status',
            ],
            data: loans
                .map(
                  (l) => [
                    '${l.id ?? '-'}',
                    _clientLabel(l.client, clientNames),
                    AppFormatters.currency.format(l.amount),
                    AppFormatters.currency.format(l.fee),
                    AppFormatters.date.format(l.startDate),
                    AppFormatters.date.format(l.endDate),
                    l.status.dbValue,
                  ],
                )
                .toList(),
          ),
        ],
      ),
    );
    await _sharePdf(doc, 'loan_report.pdf');
  }

  Future<void> exportPaymentsPdf(List<Payment> payments) async {
    final doc = pw.Document();
    doc.addPage(
      pw.MultiPage(
        build: (context) => [
          pw.Header(level: 0, child: pw.Text('Payment Report')),
          pw.TableHelper.fromTextArray(
            headers: const ['Payment ID', 'Loan ID', 'Amount', 'Date'],
            data: payments
                .map(
                  (p) => [
                    '${p.id ?? '-'}',
                    '${p.loan}',
                    AppFormatters.currency.format(p.amount),
                    AppFormatters.date.format(p.date),
                  ],
                )
                .toList(),
          ),
        ],
      ),
    );
    await _sharePdf(doc, 'payment_report.pdf');
  }

  Future<void> exportLoansExcel(
    List<Loan> loans, {
    Map<int, String> clientNames = const {},
  }) async {
    final excel = Excel.createExcel();
    final sheet = excel['Loans'];

    sheet.appendRow([
      TextCellValue('Loan ID'),
      TextCellValue('Client'),
      TextCellValue('Amount'),
      TextCellValue('Fee'),
      TextCellValue('Start Date'),
      TextCellValue('End Date'),
      TextCellValue('Status'),
    ]);

    for (final loan in loans) {
      sheet.appendRow([
        TextCellValue('${loan.id ?? '-'}'),
        TextCellValue(_clientLabel(loan.client, clientNames)),
        TextCellValue(loan.amount.toStringAsFixed(2)),
        TextCellValue(loan.fee.toStringAsFixed(2)),
        TextCellValue(AppFormatters.date.format(loan.startDate)),
        TextCellValue(AppFormatters.date.format(loan.endDate)),
        TextCellValue(loan.status.dbValue),
      ]);
    }

    final bytes = excel.encode();
    if (bytes == null) {
      return;
    }

    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/loan_report.xlsx');
    await file.writeAsBytes(bytes, flush: true);
    await Share.shareXFiles([XFile(file.path)], text: 'Loan report exported');
  }

  Future<void> _sharePdf(pw.Document doc, String fileName) async {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/$fileName');
    await file.writeAsBytes(await doc.save(), flush: true);
    await Share.shareXFiles([XFile(file.path)], text: 'Report exported');
  }

  String _clientLabel(int clientId, Map<int, String> clientNames) {
    return clientNames[clientId] ?? 'Client #$clientId';
  }
}
