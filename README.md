# Tiendita — Inventario y punto de venta

App móvil en Flutter para administrar una tiendita: inventario de productos con fotos, punto de venta con cobro y cambio, e historial de ventas. Es el proyecto integrador (Hito 2) y se conecta a un backend en Spring Boot con PostgreSQL.

- **Backend (Spring Boot):** https://github.com/JesusUc18/market-backend-2026-3-b
- **Imágenes:** Supabase Storage (bucket público `productos`)
- **Autenticación:** Firebase Auth (correo/contraseña y Google)

## Funcionalidades

**Acceso**
- Login animado con el oso de Rive (sigue el texto, se tapa los ojos con la contraseña y celebra o se pone triste con el resultado).
- Registro, recuperación de contraseña e inicio de sesión con Google.

**Inventario**
- Catálogo en tarjetas con imagen, categoría, precio formateado e indicador de stock ("Poco stock" con 5 unidades o menos, "Agotado" con 0).
- CRUD completo contra el backend: crear, editar y eliminar productos (`GET/POST/PUT/DELETE /products`).
- Fotos de productos tomadas con la **cámara o la galería**, reducidas a 1024 px y subidas a Supabase Storage. La URL pública se llena sola en el formulario.
- Búsqueda por nombre (sin importar acentos), **búsqueda por voz**, chips por categoría, filtro de alertas de stock y orden.
- Ficha del producto con ajuste rápido de stock.
- Vista **"Servidor no disponible"** con botón *Reintentar* cuando el backend está apagado.

**Ventas (punto de venta)**
- Carrito que respeta el stock disponible.
- Cobro en efectivo (con cálculo del cambio) o con tarjeta.
- El backend descuenta el stock en una transacción y rechaza la venta si no alcanza.
- Historial de ventas agrupado por día y pantalla de resumen.

**Ajustes**
- Gafete del usuario: foto o avatar, nombre, correo, UID, fecha de creación de la cuenta y cerrar sesión.
- Modo claro u oscuro.
- Dirección del servidor configurable, con botón *Probar* y atajo *Cable USB*.

**Extras:** búsqueda por voz (`speech_to_text`) y animación Lottie de éxito.

## Tecnologías

Flutter 3 (Dart 3) · Rive · Lottie · Firebase Auth · google_sign_in · http · image_picker · speech_to_text · shared_preferences · Supabase Storage (API REST) · Spring Boot · PostgreSQL

## Estructura

```
lib/
├── main.dart                 # Arranque, Firebase y tema
├── models/                   # Product, Sale
├── screens/                  # Login, registro, inventario, formulario, POS, cobro, ventas, resumen, ajustes
├── services/
│   ├── auth_service.dart     # Firebase Auth + Google
│   ├── product_api.dart      # CRUD /products
│   ├── sales_api.dart        # /purchases
│   ├── storage_api.dart      # Subida de imágenes a Supabase Storage
│   └── server_config.dart    # Dirección del backend (guardada en el teléfono)
├── state/                    # inventoryStore, cartStore, salesStore (ChangeNotifier)
├── theme/                    # Paleta, fuente Nunito, modo claro/oscuro
└── widgets/                  # Componentes reutilizables, búsqueda por voz, animación de éxito
```

## Cómo correrlo

### 1. Backend
Clona y arranca [market-backend-2026-3-b](https://github.com/JesusUc18/market-backend-2026-3-b) (puerto **8090**, PostgreSQL con la base `market`):

```bash
./gradlew bootRun
```

### 2. Credenciales (no están en el repositorio)
| Archivo | Cómo obtenerlo |
|---|---|
| `lib/firebase_options.dart` | `flutterfire configure` con tu proyecto de Firebase |
| `android/app/google-services.json` | Consola de Firebase → app Android (registra la huella SHA-1 para Google Sign-In) |
| `lib/supabase_config.dart` | Copia `lib/supabase_config.example.dart` y pega la URL y la llave *publishable* de tu proyecto |

### 3. App
```bash
flutter pub get
flutter run
```

### Conexión con el backend
La dirección se cambia desde **Ajustes → Servidor**:

| Dispositivo | Dirección |
|---|---|
| Teléfono con cable USB | `http://localhost:8090` (antes ejecuta `adb reverse tcp:8090 tcp:8090`) |
| Teléfono por Wi‑Fi o VPN | `http://IP_DE_LA_PC:8090` |
| Emulador Android | `http://10.0.2.2:8090` |

### APK
```bash
flutter build apk --release
# build/app/outputs/flutter-apk/app-release.apk
```
