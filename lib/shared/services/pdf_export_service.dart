import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';

import '../../features/mascotas/data/models/mascota_model.dart';
import '../../features/mascotas/data/models/historial_model.dart';

class PdfExportService {
  static Future<void> exportarHistorialMedico({
    required MascotaModel mascota,
    required List<HistorialModel> historial,
    required String ownerName,
  }) async {
    final pdf = pw.Document();
    final dateFormat = DateFormat('dd/MM/yyyy');

    final pesoRecord = historial
        .where((h) => h.tipoRegistro == 'peso' && h.datosExtra['peso_kg'] != null)
        .toList()
      ..sort((a, b) => b.fechaEvento.compareTo(a.fechaEvento));
    final pesoActual = pesoRecord.isNotEmpty
        ? '${pesoRecord.first.datosExtra["peso_kg"]} kg'
        : 'No registrado';

    final fontRegular = await PdfGoogleFonts.interRegular();
    final fontBold = await PdfGoogleFonts.interBold();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        theme: pw.ThemeData.withFont(
          base: fontRegular,
          bold: fontBold,
        ),
        build: (context) => [
          
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text('Pet Manager',
                      style: pw.TextStyle(
                          fontSize: 24,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.blue900)),
                  pw.Text('Historial Médico Digital',
                      style: const pw.TextStyle(fontSize: 12, color: PdfColors.grey700)),
                ],
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text('Fecha: ${dateFormat.format(DateTime.now())}'),
                  pw.Text('ID Mascota: ${mascota.id.substring(0, 8)}'),
                ],
              ),
            ],
          ),
          pw.Divider(thickness: 2, color: PdfColors.blue800),
          pw.SizedBox(height: 20),

          pw.Header(level: 1, text: 'Datos de la Mascota'),
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    _buildInfoRow('Nombre', mascota.nombre),
                    _buildInfoRow('Especie', mascota.especie),
                    _buildInfoRow('Raza', mascota.raza ?? 'Sin raza'),
                    _buildInfoRow('Sexo', mascota.sexo ?? 'No especificado'),
                    _buildInfoRow('Edad', mascota.edadTexto),
                  ],
                ),
              ),
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    _buildInfoRow('Dueño', ownerName),
                    _buildInfoRow('Último Peso', pesoActual),
                  ],
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 30),

          pw.Header(level: 1, text: 'Historial Clínico'),
          if (historial.isEmpty)
            pw.Text('No hay registros médicos disponibles.',
                style: pw.TextStyle(fontStyle: pw.FontStyle.italic))
          else
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
              columnWidths: {
                0: const pw.FixedColumnWidth(80),
                1: const pw.FixedColumnWidth(100),
                2: const pw.FlexColumnWidth(),
              },
              children: [
                
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                  children: [
                    _buildCell('Fecha', isHeader: true),
                    _buildCell('Tipo', isHeader: true),
                    _buildCell('Descripción / Observaciones', isHeader: true),
                  ],
                ),
                
                ...historial.map((item) => pw.TableRow(
                      children: [
                        _buildCell(dateFormat.format(item.fechaEvento)),
                        _buildCell(item.tipoRegistro.toUpperCase()),
                        _buildCell('${item.titulo}\n${item.descripcion ?? ""}'),
                      ],
                    )),
              ],
            ),

          pw.SizedBox(height: 40),
          pw.Divider(color: PdfColors.grey400),
          pw.Align(
            alignment: pw.Alignment.center,
            child: pw.Text(
              'Documento generado por Pet Manager App. La información contenida es responsabilidad del usuario.',
              style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
              textAlign: pw.TextAlign.center,
            ),
          ),
        ],
      ),
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
      name: 'historial_${mascota.nombre.toLowerCase()}.pdf',
    );
  }

  static pw.Widget _buildInfoRow(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(
        children: [
          pw.Text('$label: ', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10)),
          pw.Text(value, style: const pw.TextStyle(fontSize: 10)),
        ],
      ),
    );
  }

  static pw.Widget _buildCell(String text, {bool isHeader = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(5),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: 9,
          fontWeight: isHeader ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
      ),
    );
  }
}
