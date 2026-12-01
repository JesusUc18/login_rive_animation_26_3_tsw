import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:login_rive_animation_26_3_tsw/models/product.dart';
import 'package:login_rive_animation_26_3_tsw/services/product_api.dart';
import 'package:login_rive_animation_26_3_tsw/services/storage_api.dart';

// Formulario para crear (POST) o editar (PUT) un producto.
// Regresa `true` con Navigator.pop si se guardó.
class ProductFormScreen extends StatefulWidget {
  const ProductFormScreen({super.key, this.product, required this.categories});

  // null = producto nuevo
  final Product? product;

  // Categorías conocidas: id -> nombre
  final Map<int, String> categories;

  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _nameCtrl = TextEditingController(text: widget.product?.name);
  late final _priceCtrl = TextEditingController(
    text: widget.product?.price.toStringAsFixed(2),
  );
  late final _stockCtrl = TextEditingController(
    text: widget.product?.stock.toString(),
  );
  late final _imageCtrl = TextEditingController(text: widget.product?.imageUrl);
  late final _categoryIdCtrl = TextEditingController(
    text: widget.product?.categoryId.toString(),
  );

  late int? _categoryId = widget.product?.categoryId;
  late bool _active = widget.product?.active ?? true;
  bool _saving = false;

  // Foto elegida en el teléfono mientras se sube a Supabase
  Uint8List? _localImage;
  bool _uploading = false;

  bool get _isEditing => widget.product != null;

  // true en cuanto el usuario cambia algo (para avisar antes de salir)
  bool _dirty = false;

  @override
  void initState() {
    super.initState();
    // Vista previa de la imagen al escribir la URL
    _imageCtrl.addListener(() => setState(() {}));
    for (final c in [_nameCtrl, _priceCtrl, _stockCtrl, _imageCtrl]) {
      c.addListener(_markDirty);
    }
  }

  void _markDirty() {
    if (!_dirty) setState(() => _dirty = true);
  }

  // Botones - / + del stock
  void _changeStock(int delta) {
    final current = int.tryParse(_stockCtrl.text.trim()) ?? 0;
    final next = (current + delta).clamp(0, 999999);
    _stockCtrl.text = '$next';
  }

  // Toma una foto o la elige de la galería y la sube a Supabase Storage.
  // Al terminar, la URL pública queda en el campo de imagen.
  Future<void> _pickImage(ImageSource source) async {
    final XFile? file;
    try {
      file = await ImagePicker().pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 80,
      );
    } on PlatformException {
      _showError(
        source == ImageSource.camera
            ? 'No se pudo abrir la cámara. Revisa los permisos de la app.'
            : 'No se pudo abrir la galería. Revisa los permisos de la app.',
      );
      return;
    }
    if (file == null) return; // el usuario canceló

    final bytes = await file.readAsBytes();
    if (!mounted) return;
    setState(() {
      _localImage = bytes;
      _uploading = true;
    });

    try {
      final url = await StorageApi.uploadProductImage(bytes, file.name);
      if (!mounted) return;
      _imageCtrl.text = url;
      setState(() => _uploading = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Imagen subida')));
    } on StorageException catch (e) {
      if (!mounted) return;
      setState(() {
        _uploading = false;
        _localImage = null;
      });
      _showError(e.message);
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
  }

  Future<bool> _confirmDiscard() async {
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Descartar cambios?'),
        content: const Text('Los cambios que hiciste no se guardarán.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Seguir editando'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Descartar'),
          ),
        ],
      ),
    );
    return discard == true;
  }

  Widget _section(String title) => Padding(
    padding: const EdgeInsets.only(top: 24, bottom: 10),
    child: Text(
      title,
      style: Theme.of(context).textTheme.titleSmall?.copyWith(
        fontWeight: FontWeight.w700,
        color: Theme.of(context).colorScheme.primary,
      ),
    ),
  );

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    final categoryId = widget.categories.isEmpty
        ? int.parse(_categoryIdCtrl.text.trim())
        : _categoryId!;

    final product = Product(
      productId: widget.product?.productId,
      name: _nameCtrl.text.trim(),
      categoryId: categoryId,
      price: double.parse(_priceCtrl.text.trim()),
      stock: int.parse(_stockCtrl.text.trim()),
      active: _active,
      imageUrl: _imageCtrl.text.trim(),
    );

    setState(() => _saving = true);
    try {
      if (_isEditing) {
        await ProductApi.update(widget.product!.productId!, product);
      } else {
        await ProductApi.create(product);
      }
      if (!mounted) return;
      _dirty = false;
      Navigator.pop(context, true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: const Text(
              'No se pudo guardar el producto. Revisa el servidor e inténtalo de nuevo.',
            ),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
    }
  }

  String? _required(String? v) =>
      (v == null || v.trim().isEmpty) ? 'Campo obligatorio' : null;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final imageUrl = _imageCtrl.text.trim();

    return PopScope(
      // Si hay cambios sin guardar, preguntar antes de salir
      canPop: !_dirty || _saving,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await _confirmDiscard() && context.mounted) {
          Navigator.pop(context, false);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_isEditing ? 'Editar producto' : 'Nuevo producto'),
        ),
        // Botón Guardar siempre visible, arriba del teclado
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              8,
              20,
              12 + MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: FilledButton.icon(
              onPressed: (_saving || _uploading) ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    )
                  : const Icon(Icons.save_rounded),
              label: Text(_isEditing ? 'Guardar cambios' : 'Crear producto'),
            ),
          ),
        ),
        body: SafeArea(
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              children: [
                // Vista previa de la imagen
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    height: 160,
                    color: scheme.surfaceContainerHighest,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (_localImage != null && _uploading)
                          Image.memory(_localImage!, fit: BoxFit.cover)
                        else if (imageUrl.isEmpty)
                          Icon(
                            Icons.image_outlined,
                            size: 48,
                            color: scheme.onSurfaceVariant,
                          )
                        else
                          Image.network(
                            imageUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => Icon(
                              Icons.image_not_supported_outlined,
                              size: 48,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        // Velo con indicador mientras se sube
                        if (_uploading)
                          Container(
                            color: Colors.black45,
                            alignment: Alignment.center,
                            child: const Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                CircularProgressIndicator(color: Colors.white),
                                SizedBox(height: 10),
                                Text(
                                  'Subiendo imagen…',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                // Subir imagen a Supabase desde el teléfono
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _uploading
                            ? null
                            : () => _pickImage(ImageSource.camera),
                        icon: const Icon(Icons.photo_camera_outlined),
                        label: const Text('Cámara'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _uploading
                            ? null
                            : () => _pickImage(ImageSource.gallery),
                        icon: const Icon(Icons.photo_library_outlined),
                        label: const Text('Galería'),
                      ),
                    ),
                  ],
                ),
                _section('Información'),
                TextFormField(
                  controller: _nameCtrl,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Nombre',
                    prefixIcon: Icon(Icons.shopping_bag_outlined),
                  ),
                  validator: _required,
                ),
                const SizedBox(height: 14),
                if (widget.categories.isNotEmpty)
                  DropdownButtonFormField<int>(
                    initialValue: widget.categories.containsKey(_categoryId)
                        ? _categoryId
                        : null,
                    decoration: const InputDecoration(
                      labelText: 'Categoría',
                      prefixIcon: Icon(Icons.sell_outlined),
                    ),
                    items: widget.categories.entries
                        .map(
                          (e) => DropdownMenuItem(
                            value: e.key,
                            child: Text(e.value),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => setState(() {
                      _categoryId = v;
                      _dirty = true;
                    }),
                    validator: (v) => v == null ? 'Elige una categoría' : null,
                  )
                else
                  TextFormField(
                    controller: _categoryIdCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'ID de categoría',
                      prefixIcon: Icon(Icons.sell_outlined),
                    ),
                    validator: (v) => int.tryParse(v?.trim() ?? '') == null
                        ? 'Escribe un número'
                        : null,
                  ),
                _section('Precio e inventario'),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _priceCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        // Solo números con hasta 2 decimales
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                            RegExp(r'^\d*\.?\d{0,2}'),
                          ),
                        ],
                        decoration: const InputDecoration(
                          labelText: 'Precio',
                          prefixText: '\$ ',
                        ),
                        validator: (v) {
                          final n = double.tryParse(v?.trim() ?? '');
                          if (n == null) return 'Precio inválido';
                          if (n < 0) return 'No puede ser negativo';
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _stockCtrl,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        textAlign: TextAlign.center,
                        decoration: InputDecoration(
                          labelText: 'Stock',
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 16,
                          ),
                          prefixIcon: IconButton(
                            tooltip: 'Quitar uno',
                            icon: const Icon(Icons.remove_rounded),
                            onPressed: () => _changeStock(-1),
                          ),
                          suffixIcon: IconButton(
                            tooltip: 'Agregar uno',
                            icon: const Icon(Icons.add_rounded),
                            onPressed: () => _changeStock(1),
                          ),
                        ),
                        validator: (v) {
                          final n = int.tryParse(v?.trim() ?? '');
                          if (n == null) return 'Número entero';
                          if (n < 0) return 'No puede ser negativo';
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 6, left: 4),
                  child: Text(
                    'Con ${Product.lowStockLimit} unidades o menos se marca como "Poco stock".',
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ),
                _section('Imagen y visibilidad'),
                TextFormField(
                  controller: _imageCtrl,
                  keyboardType: TextInputType.url,
                  decoration: const InputDecoration(
                    labelText: 'URL de la imagen (Supabase)',
                    helperText: 'Se llena sola al subir una foto',
                    prefixIcon: Icon(Icons.link_rounded),
                  ),
                  validator: (v) {
                    final text = v?.trim() ?? '';
                    if (text.isEmpty) return null;
                    final uri = Uri.tryParse(text);
                    return (uri == null || !uri.hasScheme)
                        ? 'URL inválida'
                        : null;
                  },
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Producto activo'),
                  subtitle: const Text('Los inactivos se ven atenuados'),
                  value: _active,
                  onChanged: (v) => setState(() {
                    _active = v;
                    _dirty = true;
                  }),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _priceCtrl.dispose();
    _stockCtrl.dispose();
    _imageCtrl.dispose();
    _categoryIdCtrl.dispose();
    super.dispose();
  }
}
