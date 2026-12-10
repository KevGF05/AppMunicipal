# App Municipal para iPhone

Versión nativa para iOS (SwiftUI) de la app Android. Usa el mismo backend, sin cambios.

- iOS 16 o posterior, solo iPhone.
- Xcode 16 o posterior.
- Sin dependencias externas ni claves: los mapas usan Apple Maps.
- Identificador `com.kevingalindo.reportesviales`, versión 3.0 (17), igual que en Android.

## Ejecutar

1. Instale Xcode desde la App Store y ábralo una vez para completar la instalación (incluya la plataforma iOS).
2. Abra `AppMunicipal.xcodeproj`.
3. Elija un simulador de iPhone y presione Ejecutar (⌘R). En el simulador, "Tomar fotografía" abre la fototeca porque no hay cámara.

En un iPhone físico: pestaña **Signing & Capabilities**, elija su equipo (sirve un Apple ID gratuito; la instalación caduca a los 7 días) y active el modo desarrollador en el teléfono.

## Configuración

`Config/App.xcconfig` define el servidor. Para usar otro, copie `Config/Local.xcconfig.example` como `Config/Local.xcconfig`.

## Estructura

| Carpeta | Contenido | Equivalente Android |
|---|---|---|
| `App` | Arranque y rutas | `AndroidManifest`, `AppMunicipalApplication` |
| `Datos` | API, modelos, validación, códigos locales | `data`, `model`, `validation`, `util` |
| `Sesion` | Sesión de 30 minutos y navegación | `TokenStore`, `PersonalSessionActivity` |
| `Notificaciones` | Avisos de tickets | `notifications` |
| `UI` | Pantallas | `ui` y layouts XML |

## Diferencias con Android

- **Mapas:** Apple Maps en lugar de Google Maps.
- **Sesión:** el token se guarda en el llavero de iOS.
- **Avisos en segundo plano:** iOS decide cuándo ejecutar la consulta; 15 minutos es el mínimo, no una garantía. Para avisos inmediatos hace falta APNs y cambios en el backend.
- **Fotos:** se reducen a 2048 px y se eliminan todos los metadatos.
- **Espera del servidor:** 120 s, porque Render gratuito tarda en despertar.
- **Textos:** se corrigieron las tildes y "Dashboard" pasó a "Panel".

## Antes de publicar en App Store

- Cuenta del Apple Developer Program.
- Actualizar la política de privacidad: menciona solo Android y Google Maps.
- `UIDesignRequiresCompatibility` (en `Info.plist`) conserva la barra clásica en iOS 26. Es una opción temporal de Apple: si su versión de Xcode la ignora, revise el contraste de los botones de la barra.
- Declarar en App Store Connect los mismos datos que `PrivacyInfo.xcprivacy`.
