import 'package:material_ui/material_ui.dart';

import '../../../../core/receipt/receipt_formatter.dart';
import '../../../../data/models/transaksi.dart';

/// Pratinjau struk thermal monospaced yang juga dirender menjadi PNG untuk dibagikan ke WhatsApp.
final class ReceiptPreviewCard extends StatelessWidget {
  const ReceiptPreviewCard({
    super.key,
    required this.transaksi,
    required this.paperWidthMm,
  });

  final Transaksi transaksi;
  final int paperWidthMm;

  @override
  Widget build(BuildContext context) {
    final formatter = ReceiptFormatter.fromPaperWidthMm(paperWidthMm);
    final lines = formatter.buildReceiptLines(transaksi.toReceiptPayload());

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFCBD5E1)),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x0F0F172A),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (final line in lines)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 1.5),
              child: Text(
                line.text,
                textAlign: switch (line.align) {
                  ReceiptLineAlign.left => TextAlign.left,
                  ReceiptLineAlign.center => TextAlign.center,
                  ReceiptLineAlign.right => TextAlign.right,
                },
                style: TextStyle(
                  fontFamily: 'monospace',
                  fontSize: line.large ? 15 : (paperWidthMm >= 80 ? 11.5 : 12.5),
                  fontWeight: line.bold ? FontWeight.w700 : FontWeight.w400,
                  color: const Color(0xFF0F172A),
                  height: 1.35,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
