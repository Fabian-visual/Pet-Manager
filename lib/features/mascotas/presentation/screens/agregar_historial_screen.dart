import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_theme.dart';
import '../../data/models/historial_model.dart';
import '../../data/repositories/mascotas_repository.dart';
import '../providers/mascotas_provider.dart';
import '../../../../shared/services/notification_service.dart';

class AgregarHistorialScreen extends ConsumerStatefulWidget {
  final String mascotaId;
  final String mascotaNombre;
  
  final HistorialModel? itemExistente;

  const AgregarHistorialScreen({
    required this.mascotaId,
    required this.mascotaNombre,
    this.itemExistente,
    super.key,
  });

  @override
  ConsumerState<AgregarHistorialScreen> createState() =>
      _AgregarHistorialScreenState();
}

class _AgregarHistorialScreenState extends ConsumerState<AgregarHistorialScreen> {
  final _formKey = GlobalKey<FormState>();
  final _tituloCtrl = TextEditingController();
  final _descripcionCtrl = TextEditingController();

  final _veterinarioCtrl = TextEditingController();
  final _pesoCtrl = TextEditingController();
  final _alergiaACtrl = TextEditingController();
  final _reaccionCtrl = TextEditingController();
  final _productoCtrl = TextEditingController();

  TipoRegistro _tipoSeleccionado = TipoRegistro.vacuna;
  DateTime _fechaEvento = DateTime.now();
  DateTime? _proximaFecha;
  bool _cargando = false;

  bool get _esEdicion => widget.itemExistente != null;

  @override
  void initState() {
    super.initState();
    if (_esEdicion) {
      final item = widget.itemExistente!;
      _tituloCtrl.text = item.titulo;
      _descripcionCtrl.text = item.descripcion ?? '';
      _tipoSeleccionado = item.tipoEnum;
      _fechaEvento = item.fechaEvento;
      _proximaFecha = item.proximaFecha;
      
      _veterinarioCtrl.text = (item.datosExtra['veterinario'] as String?) ?? '';
      _pesoCtrl.text = item.datosExtra['peso_kg']?.toString() ?? '';
      _alergiaACtrl.text = (item.datosExtra['alergia_a'] as String?) ?? '';
      _reaccionCtrl.text = (item.datosExtra['reaccion'] as String?) ?? '';
      _productoCtrl.text = (item.datosExtra['producto'] as String?) ?? '';
    }
  }

  @override
  void dispose() {
    _tituloCtrl.dispose();
    _descripcionCtrl.dispose();
    _veterinarioCtrl.dispose();
    _pesoCtrl.dispose();
    _alergiaACtrl.dispose();
    _reaccionCtrl.dispose();
    _productoCtrl.dispose();
    super.dispose();
  }

  Map<String, dynamic> _buildDatosExtra() {
    switch (_tipoSeleccionado) {
      case TipoRegistro.vacuna:
        return {
          'veterinario': _veterinarioCtrl.text.trim().isEmpty ? null : _veterinarioCtrl.text.trim(),
        };
      case TipoRegistro.desparasitacion:
      case TipoRegistro.antipulgas:
        return {
          'producto': _productoCtrl.text.trim().isEmpty ? null : _productoCtrl.text.trim(),
        };
      case TipoRegistro.consultaVeterinaria:
      case TipoRegistro.cirugia:
        return {
          'veterinario': _veterinarioCtrl.text.trim().isEmpty ? null : _veterinarioCtrl.text.trim(),
        };
      case TipoRegistro.alergia:
        return {
          'alergia_a': _alergiaACtrl.text.trim(),
          'reaccion': _reaccionCtrl.text.trim().isEmpty ? null : _reaccionCtrl.text.trim(),
        };
      case TipoRegistro.peso:
        return {
          'peso_kg': double.tryParse(_pesoCtrl.text.replaceAll(',', '.')),
        };
      default:
        return {};
    }
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _cargando = true);

    try {
      final repo = ref.read(mascotasRepositoryProvider);
      final datosExtra = _buildDatosExtra();

      await repo.agregarHistorial(
        mascotaId: widget.mascotaId,
        tipoRegistro: _tipoSeleccionado.dbValue,
        titulo: _tituloCtrl.text.trim(),
        descripcion: _descripcionCtrl.text.trim().isEmpty ? null : _descripcionCtrl.text.trim(),
        fechaEvento: _fechaEvento,
        proximaFecha: _proximaFecha,
        datosExtra: datosExtra,
      );

      if (_proximaFecha != null && _proximaFecha!.isAfter(DateTime.now())) {
        await NotificationService.instance.programarAlertaDeSalud(
          id: '${widget.mascotaId}_${_tipoSeleccionado.name}'.hashCode,
          mascotaNombre: widget.mascotaNombre,
          descripcion: _tituloCtrl.text.trim(),
          fechaAlerta: _proximaFecha!.subtract(const Duration(days: 1)),
        );
      }

      ref.invalidate(historialMedicoProvider(widget.mascotaId));
      ref.invalidate(alertasSaludProvider);

      if (mounted) {
        context.pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Registro guardado ✅'),
            backgroundColor: AppTheme.accentColor,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_esEdicion ? 'Editar registro' : 'Nuevo registro médico'),
        actions: [
          if (_cargando)
            const Padding(
              padding: EdgeInsets.all(16),
              child: SizedBox(
                width: 20, height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else
            TextButton(
              onPressed: _guardar,
              child: const Text('Guardar', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              
              const _Label('Tipo de registro *'),
              const SizedBox(height: 10),
              _TipoRegistroGrid(
                seleccionado: _tipoSeleccionado,
                onChanged: (t) => setState(() {
                  _tipoSeleccionado = t;
                  
                  if (_tituloCtrl.text.isEmpty || _esTituloSugerido()) {
                    _tituloCtrl.text = t.label;
                  }
                }),
              ),
              const SizedBox(height: 20),

              const _Label('Título *'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _tituloCtrl,
                decoration: const InputDecoration(hintText: 'Ej: Vacuna antirrábica, Revisión anual...'),
                textCapitalization: TextCapitalization.sentences,
                validator: (v) => v == null || v.trim().isEmpty ? 'El título es requerido' : null,
              ),
              const SizedBox(height: 16),

              _CamposDinamicos(
                tipo: _tipoSeleccionado,
                veterinarioCtrl: _veterinarioCtrl,
                pesoCtrl: _pesoCtrl,
                alergiaACtrl: _alergiaACtrl,
                reaccionCtrl: _reaccionCtrl,
                productoCtrl: _productoCtrl,
              ),

              const _Label('Fecha del evento *'),
              const SizedBox(height: 8),
              _FechaPicker(
                fecha: _fechaEvento,
                label: 'Fecha',
                icon: Icons.event,
                onChanged: (d) => setState(() => _fechaEvento = d),
                lastDate: DateTime.now(),
              ),
              const SizedBox(height: 16),

              if (_tipoSoportaProxima()) ...[
                const _Label('Próxima fecha / Recordatorio'),
                const SizedBox(height: 4),
                const Text(
                  'Se te notificará 1 día antes.',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
                const SizedBox(height: 8),
                _FechaPicker(
                  fecha: _proximaFecha,
                  label: 'Sin recordatorio',
                  icon: Icons.alarm,
                  onChanged: (d) => setState(() => _proximaFecha = d),
                  firstDate: DateTime.now(),
                  canClear: true,
                  onClear: () => setState(() => _proximaFecha = null),
                ),
                const SizedBox(height: 16),
              ],

              const _Label('Notas adicionales'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _descripcionCtrl,
                decoration: const InputDecoration(
                  hintText: 'Observaciones del veterinario, dosis, detalles...',
                  alignLabelWithHint: true,
                ),
                maxLines: 4,
                textCapitalization: TextCapitalization.sentences,
              ),
              const SizedBox(height: 32),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _cargando ? null : _guardar,
                  icon: const Icon(Icons.save_outlined),
                  label: Text(_esEdicion ? 'Actualizar registro' : 'Guardar registro'),
                ),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  bool _esTituloSugerido() {
    return TipoRegistro.values.any((t) => t.label == _tituloCtrl.text);
  }

  bool _tipoSoportaProxima() {
    return [
      TipoRegistro.vacuna,
      TipoRegistro.desparasitacion,
      TipoRegistro.antipulgas,
      TipoRegistro.consultaVeterinaria,
      TipoRegistro.peso,
    ].contains(_tipoSeleccionado);
  }
}

class _TipoRegistroGrid extends StatelessWidget {
  final TipoRegistro seleccionado;
  final ValueChanged<TipoRegistro> onChanged;

  const _TipoRegistroGrid({required this.seleccionado, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final tipos = TipoRegistro.values;
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 4,
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      children: tipos.map((tipo) {
        final selected = tipo == seleccionado;
        return GestureDetector(
          onTap: () => onChanged(tipo),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            decoration: BoxDecoration(
              color: selected ? AppTheme.primaryColor : AppTheme.primaryColor.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selected ? AppTheme.primaryColor : Colors.transparent,
                width: 2,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(tipo.emoji, style: const TextStyle(fontSize: 22)),
                const SizedBox(height: 4),
                Text(
                  _shortLabel(tipo),
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    color: selected ? Colors.white : AppTheme.primaryColor,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  String _shortLabel(TipoRegistro tipo) {
    switch (tipo) {
      case TipoRegistro.vacuna:               return 'Vacuna';
      case TipoRegistro.desparasitacion:      return 'Despar.';
      case TipoRegistro.antipulgas:           return 'Antipulgas';
      case TipoRegistro.consultaVeterinaria:  return 'Consulta';
      case TipoRegistro.cirugia:              return 'Cirugía';
      case TipoRegistro.alergia:              return 'Alergia';
      case TipoRegistro.peso:                 return 'Peso';
      case TipoRegistro.notaGeneral:          return 'Nota';
    }
  }
}

class _CamposDinamicos extends StatelessWidget {
  final TipoRegistro tipo;
  final TextEditingController veterinarioCtrl;
  final TextEditingController pesoCtrl;
  final TextEditingController alergiaACtrl;
  final TextEditingController reaccionCtrl;
  final TextEditingController productoCtrl;

  const _CamposDinamicos({
    required this.tipo,
    required this.veterinarioCtrl,
    required this.pesoCtrl,
    required this.alergiaACtrl,
    required this.reaccionCtrl,
    required this.productoCtrl,
  });

  @override
  Widget build(BuildContext context) {
    switch (tipo) {
      case TipoRegistro.vacuna:
      case TipoRegistro.consultaVeterinaria:
      case TipoRegistro.cirugia:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _Label('Veterinario / Clínica'),
            const SizedBox(height: 8),
            TextFormField(
              controller: veterinarioCtrl,
              decoration: const InputDecoration(
                hintText: 'Dr. López / Clínica VetPro',
                prefixIcon: Icon(Icons.medical_services_outlined),
              ),
            ),
            const SizedBox(height: 16),
          ],
        );
      case TipoRegistro.desparasitacion:
      case TipoRegistro.antipulgas:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _Label('Producto utilizado'),
            const SizedBox(height: 8),
            TextFormField(
              controller: productoCtrl,
              decoration: const InputDecoration(
                hintText: 'Ej: Nexgard, Bravecto, Advocate...',
                prefixIcon: Icon(Icons.medication_outlined),
              ),
            ),
            const SizedBox(height: 16),
          ],
        );
      case TipoRegistro.alergia:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _Label('Alérgico a *'),
            const SizedBox(height: 8),
            TextFormField(
              controller: alergiaACtrl,
              decoration: const InputDecoration(
                hintText: 'Ej: pollo, penicilina, látex...',
                prefixIcon: Icon(Icons.warning_amber_outlined),
              ),
              validator: (v) => v == null || v.trim().isEmpty ? 'Indica a qué es alérgico' : null,
            ),
            const SizedBox(height: 12),
            const _Label('Reacción observada'),
            const SizedBox(height: 8),
            TextFormField(
              controller: reaccionCtrl,
              decoration: const InputDecoration(
                hintText: 'Ej: dermatitis, vómito, anafilaxis...',
                prefixIcon: Icon(Icons.sick_outlined),
              ),
            ),
            const SizedBox(height: 16),
          ],
        );
      case TipoRegistro.peso:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _Label('Peso *'),
            const SizedBox(height: 8),
            TextFormField(
              controller: pesoCtrl,
              decoration: const InputDecoration(
                hintText: 'Ej: 12.5',
                prefixIcon: Icon(Icons.monitor_weight_outlined),
                suffixText: 'kg',
              ),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              validator: (v) {
                if (v == null || v.trim().isEmpty) return 'Ingresa el peso';
                if (double.tryParse(v.replaceAll(',', '.')) == null) return 'Número inválido';
                return null;
              },
            ),
            const SizedBox(height: 16),
          ],
        );
      default:
        return const SizedBox.shrink();
    }
  }
}

class _FechaPicker extends StatelessWidget {
  final DateTime? fecha;
  final String label;
  final IconData icon;
  final ValueChanged<DateTime> onChanged;
  final DateTime? firstDate;
  final DateTime? lastDate;
  final bool canClear;
  final VoidCallback? onClear;

  const _FechaPicker({
    required this.fecha,
    required this.label,
    required this.icon,
    required this.onChanged,
    this.firstDate,
    this.lastDate,
    this.canClear = false,
    this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: fecha ?? DateTime.now(),
          firstDate: firstDate ?? DateTime(2000),
          lastDate: lastDate ?? DateTime(2100),
        );
        if (picked != null) onChanged(picked);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: isDark ? AppTheme.darkCard : const Color(0xFFF0EEFF),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppTheme.primaryColor, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                fecha != null
                    ? DateFormat('d \'de\' MMMM \'de\' yyyy', 'es').format(fecha!)
                    : label,
                style: TextStyle(color: fecha != null ? null : Colors.grey, fontSize: 15),
              ),
            ),
            if (canClear && fecha != null)
              GestureDetector(
                onTap: onClear,
                child: const Icon(Icons.close, size: 18, color: Colors.grey),
              ),
          ],
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  final String text;
  const _Label(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(text, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14));
  }
}
