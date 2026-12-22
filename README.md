# Tsigo

[![CI](https://github.com/fstoga/Tsigo/actions/workflows/ci.yml/badge.svg)](https://github.com/fstoga/Tsigo/actions/workflows/ci.yml)
[![Deploy](https://github.com/fstoga/Tsigo/actions/workflows/deploy.yml/badge.svg)](https://github.com/fstoga/Tsigo/actions/workflows/deploy.yml)
[![Demo en vivo](https://img.shields.io/badge/Demo-tsigo.vercel.app-8B5CF6?logo=vercel&logoColor=white)](https://tsigo.vercel.app)
![Flutter](https://img.shields.io/badge/Flutter-Multiplataforma-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.x-0175C2?logo=dart&logoColor=white)
![Supabase](https://img.shields.io/badge/Supabase-PostgreSQL%20%2B%20RLS-3ECF8E?logo=supabase&logoColor=white)
![License: MIT](https://img.shields.io/badge/License-MIT-4ADE80)

> 🚀 **Probá Tsigo en vivo (Web & PWA instalable en iPhone):** **https://tsigo.vercel.app**

**Tsigo** es un *habit tracker* gratuito, minimalista y multiplataforma (**Web PWA para iPhone/navegador, Windows y Android**), diseñado para registrar constancia diaria en segundos mediante grillas de actividad (*heatmaps*) con gradualidad de color, rachas inteligentes y sincronización en tiempo real en la nube.

---

## ✨ Funcionalidades principales

- **Sin paywalls ni límites de hábitos:** creá todos los hábitos que necesites con color e ícono personalizado.
- **Heatmaps de alto rendimiento (`CustomPainter`):** grilla por semanas ISO con **gradualidad de color por densidad de racha** (4 niveles de luminosidad), vista de 26 semanas en tarjeta y vista anual de 52 semanas en detalle.
- **Portada minimalista + dos vistas en la pantalla principal:**
  - **Vista rápida de últimos 5 días (Home por defecto):** matriz compacta para entrar, marcar tu rutina y salir sin distracciones.
  - **Tarjetas con Heatmaps:** tinte ambiental por hábito, racha actual y acceso al detalle completo (estadísticas mensuales, consistencia por día de la semana y calendario interactivo).
- **3 tipos de frecuencia con rachas inteligentes:**
  - **Diario** (con período de gracia durante el día actual).
  - **Días específicos** (ej. Lun/Mié/Vie — los días libres nunca rompen la racha).
  - **Meta semanal** (ej. 3 veces/semana — racha medida en semanas consecutivas).
- **Calendario mensual interactivo:** tocá cualquier día pasado o actual para registrar o corregir completados.
- **Arquitectura Offline-First con sincronización en la nube:** podés crear hábitos y marcar días incluso **sin Wi-Fi ni datos móviles**. Los cambios se guardan al instante en caché local (`SharedPreferences`) con una **cola persistente (*Outbox Queue*)** y se sincronizan automáticamente con **Supabase (PostgreSQL + Realtime)** apenas vuelve la conexión. También funciona sin registro en modo local.
- **Agenda en Google Calendar y Apple Calendar (`.ics`):** genera reglas recurrentes estándar **RFC-5545 (`RRULE`)** bajo principio de mínimo privilegio (sin almacenar tokens de Google).
- **Backup portable JSON:** exportá e importá tu historial completo con validación de esquema (`schemaVersion: 1`).
- **Interfaz bilingüe (Español / English)** y tema **OLED Dark / Light** con cambio en vivo.

---

## 🏗️ Arquitectura y decisiones de ingeniería

El proyecto aplica **Clean Architecture organizada por features** (*feature-first*) con tipado estricto y reglas de lint exigentes (`analysis_options.yaml`):

```mermaid
flowchart LR
    P["Presentation (Flutter + Riverpod)"] --> D["Domain (Dart puro)"]
    DA["Data (Local / Supabase PostgreSQL)"] --> D
```

| Concepto aplicado | Implementación en Tsigo |
| :--- | :--- |
| **Pureza de dominio** | `domain/` no importa Flutter ni Supabase; usa primitivos (`colorValue`, `iconKey`) y es 100% testeable en aislamiento. |
| **Value Object (DDD)** | `CalendarDate` encapsula fechas `YYYY-MM-DD` delegando aritmética a UTC para evitar bugs por cambios de horario (DST). |
| **Algebraic Data Types (Dart 3)** | `sealed class HabitFrequency` garantiza exhaustividad en tiempo de compilación en todos los `switch` de dominio, datos y UI. |
| **Dependency Inversion, Strategy & Decorator** | `HabitRepository` permite combinar `LocalHabitRepository` y `SupabaseHabitRepository` dentro del Decorator `OfflineFirstHabitRepository` (caché local 0 ms + cola FIFO *Outbox* persistente) sin modificar ninguna pantalla. |
| **Integridad relacional + RLS** | Esquema SQL versionado en [`supabase/migrations/`](supabase/migrations/20261216_001_initial_schema.sql) con clave primaria compuesta `(habit_id, date)`, `ON DELETE CASCADE`, `CHECK` constraints y **Row Level Security (`auth.uid() = user_id`)**. |
| **Rendimiento UI & Optimistic UI** | `TsigoLogo` y `HabitHeatmap` se dibujan con `CustomPainter` + `RepaintBoundary` (1 widget en lugar de 364 por grilla), y las marcaciones aplican **Optimistic UI (0 ms)** con escrituras idempotentes (`upsert`/`delete`) y rollback automático ante fallos de red. |
| **Testing automatizado & CI/CD** | 50 tests unitarios, de integración Offline-First y de widgets en [ci.yml](.github/workflows/ci.yml), más despliegue continuo a Vercel en [deploy.yml](.github/workflows/deploy.yml). |

---

## 🛡️ Seguridad

Tsigo sigue un enfoque de seguridad pragmática documentado en [`SECURITY.md`](SECURITY.md):
- **OAuth 2.0 con PKCE** para inicio de sesión con Google (sin almacenar contraseñas).
- **Política de contraseñas** basada en NIST SP 800-63B + **2FA opcional (TOTP)** en Ajustes.
- **Row Level Security (RLS)** en PostgreSQL contra accesos cruzados entre usuarios (OWASP API1 / IDOR).
- **Mínimo privilegio en Google Calendar:** integración vía enlaces oficiales `RRULE` y `.ics` sin guardar tokens de Google.
- **Security Headers HTTP** configurados en [`vercel.json`](vercel.json) (`HSTS`, `X-Frame-Options: DENY`, `X-Content-Type-Options: nosniff`, `Referrer-Policy`).

---

## 📂 Estructura del proyecto

```text
lib/
├── main.dart                     # Inicialización (SharedPreferences, Supabase PKCE, ProviderScope)
├── app/                          # Tema OLED/Light, TsigoApp y providers globales
├── core/                         # CalendarDate, AppStrings (ES/EN), PasswordPolicy, SupabaseConfig
└── features/
    ├── auth/                     # Autenticación Supabase y 2FA (TOTP)
    ├── calendar/                 # Generador RFC-5545 RRULE, Google Calendar URL y .ics
    ├── habits/
    │   ├── domain/               # Entidades, HabitFrequency (sealed), HabitStatsCalculator, contrato HabitRepository
    │   ├── data/                 # Mappers, BackupSerializer, Local, Supabase y OfflineFirstHabitRepository (Outbox)
    │   └── presentation/         # Riverpod providers, HabitHeatmap (CustomPainter), pantallas y modales
    ├── onboarding/               # Pantalla inicial de bienvenida e inicio de sesión en 1 paso
    └── settings/                 # Ajustes, tema, idioma, 2FA y backup JSON
supabase/migrations/              # Migración SQL de PostgreSQL con RLS y Realtime
test/                             # 50 tests unitarios, de datos Offline-First y de widgets
```

---

## 🚀 Cómo ejecutarlo localmente

### Requisitos
- [Flutter SDK](https://docs.flutter.dev/) (canal `stable`, Dart 3.x)

### 1. Clonar e instalar dependencias
```bash
git clone https://github.com/fstoga/Tsigo.git
cd Tsigo
flutter pub get
```

### 2. Ejecutar en modo local (sin configuración extra)
```bash
# Web (recomendado para probar rápido o simular iPhone en DevTools)
flutter run -d web-server --web-port 8080 --release

# Windows Desktop
flutter run -d windows
```

### 3. (Opcional) Activar sincronización en la nube con Supabase
1. Creá un proyecto gratuito en [Supabase](https://supabase.com/) y ejecutá la migración [`supabase/migrations/20261216_001_initial_schema.sql`](supabase/migrations/20261216_001_initial_schema.sql) en el SQL Editor.
2. Copiá [`env.example.json`](env.example.json) a `env.json` (ignorado por Git) y completá `SUPABASE_URL` y `SUPABASE_ANON_KEY`.
3. Ejecutá pasando el archivo de entorno:
   ```bash
   flutter run -d web-server --web-port 8080 --dart-define-from-file=env.json
   ```

### 4. Correr verificaciones y tests
```bash
dart format --output=none --set-exit-if-changed .
flutter analyze
flutter test
```

---

## 🗺️ Roadmap

- [x] Arquitectura Clean Architecture por features + linter estricto
- [x] Motor de dominio con 3 frecuencias, rachas y 50 tests automatizados
- [x] Arquitectura Offline-First (caché local + Outbox Queue persistente + Supabase PostgreSQL con RLS y Realtime)
- [x] Interfaz OLED estilo iOS, heatmaps `CustomPainter` con gradualidad y vista rápida de 5 días
- [x] Integración Google Calendar (`RRULE`) y Apple Calendar (`.ics`)
- [x] Seguridad: OAuth PKCE, política de contraseñas, 2FA TOTP opcional, recuperación de clave, `SECURITY.md` y CI
- [x] Optimistic UI instantánea (0 ms) + despliegue continuo Web PWA en Vercel ([tsigo.vercel.app](https://tsigo.vercel.app))
- [ ] Integraciones conectadas con Notion y Slack
- [ ] Releases automatizados de instaladores `.exe` (Windows) y `.apk` (Android)

---

## 👤 Autor

Desarrollado por **Fausto Gabriele** — Estudiante de 5to año de Ingeniería en Sistemas de Información.
Licenciado bajo [MIT](LICENSE).
