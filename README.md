# Tsigo

[![CI](https://github.com/fstoga/Tsigo/actions/workflows/ci.yml/badge.svg)](https://github.com/fstoga/Tsigo/actions/workflows/ci.yml)
[![Deploy](https://github.com/fstoga/Tsigo/actions/workflows/deploy.yml/badge.svg)](https://github.com/fstoga/Tsigo/actions/workflows/deploy.yml)
[![Demo en vivo](https://img.shields.io/badge/Demo-tsigo.vercel.app-8B5CF6?logo=vercel&logoColor=white)](https://tsigo.vercel.app)
![Flutter Web PWA](https://img.shields.io/badge/Flutter-Web%20PWA-02569B?logo=flutter&logoColor=white)
![Supabase](https://img.shields.io/badge/Supabase-PostgreSQL%20%2B%20RLS-3ECF8E?logo=supabase&logoColor=white)
![License: MIT](https://img.shields.io/badge/License-MIT-4ADE80)

> 🚀 **Probá Tsigo en vivo (Web y PWA instalable en iPhone y Android):** **https://tsigo.vercel.app**

**Tsigo** es un *habit tracker* gratuito y minimalista hecho en **Flutter Web (PWA)** + **Supabase**, pensado para entrar, marcar tus hábitos en dos segundos y salir — sin paywalls, sin pantallas recargadas y funcionando incluso sin conexión a internet.

<!--
💡 Tip para tu portfolio: grabá un GIF corto (10s) marcando hábitos en el celu o PC,
subilo a `docs/demo.gif` y descomentá la línea de abajo para que se vea directo en GitHub:
![Demo de Tsigo](docs/demo.gif)
-->

---

## ✨ Qué podés hacer en Tsigo

- **Probar al instante sin registrarte:** entrás directo a usar la app (hasta 2 hábitos como invitado) y, si después creás tu cuenta con Google o email, tus hábitos se migran automáticamente a la nube sin perder nada.
- **Entrar, marcar y salir (Home minimalista):** la portada es una **vista rápida de los últimos 5 días** con columna `HOY` destacada, tildes claros (`✓`), rachas activas con fuego 🔥 y nombres largos desplegables al tocarlos. También podés alternar a la vista de **tarjetas con heatmaps**.
- **Gestos rápidos estilo iOS / WhatsApp:** deslizá cualquier hábito hacia la izquierda para **Archivar / Restaurar** (con *Deshacer*) o **Eliminar**, y filtrá para ver **solo tus hábitos archivados** cuando los necesites.
- **Detalle por hábito con motivación y métricas claras:** próximo hito de racha o récord personal 🏆, racha actual, mejor racha, constancia de 30 días, resumen mensual, gráfico de días más fuertes, heatmap anual de 52 semanas y calendario mensual interactivo.
- **3 tipos de frecuencia con rachas honestas:**
  - **Diario** (con período de gracia durante el día actual).
  - **Días específicos** (ej. Lun/Mié/Vie — los días libres se bloquean para evitar errores, no rompen la racha y no la inflan artificialmente).
  - **Meta semanal** (ej. 4 veces por semana — racha en semanas consecutivas).
- **Offline-First real:** creá hábitos, reordenalos o marcá días **sin Wi-Fi ni datos** (incluye Service Worker Network-First para abrir la PWA en modo avión y actualizarse sola cuando hay señal).
- **Google Calendar y Apple Calendar (`.ics`):** agendá bloques recurrentes para todo el año o sin fecha fin mediante enlace oficial o descarga directa `.ics` (sin pedir acceso ni tokens de tu cuenta de Google).
- **Control total de tus datos:** reordenamiento manual, backup portable JSON, interfaz bilingüe (**Español / English**), tema oscuro/claro y eliminación completa de cuenta.

---

## 🧠 3 decisiones técnicas clave

En vez de sobrecargar la app con librerías, el proyecto se enfoca en resolver bien tres problemas reales:

1. **Fechas sin bugs de zona horaria ni cambio de horario (DST)**
   En un *habit tracker*, restar `Duration(days: 1)` a un `DateTime` local rompe rachas en países con cambio de horario o al viajar. Por eso toda la lógica de rachas usa `CalendarDate`, una clase propia basada en días calendario puros (`YYYY-MM-DD`) e independiente de Flutter y de la base de datos.

2. **Modo Offline-First con cola de sincronización segura**
   Cada acción se guarda primero en el dispositivo (respuesta en 0 ms) y se agrega a una cola persistente que sincroniza contra **Supabase (PostgreSQL + Realtime)** apenas hay red. La cola separa **errores de red** (reintenta luego) de **errores definitivos de base de datos** (por ejemplo, marcar offline un hábito que borraste desde otro dispositivo), descartando solo la operación inválida para no trabar el resto.

3. **Seguridad pragmática desde la base de datos**
   La app delega el acceso con Google mediante **OAuth 2.0** (**PKCE** en móvil nativo y flujo **implicit** en Web PWA sobre HTTPS, documentado en [`SECURITY.md`](SECURITY.md) por compatibilidad de enlaces de recuperación entre navegadores en iOS) y protege los datos con **Row Level Security (RLS)** en PostgreSQL (`auth.uid() = user_id`), garantizando a nivel motor de base de datos que ningún usuario pueda leer ni modificar hábitos ajenos. También incluye políticas de contraseña, recuperación de clave, eliminación segura de cuenta (`delete_own_account`) y 2FA opcional.

---

## 📂 Estructura del proyecto

```text
lib/
├── main.dart                     # Inicialización (SharedPreferences, Supabase Auth, sesión)
├── app/                          # Tema, TsigoApp y providers globales
├── core/                         # CalendarDate, traducciones ES/EN, safe-area PWA, política de contraseñas
└── features/
    ├── auth/                     # Login Google/Email, recuperación de clave, 2FA y borrado de cuenta
    ├── calendar/                 # Enlaces recurrentes a Google Calendar (RRULE) y descarga .ics
    ├── habits/
    │   ├── domain/               # Entidades, cálculo de rachas y contrato del repositorio
    │   ├── data/                 # Caché local, Supabase, cola offline-first y migración de invitado
    │   └── presentation/         # Heatmaps (CustomPainter), matriz 5 días con swipe, detalle y reordenar
    ├── onboarding/               # Pantalla de acceso Google / Email
    └── settings/                 # Ajustes, backup JSON y sección de seguridad avanzada
android/                          # Configuración nativa lista para compilar APK (íconos, splash y deep link)
supabase/migrations/              # Esquema PostgreSQL con RLS, Realtime y RPC de borrado de cuenta
web/                              # PWA manifest, íconos, splash y Service Worker offline (sw.js)
test/                             # 56+ tests unitarios, de sincronización offline y de interfaz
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

### 2. Correr en modo local (sin configurar nada)
```bash
flutter run -d web-server --web-port 8080 --release
```

### 3. (Opcional) Activar sincronización en la nube con Supabase
1. Creá un proyecto gratuito en [Supabase](https://supabase.com/) y ejecutá en el SQL Editor las migraciones en [`supabase/migrations/`](supabase/migrations/).
2. Copiá [`env.example.json`](env.example.json) a `env.json` (ignorado por Git) y completá `SUPABASE_URL` y `SUPABASE_ANON_KEY`.
3. Ejecutá pasando las variables de entorno:
   ```bash
   flutter run -d web-server --web-port 8080 --dart-define-from-file=env.json
   ```

### 4. Correr verificaciones y tests
```bash
dart format --output=none --set-exit-if-changed .
dart analyze --fatal-infos
flutter test
```

---

## 🗺️ Roadmap

- [x] Vista rápida de 5 días con tildes (`✓`), columna `HOY`, nombres desplegables y rachas con 🔥
- [x] Gestos de *swipe* estilo iOS/WhatsApp para archivar/restaurar o eliminar + filtro solo archivados
- [x] Acceso directo sin cuenta (2 hábitos invitado + migración automática al registrarse)
- [x] Rachas precisas con bloqueo de días libres en hábitos por días específicos
- [x] Modo Offline-First real (caché local + cola persistente + Service Worker PWA)
- [x] Reordenamiento manual, backup JSON, agenda Google/Apple Calendar (`.ics`) y borrado de cuenta
- [x] CI automatizado en GitHub Actions + despliegue continuo a Vercel ([tsigo.vercel.app](https://tsigo.vercel.app))
- [x] Micro-animaciones (rebote + chispitas + salto de 🔥 al 100%) y sonido táctil configurable (Web Audio)
- [ ] Preferencias de visualización en Ajustes (ventana de días pasados vs. próximos días)
- [ ] Publicación de instalador nativo Android (`.apk` vía GitHub Releases) y Windows (`.exe`)
- [ ] Hábitos con metas numéricas (ej. litros de agua, páginas leídas) y recordatorios

---

## 👤 Autor

Desarrollado por **Fausto Gabriele** — Estudiante de 5to año de Ingeniería en Sistemas de Información.
Licenciado bajo [MIT](LICENSE).
