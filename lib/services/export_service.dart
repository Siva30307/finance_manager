import 'package:finance/models/customer.dart';
import 'package:finance/models/payment.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// Service for generating PDF reports from app data.
///
/// Provides static methods to create daily collection reports,
/// customer payment ledgers, and outstanding balance reports.
/// All methods return a [pw.Document] that can be printed or shared
/// using the `printing` package.
class ExportService {
  /// Currency formatter for consistent ₹ display across all reports.
  static final _currencyFormat = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 2,
  );

  /// Date formatter for report headers and table cells.
  static final _dateFormat = DateFormat('dd MMM yyyy');

  /// Short date formatter for compact table cells.
  static final _shortDateFormat = DateFormat('dd/MM/yyyy');

  // ---------------------------------------------------------------------------
  // Daily Collection Report
  // ---------------------------------------------------------------------------

  /// Generates a PDF report of all payments collected on a given [date].
  ///
  /// The report includes:
  /// - A header with the app name and report date
  /// - A summary row with total collection amount
  /// - A table listing each payment with customer name, amount, mode, and time
  static Future<pw.Document> generateDailyReport(
    List<Payment> payments,
    DateTime date,
  ) async {
    final pdf = pw.Document(
      title: 'Daily Collection Report - ${_dateFormat.format(date)}',
      author: 'Weekly Collection Manager',
    );

    final totalAmount = payments.fold<double>(
      0.0,
      (sum, p) => sum + p.amount,
    );

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        header: (context) => _buildReportHeader(
          'Daily Collection Report',
          'Date: ${_dateFormat.format(date)}',
        ),
        footer: (context) => _buildReportFooter(context),
        build: (context) => [
          // Summary section
          pw.Container(
            padding: const pw.EdgeInsets.all(12),
            margin: const pw.EdgeInsets.only(bottom: 16),
            decoration: pw.BoxDecoration(
              color: PdfColors.blue50,
              borderRadius: pw.BorderRadius.circular(4),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'Total Collections: ${payments.length} payments',
                  style: pw.TextStyle(
                    fontSize: 12,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.Text(
                  'Total Amount: ${_currencyFormat.format(totalAmount)}',
                  style: pw.TextStyle(
                    fontSize: 14,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.blue900,
                  ),
                ),
              ],
            ),
          ),

          // Payments table
          if (payments.isEmpty)
            pw.Center(
              child: pw.Padding(
                padding: const pw.EdgeInsets.all(32),
                child: pw.Text(
                  'No payments recorded on this date.',
                  style: const pw.TextStyle(
                    fontSize: 14,
                    color: PdfColors.grey600,
                  ),
                ),
              ),
            )
          else
            pw.TableHelper.fromTextArray(
              headerStyle: pw.TextStyle(
                fontSize: 10,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.white,
              ),
              headerDecoration: const pw.BoxDecoration(
                color: PdfColors.blue800,
              ),
              headerAlignment: pw.Alignment.centerLeft,
              cellStyle: const pw.TextStyle(fontSize: 9),
              cellPadding: const pw.EdgeInsets.symmetric(
                horizontal: 6,
                vertical: 4,
              ),
              cellAlignments: {
                0: pw.Alignment.center,
                1: pw.Alignment.centerLeft,
                2: pw.Alignment.centerRight,
                3: pw.Alignment.center,
                4: pw.Alignment.center,
                5: pw.Alignment.centerLeft,
              },
              headers: ['#', 'Customer', 'Amount', 'Mode', 'Week', 'Remarks'],
              data: payments.asMap().entries.map((entry) {
                final index = entry.key + 1;
                final payment = entry.value;
                return [
                  index.toString(),
                  payment.customerName ?? 'Customer #${payment.customerId}',
                  _currencyFormat.format(payment.amount),
                  payment.paymentMode.toUpperCase(),
                  'Week ${payment.weekNumbers.join(", ")}',
                  payment.remarks ?? '-',
                ];
              }).toList(),
            ),
        ],
      ),
    );

    return pdf;
  }

  // ---------------------------------------------------------------------------
  // Customer Ledger Report
  // ---------------------------------------------------------------------------

  /// Generates a detailed payment ledger PDF for a single [customer].
  ///
  /// The report includes:
  /// - Customer details (name, phone, address, loan info)
  /// - Payment progress summary
  /// - A chronological table of all [payments] made
  static Future<pw.Document> generateCustomerLedger(
    Customer customer,
    List<Payment> payments,
  ) async {
    final pdf = pw.Document(
      title: 'Customer Ledger - ${customer.name}',
      author: 'Weekly Collection Manager',
    );

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        header: (context) => _buildReportHeader(
          'Customer Ledger',
          'Generated on: ${_dateFormat.format(DateTime.now())}',
        ),
        footer: (context) => _buildReportFooter(context),
        build: (context) => [
          // Customer information card
          pw.Container(
            padding: const pw.EdgeInsets.all(12),
            margin: const pw.EdgeInsets.only(bottom: 16),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColors.grey400),
              borderRadius: pw.BorderRadius.circular(4),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  customer.name,
                  style: pw.TextStyle(
                    fontSize: 16,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 8),
                _buildInfoRow('Phone', customer.phone),
                _buildInfoRow('Address', customer.address),
                pw.Divider(color: PdfColors.grey300),
                pw.SizedBox(height: 4),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    _buildInfoColumn(
                      'Loan Amount',
                      _currencyFormat.format(customer.loanAmount),
                    ),
                    _buildInfoColumn(
                      'Weekly Amount',
                      _currencyFormat.format(customer.weeklyAmount),
                    ),
                    _buildInfoColumn(
                      'Total Weeks',
                      customer.totalWeeks.toString(),
                    ),
                  ],
                ),
                pw.SizedBox(height: 8),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    _buildInfoColumn(
                      'Start Date',
                      _dateFormat.format(customer.startDate),
                    ),
                    _buildInfoColumn(
                      'Paid Amount',
                      _currencyFormat.format(customer.paidAmount),
                    ),
                    _buildInfoColumn(
                      'Balance',
                      _currencyFormat.format(customer.balanceAmount),
                    ),
                  ],
                ),
                pw.SizedBox(height: 8),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    _buildInfoColumn(
                      'Status',
                      customer.status.toUpperCase(),
                    ),
                    _buildInfoColumn(
                      'Completed Weeks',
                      '${customer.completedWeeks} / ${customer.totalWeeks}',
                    ),
                    _buildInfoColumn(
                      'Progress',
                      '${(customer.progressPercent * 100).toStringAsFixed(1)}%',
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Payment history heading
          pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 8),
            child: pw.Text(
              'Payment History',
              style: pw.TextStyle(
                fontSize: 14,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ),

          // Payment history table
          if (payments.isEmpty)
            pw.Center(
              child: pw.Padding(
                padding: const pw.EdgeInsets.all(24),
                child: pw.Text(
                  'No payments recorded yet.',
                  style: const pw.TextStyle(
                    fontSize: 12,
                    color: PdfColors.grey600,
                  ),
                ),
              ),
            )
          else
            pw.TableHelper.fromTextArray(
              headerStyle: pw.TextStyle(
                fontSize: 10,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.white,
              ),
              headerDecoration: const pw.BoxDecoration(
                color: PdfColors.blue800,
              ),
              headerAlignment: pw.Alignment.centerLeft,
              cellStyle: const pw.TextStyle(fontSize: 9),
              cellPadding: const pw.EdgeInsets.symmetric(
                horizontal: 6,
                vertical: 4,
              ),
              cellAlignments: {
                0: pw.Alignment.center,
                1: pw.Alignment.center,
                2: pw.Alignment.centerRight,
                3: pw.Alignment.center,
                4: pw.Alignment.centerLeft,
              },
              headers: ['Week', 'Date', 'Amount', 'Mode', 'Remarks'],
              data: payments.map((payment) {
                return [
                  'Week ${payment.weekNumbers.join(", ")}',
                  _shortDateFormat.format(payment.paymentDate),
                  _currencyFormat.format(payment.amount),
                  payment.paymentMode.toUpperCase(),
                  payment.remarks ?? '-',
                ];
              }).toList(),
            ),
        ],
      ),
    );

    return pdf;
  }

  // ---------------------------------------------------------------------------
  // Outstanding Report
  // ---------------------------------------------------------------------------

  /// Generates a PDF report of all customers with outstanding balances.
  ///
  /// The report includes:
  /// - A summary of total outstanding and number of customers
  /// - A table listing each customer with their loan, paid, balance, and status
  static Future<pw.Document> generateOutstandingReport(
    List<Customer> customers,
  ) async {
    final pdf = pw.Document(
      title: 'Outstanding Report',
      author: 'Weekly Collection Manager',
    );

    final totalOutstanding = customers.fold<double>(
      0.0,
      (sum, c) => sum + c.balanceAmount,
    );

    // Filter to only customers with a positive balance.
    final customersWithBalance =
        customers.where((c) => c.balanceAmount > 0).toList();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        header: (context) => _buildReportHeader(
          'Outstanding Report',
          'Generated on: ${_dateFormat.format(DateTime.now())}',
        ),
        footer: (context) => _buildReportFooter(context),
        build: (context) => [
          // Summary section
          pw.Container(
            padding: const pw.EdgeInsets.all(12),
            margin: const pw.EdgeInsets.only(bottom: 16),
            decoration: pw.BoxDecoration(
              color: PdfColors.red50,
              borderRadius: pw.BorderRadius.circular(4),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'Customers with Balance: ${customersWithBalance.length}',
                  style: pw.TextStyle(
                    fontSize: 12,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.Text(
                  'Total Outstanding: ${_currencyFormat.format(totalOutstanding)}',
                  style: pw.TextStyle(
                    fontSize: 14,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.red900,
                  ),
                ),
              ],
            ),
          ),

          // Outstanding table
          if (customersWithBalance.isEmpty)
            pw.Center(
              child: pw.Padding(
                padding: const pw.EdgeInsets.all(32),
                child: pw.Text(
                  'No outstanding balances found.',
                  style: const pw.TextStyle(
                    fontSize: 14,
                    color: PdfColors.grey600,
                  ),
                ),
              ),
            )
          else
            pw.TableHelper.fromTextArray(
              headerStyle: pw.TextStyle(
                fontSize: 9,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.white,
              ),
              headerDecoration: const pw.BoxDecoration(
                color: PdfColors.red800,
              ),
              headerAlignment: pw.Alignment.centerLeft,
              cellStyle: const pw.TextStyle(fontSize: 8),
              cellPadding: const pw.EdgeInsets.symmetric(
                horizontal: 4,
                vertical: 3,
              ),
              cellAlignments: {
                0: pw.Alignment.center,
                1: pw.Alignment.centerLeft,
                2: pw.Alignment.centerLeft,
                3: pw.Alignment.centerRight,
                4: pw.Alignment.centerRight,
                5: pw.Alignment.centerRight,
                6: pw.Alignment.center,
                7: pw.Alignment.center,
              },
              headers: [
                '#',
                'Name',
                'Phone',
                'Loan',
                'Paid',
                'Balance',
                'Weeks',
                'Status',
              ],
              data: customersWithBalance.asMap().entries.map((entry) {
                final index = entry.key + 1;
                final customer = entry.value;
                return [
                  index.toString(),
                  customer.name,
                  customer.phone,
                  _currencyFormat.format(customer.loanAmount),
                  _currencyFormat.format(customer.paidAmount),
                  _currencyFormat.format(customer.balanceAmount),
                  '${customer.completedWeeks}/${customer.totalWeeks}',
                  customer.isOverdue ? 'OVERDUE' : customer.status.toUpperCase(),
                ];
              }).toList(),
            ),
        ],
      ),
    );

    return pdf;
  }

  // ---------------------------------------------------------------------------
  // Shared Layout Helpers
  // ---------------------------------------------------------------------------

  /// Builds the standard report header with app name, title, and subtitle.
  static pw.Widget _buildReportHeader(String title, String subtitle) {
    return pw.Container(
      margin: const pw.EdgeInsets.only(bottom: 16),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'Weekly Collection Manager',
                style: pw.TextStyle(
                  fontSize: 18,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.blue900,
                ),
              ),
              pw.Text(
                subtitle,
                style: const pw.TextStyle(
                  fontSize: 10,
                  color: PdfColors.grey600,
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            title,
            style: pw.TextStyle(
              fontSize: 14,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.Divider(color: PdfColors.blue800, thickness: 1.5),
        ],
      ),
    );
  }

  /// Builds the standard report footer with page numbers.
  static pw.Widget _buildReportFooter(pw.Context context) {
    return pw.Container(
      margin: const pw.EdgeInsets.only(top: 8),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            'Weekly Collection Manager',
            style: const pw.TextStyle(
              fontSize: 8,
              color: PdfColors.grey500,
            ),
          ),
          pw.Text(
            'Page ${context.pageNumber} of ${context.pagesCount}',
            style: const pw.TextStyle(
              fontSize: 8,
              color: PdfColors.grey500,
            ),
          ),
        ],
      ),
    );
  }

  /// Builds a labeled info row for the customer ledger card.
  static pw.Widget _buildInfoRow(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(
        children: [
          pw.SizedBox(
            width: 80,
            child: pw.Text(
              '$label:',
              style: pw.TextStyle(
                fontSize: 10,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.grey700,
              ),
            ),
          ),
          pw.Expanded(
            child: pw.Text(
              value,
              style: const pw.TextStyle(fontSize: 10),
            ),
          ),
        ],
      ),
    );
  }

  /// Builds a stacked label + value column for the customer details grid.
  static pw.Widget _buildInfoColumn(String label, String value) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          label,
          style: pw.TextStyle(
            fontSize: 8,
            fontWeight: pw.FontWeight.bold,
            color: PdfColors.grey600,
          ),
        ),
        pw.SizedBox(height: 2),
        pw.Text(
          value,
          style: pw.TextStyle(
            fontSize: 10,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
      ],
    );
  }
}
