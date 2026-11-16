# 01 — Stack, app nativa y puente WebView↔nativo (KDR 1.8.0)

> Capítulo de la base de conocimiento de **King Dies Rich 1.8.0** (`com.outlane.kingdiesrich`), construido por **análisis estático del APK** (sin instalar ni ejecutar la app). Cubre el stack empaquetado, el manifest, el ciclo de vida de la Activity, el puente JavaScript↔nativo (29 métodos), storage/saves, notificaciones, billing, analytics, licencia y backends. Complementa `APK_REPORT.md` (combate) y el capítulo 07 (UI/idiomas): aquí se documenta **la capa Android que hospeda al juego**.
>
> **Escala de certeza**
> - **A**: leído directamente en un artefacto primario (manifest decodificado, recursos, dump de estructura DEX, bundle JS desminificado).
> - **B**: inferido de referencias resueltas entre métodos/campos (strings + grafo de llamadas) y consistente con una fuente independiente; sin bytecode.
> - **C**: hipótesis razonable no verificada (no hay runtime).
> - **D**: no hallado / no verificable en análisis estático.
>
> **Fuentes** (todas de solo lectura): `work/out/native/AndroidManifest.xml` (146 líneas, AXML decodificado), `work/out/native/classes.json` (2.091 clases con super/interfaces/fields/methods, **sin bytecode**), `work/out/native/strings.txt` (11.442 strings), `work/out/native/arsc_dump.txt` y `arsc_strings.txt` (resources.arsc), `work/apk/assets/www/index.html`, `work/js/pretty/index-CsJrbsTP.js` (683 líneas: host, i18n, bridge) y `work/js/pretty/main-CCS9BKh0.js` (53.978 líneas: juego), `work/apk/res/xml/*.xml` (AXML decodificado), `APK_REPORT.md` previo. Los números de línea de los `.js` corresponden a los archivos *pretty* (una línea pretty ≠ una línea del bundle minificado).
>
> **Método**: (1) decodificar manifest/arsc/XML; (2) extraer estructura de `classes.dex` con un decodificador propio y resolver `strings`, refs de método/campo y tipos por método (`allcalls2.json`, 8.950 métodos con refs); (3) cruzar con los nombres y firmas del bridge en el bundle JS; (4) atribuir cada clase ofuscada (`Lsp`, `Lcw`…) a un rol por sus strings + refs. No hay nombres reales: R8 los eliminó.

---

## 0. Resumen ejecutivo

- **Stack real**: una **app Android nativa mínima** ("host") que abre un **WebView** y sirve un juego **100% JavaScript/CSS/Canvas 2D** empaquetado en `assets/www/`. No hay Unity, Godot, Flutter, React Native ni librerías de juego nativas; tampoco `lib/` (ningún `.so`), por lo que **no hay JNI**. (A)
- **Identidad**: `com.outlane.kingdiesrich`, **versionName 1.8.0 / versionCode 22**, compileSdk 36, **minSdk 32 / targetSdk 36**. APK base con splits (`base__abi`, `base__density`) y ~80 splits de idioma (`config.<lang>`). (A)
- **Una sola Activity**: `MainActivity` (landscape forzado, `singleTask`, `exported=true`, `enableOnBackInvokedCallback`), un `FileProvider`, un `BroadcastReceiver` (recordatorios) y la `LicenseActivity` de PairIP. (A)
- **El puente** es un objeto Java inyectado con `addJavascriptInterface(..., "KDRNative")` que expone **29 métodos**; el nativo llama a JS con `evaluateJavascript` sobre un objeto global `KDRHost` con **8 eventos** (`pause`, `resume`, `audioFocus`, `back`, `insets`, `notifications`, `store`, `league`). (A/B)
- **Storage propio**: cada clave es un archivo JSON independiente (`URLEncoder.encode(clave) + ".json"`) en un directorio de saves, escrito por un **único hilo** con `AtomicFile` + `fsync`; `flush()` espera hasta **1500 ms**; archivos corruptos se apartan como `.bad`. Los saves viven en `filesDir/kdr-store/` y entran en el backup de Android (salvo el id de dispositivo). (B/A)
- **Notificaciones**: 2 canales (`reminders`, `offers`), permiso `POST_NOTIFICATIONS` con estados `on/ask/asked/blocked`, alarmas `AlarmManager.setAndAllowWhileIdle`, receptor propio para `BOOT_COMPLETED`/`MY_PACKAGE_REPLACED` y un plan máximo de **8 recordatorios**, en ventana local **09:00–22:00**, separados ≥20 h y ≤31 días. (A/B)
- **Billing**: `com.android.billingclient:billing` **9.1.0** con `storeQuery`/`storeBuy`/`storeConsume`, soporte de compras pendientes y **verificación server-side** en una función Supabase (`kdr-store`). Catálogo cliente de 10 SKUs (coronas, starter, wall, piggybank, pase) + `kdr_race`/`kdr_friend_head`. Los precios que se muestran vienen de Play; el catálogo JS solo lleva un `usd` de referencia. (A/B)
- **Dos backends distintos**: (1) **Supabase Edge Functions** `kdr-stats` (telemetría custom, con cola offline `kdr-stats-pending.json`) y `kdr-store` (verificación de compras), autenticadas con una `apikey` publicable embebida; (2) **API REST propia** `https://kingdiesrich.com/api/...` para ligas y nube (`league`, `league/try`, `cloud`), sin `apikey`, con `User-Agent: KingDiesRich-Android/1.8.0` y cuerpo comprimido/gzip. (A)
- **Analytics**: Firebase Analytics del proyecto `kingdiesrich`, con **señales publicitarias y screen-reporting desactivados por manifest** (ad-id, SSAID, ad storage/user data/personalization, automatic screen reporting) y **eventos manuales** desde JS. Además hay un reporte de estadísticas propio (snapshot de progreso) que se manda a Supabase. (A/B)
- **Licencia**: **PairIP LicenseCheck v2** (`com.pairip.*`), el wrapper de Google Play Licensing: engancha en `Application.attachBaseContext()`, se bindea a los servicios de licencias de Play, valida JWS/firma, tiene chequeo local de instalador, chequeos repetidos y una `LicenseActivity` con dos modos (paywall / diálogo de error) que cierra la app si falla. **El modo "trial" del juego (CSS `trial-*`) no es la licencia**: es una variante de UI/save. (A/B)
- **Superficie expuesta**: la única URL que carga el WebView es `https://appassets.androidplatform.net/index.html` (host virtual de `WebViewAssetLoader`); la navegación fuera de ese origen se bloquea y `openLink` solo permite `https://store.steampowered.com`. WebView con `MetricsOptOut=true`, `EnableSafeBrowsing=false` y sin zoom. (A)
- **Números clave**: 29 métodos de bridge; 8 eventos host; 2 canales de notificación; máx. 8 recordatorios; flush 1500 ms; sync de nube cada 10 min; 10 SKUs + 2; ~80 split de idioma; 15 idiomas de UI (14 en el fallback de `index.html`); 2 backends; 2 funciones Supabase.

---

## 1. Arquitectura general

### 1.1 Capas

| Capa | Implementación | Evidencia |
|---|---|---|
| App Android | `MainActivity` (host), `KingDiesRichApp` (`Application`), `ReminderReceiver`, `LicenseActivity` (PairIP) | `AndroidManifest.xml:30,49,61,131` (A) |
| WebView | `android.webkit.WebView` dentro de `FrameLayout` raíz; `WebViewAssetLoader` para assets locales; `WebViewClient` propio | manifest 49 (A), `Lei`, `Lo4`, `Lh2` (B) |
| Assets | `assets/www/`: `index.html` + `bundle/index-CsJrbsTP.js` (host/i18n) + `bundle/index-W-5KWa85.css` + `main-CCS9BKh0.js` (juego) + fuentes/iconos | `index.html:15-16`, `APK_REPORT.md` (A/B) |
| Juego | JS + DOM/CSS + Canvas 2D (59 `getContext("2d")`, 0 WebGL), sin framework | `APK_REPORT.md`, cap. 07 (A) |
| Puente | `Lsp` (29 métodos) inyectado como `KDRNative`; eventos nativo→JS `KDRHost` vía `evaluateJavascript` | `Lo4.<init>` (A), `index-CsJrbsTP.js:372-571` (A) |
| Servicios nativos | save store (`Lcw`), recordatorios (`Lqu`), billing (`Llz`+`Lkt`), analytics (`Lwh`), stats (`Lcz`), HTTP ligas/nube (`Lhm`), reloj (`Lkx`), install/invite (`Lqk`) | `Lsp` fields + refs (B) |
| Libre de dependencias de UI | No hay Compose/Jetpack Navigation en la app; sí AndroidX Core (FileProvider, startup, profileinstaller), Play Core, Billing, Firebase/GMS Measurement | manifest 57,83-98,121-129; `classes.json` (A) |

### 1.2 Composición (quién crea a quién)

- `KingDiesRichApp` implementa `Application` y en su constructor arma **10 proveedores perezosos** `Lg00`, cada uno envolviendo un `Lbm` (factoría). (`KingDiesRichApp.<init>` refs `Lbm;-><init>` + `Lg00;-><init>` ×10) (B)
- `Lbm.a()` es la factoría real: usa `getFilesDir()`, `getPackageName()` y preferencias para crear `Lcz` (cola `kdr-stats-pending.json`), `Lqk`, `Lqu`, `Lkx`, `Llz` (con `Lkt`), `Lwh`, `Lgj`, `Lcw` y varios helpers de guardado; el id de servicio viene en un `byte` del constructor. (`Lbm.<init>`, `Lbm.a` strings/refs) (B)
- `MainActivity.m()` obtiene esos servicios de la `Application`, crea `Lsp` (bridge) y `Lo4` (WebView), y agrega la vista; `Lsp.<init>` recibe las 10 dependencias y precomputa el JSON de `info()`. (`MainActivity.m` refs `Lsp;-><init>`, `Lo4;-><init>`) (B)
- `Lo4.<init>(MainActivity, Lsp, Lh2)` crea el WebView, aplica settings, registra `Lei` (WebViewClient), el `WebChromeClient` y `addJavascriptInterface(..., "KDRNative")`; `Lh2` resuelve MIME por extensión. (A/B)
- `KDRHost` del lado JS se registra en el bundle host: `index-CsJrbsTP.js:468-500` (objeto de callbacks + registro); el juego se suscribe en `main-CCS9BKh0.js` a través del API exportado. (A)

Diagrama (texto):

```
MainActivity (Android)
 ├─ Lo4: WebView  ──assets──> index.html + bundle host + bundle juego
 │      │  addJavascriptInterface("KDRNative")        ▲
 │      ▼                                              │ evaluateJavascript
 │   Lsp (29 métodos)  ────────────  KDRHost (8 eventos)│
 ├─ Lcw  SaveStore (filesDir/kdr-store/*.json, 1 hilo)
 ├─ Lqu  recordatorios (SharedPreferences kdr-reminders + AlarmManager)
 ├─ Llz  Billing 9.1.0  ──> Lkt verificación (Supabase kdr-store)
 ├─ Lwh  Firebase Analytics
 ├─ Lcz  stats propio (Supabase kdr-stats + cola offline)
 ├─ Lhm  HTTP ligas/nube (kingdiesrich.com/api, 3 rutas)
 ├─ Lkx  reloj confiable (2 fuentes)   ├─ Lqk install/invite (kdr-install)
 └─ Lni  clase fusionada R8 (contexto/insets + GMS)
```

### 1.3 Cómo arranca la página

1. `MainActivity.m()` (llamado desde `onStart`) hace `loadUrl("https://appassets.androidplatform.net/index.html")`. (A: string literal en refs de `m`)
2. `index.html` carga `bundle/index-CsJrbsTP.js` como módulo ES; ese bundle inicializa i18n/fuentes, importa el bundle del juego y llama a `bootGame`. (`index.html:15`, `index-CsJrbsTP.js:620-635`) (A)
3. Al terminar de cargar la página, `Lei.onPageFinished` empuja el estado de `audioFocus` y de notificaciones al JS. (B)
4. El JS avisa `KDRNative.gameReady()` una sola vez cuando la UI montó (guard en `index-CsJrbsTP.js:443-445`); el `index.html` tiene además un **fallback a los 9000 ms**: si no aparece `.trial-armory`/`.cw-trial-battle`, pinta un aviso localizado y también llama `KDRNative.gameReady()`. (A: `index.html:57-72`)
5. En paralelo, `Lo4` mantiene un listener de insets (`Lc01`) que empuja `insets` al JS; el host aplica CSS variables `--safe-top/right/bottom/left` redondeadas. (A: `index-CsJrbsTP.js:464-467`, `Lo4.c`; B: valores)

---

## 2. Empaquetado: APK, splits y assets

| Dato | Valor | Evidencia |
|---|---|---|
| package | `com.outlane.kingdiesrich` | manifest 1 (A) |
| versionName / versionCode | `1.8.0` / `22` | manifest 1; `strings.txt:…` (A) |
| minSdk / targetSdk / compileSdk | 32 / 36 / 36 | manifest 2,1 (A) |
| requiredSplitTypes | `base__abi,base__density` | manifest 1 (A) |
| splits de idioma | `config.<lang>` para ~80 idiomas (af…zu, incluye `es`, `en`, `pt`, `fr`, `de`, `it`, `ja`, `ko`, `ru`, `zh`, `tr`, `pl`, `id`) | `res/xml/splits0.xml` (A) |
| derivado | `com.android.vending.derived.apk.id = 4`; `splits.required = true` | manifest 141,133 (A) |
| origen | `stamp.source = play.google.com/store`, `STAMP_TYPE_DISTRIBUTION_APK` | manifest 135,137 (A) |
| librerías nativas | **ninguna** (`lib/` ausente; `extractNativeLibs=false`) | manifest 30 + APK_REPORT (A) |
| XAPK / base APK | 31.783.299 bytes / sha256 `5dc80228…ccb6b` (XAPK) | APK_REPORT (B, informe previo) |
| bundle JS principal | 1.685.331 bytes | APK_REPORT (B) |
| firma | **no verificada**: no hay `apksigner` en el entorno del informe previo | APK_REPORT (D) |

- El manifest declara `requiredSplitTypes` (base + abi + densidad) y el árbol `res/xml/splits0.xml` lista los splits de configuración de idioma con formato `config.<lang>`. El XAPK que se analizó contiene base + `arm64_v8a` + `en` + `mdpi` (informe previo); el resto de idiomas se instala desde Play. (A/B)
- El juego no usa `assets` fuera de `www/`: además de `bundle/`, hay iconos/favicon y la fuente `assets/pixel.ttf` precargada en `index.html:10`. (A)
- Como no hay código nativo, **todas las capacidades sensibles pasan por Java** (bridge, billing, licencia, notificaciones): el modelo de seguridad es "WebView de confianza + host andamiado". (A/B)

---

## 3. Manifest: permisos, flags y componentes

### 3.1 Permisos (todos normales; no peligrosos salvo notificaciones)

| Permiso | Línea | Para qué (inferido) |
|---|---|---|
| `INTERNET` | 4 | API propia, Supabase, Firebase, billing |
| `VIBRATE` | 6 | hápticas del juego (`Lgj`/`Ljb`) |
| `POST_NOTIFICATIONS` | 8 | recordatorios Android 13+ |
| `RECEIVE_BOOT_COMPLETED` | 10 | reprogramar recordatorios tras reinicio |
| `com.android.vending.BILLING` | 12 | billing |
| `ACCESS_NETWORK_STATE` | 24 | comprobar red en clientes HTTP |
| `WAKE_LOCK` | 26 | Firebase/GMS transport (no se ve uso propio) |
| `com.google.android.finsky.permission.BIND_GET_INSTALL_REFERRER_SERVICE` | 28 | Play Install Referrer (`kdr-install`, invite/referrer) |
| `com.android.vending.CHECK_LICENSE` | 144 | PairIP LicenseCheck v2 |

Además hay `<queries>` (líneas 14-23) para `com.android.vending.billing.InAppBillingService.BIND` y el servicio de billing test companion. (A)

### 3.2 `<application>` y flags de privacidad

`application` (línea 30): `name="com.pairip.application.Application"` (wrapper que hereda de `KingDiesRichApp`), `allowBackup="true"`, `hardwareAccelerated="true"`, `supportsRtl="true"`, `extractNativeLibs="false"`, `theme=@0x7f0d0005`, `label=@0x7f0c0001`, `icon=@0x7f0a0000`, `fullBackupContent=@0x7f0f0000`, `dataExtractionRules=@0x7f0f0002`, `appComponentFactory=androidx.core.app.CoreComponentFactory`, `enableOnBackInvokedCallback="true"`. (A)

| Meta-data | Línea | Efecto |
|---|---|---|
| `android.game_mode_config` | 31 | `supportsBatteryGameMode=true`, `supportsPerformanceGameMode=true`, `allowGameDownscaling=false`, `allowGameFpsOverride=true` (XML decodificado) (A) |
| `android.webkit.WebView.MetricsOptOut` = true | 33 | no enviar métricas de WebView a Google (A) |
| `android.webkit.WebView.EnableSafeBrowsing` = false | 35 | **Safe Browsing desactivado** en el WebView (A) |
| `google_analytics_adid_collection_enabled` = false | 37 | no recolectar advertising ID (A) |
| `google_analytics_ssaid_collection_enabled` = false | 39 | no recolectar SSAID (A) |
| `google_analytics_default_allow_ad_storage` = false | 41 | sin storage publicitario (A) |
| `google_analytics_default_allow_ad_user_data` = false | 43 | sin user data publicitario (A) |
| `google_analytics_default_allow_ad_personalization_signals` = false | 45 | sin personalización (A) |
| `google_analytics_automatic_screen_reporting_enabled` = false | 47 | screen_view **manual** desde JS (A) |

### 3.3 Componentes declarados

| Componente | Línea | exported | Notas |
|---|---|---|---|
| `MainActivity` | 49-56 | **true** | MAIN/LAUNCHER, `launchMode=2` (singleTask), `screenOrientation=6` (landscape), `configChanges=0xd000ffff`, `resizeableActivity=true` |
| `androidx.core.content.FileProvider` | 57-60 | false | authority `com.outlane.kingdiesrich.files`, paths `@0x7f0f0004` (solo `cache-path shared/`) |
| `ReminderReceiver` | 61-68 | false | `BOOT_COMPLETED`, `MY_PACKAGE_REPLACED` |
| `ProxyBillingActivity` / `ProxyBillingActivityV2` | 71,73 | false | billing client 9.1.0 (meta línea 69) |
| GMS measurement receiver/services | 75-80 | false | AppMeasurementReceiver/Service/JobService |
| `GoogleApiActivity` | 81 | false | GMS common |
| `ComponentDiscoveryService` (Firebase) | 83-92 | false | registrars AnalyticsConnector / Installations / Common |
| `FirebaseInitProvider` | 93 | false | `initOrder=100`, directBootAware |
| `InitializationProvider` (AndroidX startup) | 95-98 | false | ProfileInstallerInitializer |
| `ProfileInstallReceiver` | 99-116 | **true** | protegido por `android.permission.DUMP` (perfil de ART) |
| `TransportBackendDiscovery` (DataTransport) | 121-124 | false | backend `cct` (telemetría Firebase) |
| `JobInfoSchedulerService` | 125-126 | false | `BIND_JOB_SERVICE` |
| `AlarmManagerSchedulerBroadcastReceiver` | 127-128 | false | DataTransport |
| `PlayCoreDialogWrapperActivity` | 129 | false | `stateNotNeeded`, theme transparente |
| `LicenseActivity` (`com.pairip.licensecheck`) | 131 | false | diálogo/paywall de licencia |

**Lectura de seguridad**: solo `MainActivity` (necesaria) y `ProfileInstallReceiver` (protegida por firma/DUMP) están exportados; el resto de la superficie nativa es interna. (A)

---

## 4. Arranque y ciclo de vida

### 4.1 Secuencia de arranque

1. **`Application`**: el manifest usa `com.pairip.application.Application`, que extiende `com.outlane.kingdiesrich.KingDiesRichApp`; su `attachBaseContext()` llama a `LicenseClient.checkLicense(context)` antes de `super`. (A: manifest 30; B: clases PairIP)
2. **`KingDiesRichApp.<init>`**: crea los 10 proveedores perezosos de servicios (`Lg00`/`Lbm`). (`KingDiesRichApp.<init>` refs) (B)
3. **`MainActivity.onCreate`**: fija `FrameLayout` raíz, splash, inmersión en modo landscape, `setVolumeControlStream`, calcula refresh rate, registra listener de insets, y consume el intent de recordatorio. (`MainActivity.onCreate` refs) (B)
4. **`MainActivity.onStart`**: gestiona el recordatorio abierto (cancela alarma + notificación), asegura los canales de notificación, **crea el WebView si aún no existe** (`m()`), y reanuda timers. (B)
5. **`onResume`**: `WebView.onResume`, pide audio focus, registra receptor `AUDIO_BECOMING_NOISY`, empuja eventos `resume` + `audioFocus`, **reconecta billing** y procesa compras pendientes, y publica el estado de notificaciones. (B)
6. **JS**: `index.html` → bundle host → i18n/fuentes → `bootGame`; el host se suscribe a `KDRHost`; el juego arranca en la Armería. (A: `index-CsJrbsTP.js:620-635`; cap. 07)
7. **`gameReady()`** del JS desbloquea el splash; si a los 9 s no hay UI, el fallback de `index.html` avisa y llama igual a `gameReady`. (A: `index.html:57-72`)

### 4.2 Callbacks y qué hacen

| Callback | Acciones nativas | Eventos JS |
|---|---|---|
| `onCreate` | root view, splash, flags de ventana, volumen, refresh rate, insets listener, intent de recordatorio | — |
| `onStart` | cancela alarma/notificación de recordatorio si se abrió, crea canales, crea WebView si falta, `resumeTimers` | — |
| `onResume` | `WebView.onResume`, audio focus, receptor de ruido, billing reconnect + pendientes, estado de notificaciones | `resume`, `audioFocus`, `notifications` |
| `onPause` | `WebView.onPause`, abandona audio focus, desregistra receptor | `pause`, `audioFocus` |
| `onStop` | **flush del save store** (`Lcw.a`), reprograma recordatorios (`Lqu.b`), `pauseTimers` | — |
| `onDestroy` | destruye WebView (`Lo4.b`), limpia callbacks | — |
| `onNewIntent` | procesa extra `com.outlane.kingdiesrich.reminder` → evento analytics `reminder_open` | — |
| `onConfigurationChanged` | recalcula refresh rate, reaplica zoom de texto (densidad) | `pause`/reanudar según caso (C) |
| `onWindowFocusChanged` | reaplica listener de insets | — |

Evidencia: `MainActivity.onStart/onResume/onPause/onStop/onDestroy/onNewIntent/onConfigurationChanged/onWindowFocusChanged` refs (B). El detalle exacto de payloads (`audioFocus` booleano, `pause` con string vacío) es B; los nombres de evento son A (strings de `Lo4.a` y `main`).

### 4.3 Extras y detalles

- **Audio**: pide `AudioFocusRequest` con listener de cambios; al perder foco o al recibir `android.media.AUDIO_BECOMING_NOISY` notifica al juego (`audioFocus`). (`Lbi`, `onResume/onPause` refs; `B`)
- **Refresh rate**: `h()` lee `Display.getSupportedModes()`, filtra por tamaño físico y fija `preferredRefreshRate` al mínimo soportado (política "batería primero"). (B)
- **Insets**: `Lc01` (listener de layout/ventana) construye `Luv(top,right,bottom,left)` y lo publica por `Lo4.c` → evento `insets`. `Luv.toString()` es `SafeInsets(top=…, right=…, bottom=…, left=…)`. (A: strings; B: flujo)
- **Diálogo de splash**: `l()` usa `Lpy` (splash) y un `AlertDialog` con textos de recursos, para el caso "WebView demasiado viejo"; el título/mensaje/botones están en `arsc` (`webview_update_*`). (A recursos; B uso)
- **Back**: `enableOnBackInvokedCallback=true`; el nativo consulta al juego por `KDRHost.back()` (el handler JS devuelve si consumió el gesto). Si nadie lo consume, cierra. (A: manifest 30 + host `back`; B: mecánica exacta)

---

## 5. El puente `KDRNative` (29 métodos) y `KDRHost`

### 5.1 Montaje

- El WebView se crea en `Lo4.<init>(MainActivity, Lsp, Lh2)`: `new WebView`, color de fondo `kdr_background`, sin overscroll (never), sin scrollbars, sin feedback háptico; `setRendererPriorityPolicy`; `WebSettings`: JavaScript, DOM storage, media playback sin gesto, file/content access, zoom (support/builtin/display) y `textZoom`, geolocalización, Safe Browsing; `setWebViewClient(Lei)`, `setWebChromeClient`, y **`addJavascriptInterface(<bridge>, "KDRNative")`**. (A: refs de `Lo4.<init>`; los *valores* booleanos exactos son C)
- El nativo → JS se hace siempre con **un único envoltorio**:
  `evaluateJavascript("try{window.KDRHost&&KDRHost.<evento>(<payload>)}catch(e){console.error(e)}")`, es decir: si el juego no está listo, el evento se descarta silenciosamente. (A: strings de `Lo4.a`)
- El JS → nativo es directo, síncrono, sobre `window.KDRNative.<método>(...)`, encapsulado en `index-CsJrbsTP.js`. Los métodos se exponen aunque el host JS aún no haya montado; las llamadas fallan/retornan null si el nativo no está (browser). (A/B)

### 5.2 Los 29 métodos

Firma nativa real (nombres de parámetros inferidos). "Retorno" es el tipo JNI. La columna "Implementación" cita la clase/campo que ejecuta el trabajo (resuelto por refs).

| # | Método (firma) | Retorno | Implementación nativa | Uso en el host JS | Certeza |
|---|---|---|---|---|---|
| 1 | `getItem(String key)` | String | `Lcw.n.get(key)` (mapa en memoria del save store) | `storage.getItem` (`index:383-395`) | A/B |
| 2 | `setItem(String key, String value)` | void | `URLEncoder.encode(key,UTF-8)+".json"`; valida largo; `Lcw.n.put`; encola `Lcw.b(file)` al hilo escritor; lanza `IllegalArgumentException` si la clave excede el nombre | `storage.setItem` (salvo tras `seal`) | A/B |
| 3 | `removeItem(String key)` | void | `Lcw.n.remove` + encola borrado (`Lcw.b`) | `storage.removeItem` | B |
| 4 | `keys()` | String (JSONArray) | `Lcw.n.keySet()` → `JSONArray.toString()` | `storage.keys()`/`length`/`key(i)` | A/B |
| 5 | `flush()` | void | `Lcw.a()`: espera a que el hilo escritor vacíe, **máx. 1500 ms** | `flush()`; `exitApp` lo hace antes | A/B |
| 6 | `info()` | String (JSON) | `Lsp.l` precomputado: `{versionName:"1.8.0", versionCode, sdk, device, debug}` | `appInfo` (`index:461-463`) | A/B |
| 7 | `insets()` | String (JSON) | Arma `{"top":a,"right":b,"bottom":c,"left":d}` desde `MainActivity.H` (`Luv`) | `insets()` → CSS safe areas | A |
| 8 | `haptic(String tipo)` | void | Mapea el nombre con el enum `Lej` (`equalsIgnoreCase`), `SystemClock.uptimeMillis`, y `Ljb` (`Vibrator.vibrate` con patrón) en executor | `haptic()` / `setHaptics()` | B |
| 9 | `setKeepScreenOn(boolean)` | void | `Handler.post(Lmp)`: `Window.addFlags(FLAG_KEEP_SCREEN_ON)` / `clearFlags` | `keepScreenOn()` | B |
| 10 | `setGestureExclusion(boolean)` | void | `Handler.post(Lmp)`: registro de rectángulos de exclusión de gestos + pref `edgeGestures` | `setGestureExclusion()` | B |
| 11 | `gameReady()` | void | `Handler.post(Lpp)` (acción de UI; libera splash/estado) | `gameReady()` (una vez) | B |
| 12 | `exitApp()` | void | `Handler.post(Lpp)`: flush + cierre de Activity/exit | `exitApp()` | B |
| 13 | `askNotifications()` | void | `Handler.post(Lpp)`: flujo de permiso `POST_NOTIFICATIONS` (rationale, settings si bloqueado) | `askNotifications()` | A/B |
| 14 | `askReview()` | void | `Handler.post(Lpp)`: Play In-App Review (`ReviewManager.requestReviewFlow` + `launchReviewFlow`) | `askReview()` | A/B |
| 15 | `notifications()` | String | `Lqu.d(Activity)`: `on` / `ask` / `asked` / `blocked` | `notifications()` (normaliza a `none` el resto) | A/B |
| 16 | `setReminders(String json)` | void | Parsea array de `{id,in,title,text,channel}`; escribe plan (`plan-version`, `plan`, `at`, …) en prefs `kdr-reminders`; `Lqu.b(list)` reprograma alarmas | `setReminders()` (lo llama el planificador `lF`) | A/B |
| 17 | `invite()` | String | `SharedPreferences kdr-install`.getString(`invite`) | `inviteCode()` (valida `/^[A-Z0-9]{4,24}$/`) | A/B |
| 18 | `inviteTaken()` | void | Prefs `kdr-install`: `edit().remove("invite").apply()` | `inviteTaken()` | A/B |
| 19 | `league(int id, String ruta, String payload)` | boolean | Valida `ruta` contra el set **{`league`, `league/try`, `cloud`}**; encola `Lgm` en `Lhm` (HTTP) y devuelve `true` | `league(id,ruta,payload)` (promesa); `cloudRequest` = ruta `cloud` | A/B |
| 20 | `openLink(String url)` | boolean | Solo `https`, parsea URI, **host debe estar en allowlist** (`Lle` = `store.steampowered.com`), sin userinfo ni puerto; luego `Lnp` (`ACTION_VIEW` + `BROWSABLE`) | `openLink()` (wishlist de Steam) | A |
| 21 | `report(String json)` | void | Enriquece el JSON con `country` (ISO-3166 vía `Locale`, regex `[A-Z]{2}`), `id`, `seq`, `version`, `sdk`, `device`, `source`; encola en `Lbm.a` + POST `Lcz` a Supabase `kdr-stats` | `report()` (lo llama el recorder de stats) | A/B |
| 22 | `logEvent(String nombre, String propsJson)` | void | `Lwh.a(nombre, propsJson)`: valida/normaliza props y `FirebaseAnalytics.logEvent` | `logEvent()` | A/B |
| 23 | `setUserProperty(String nombre, String valor)` | void | Valida el nombre contra el set `Lj1.a`; `FirebaseAnalytics.setUserProperty` | `setUserProperty()` | A/B |
| 24 | `setAnalytics(boolean)` | void | `FirebaseAnalytics.setAnalyticsCollectionEnabled` | `setAnalytics()` (toggle de ajustes) | A/B |
| 25 | `storeQuery(String idsJson)` | void | Parsea array de product ids; `Handler.post(Lo7)` que consulta `ProductDetails` (inapp) y devuelve evento `store` con `products` | `storeQuery()` en init de la tienda | A/B |
| 26 | `storeBuy(String productId)` | boolean | Valida producto; `Handler.post(Lnp)` → `Llz.e(Activity, productId)` `launchBillingFlow` con `offerToken` | `storeBuy()` | A/B |
| 27 | `storeConsume(String token)` | void | `Handler.post(Lnp)` → `Llz` consume con reintentos y `pending` | `storeConsume()` tras entregar | A/B |
| 28 | `trustedNow()` | double | `Lkx`: combina `Lkx.c` (`Lrr` par de longs) con dos fuentes de reloj `Lsg` (`Lkx.a`/`Lkx.b`) | `trustedNow()`; fallback `Date.now()` si `NaN`/≤0 | B/C |
| 29 | `share(String json, String base64File)` | boolean | Parsea `{title,text,url}` (url debe empezar `https://`), decodifica PNG base64; `Handler.post(Lrp)` escribe `king-dies-rich.png` en `cacheDir/shared/` y abre el chooser `ACTION_SEND` (`image/png` + `text/plain`) vía FileProvider | `shareEnvironment()` | A/B |

Notas:
- El objeto inyectado es una instancia de `Lsp` (10 dependencias en su constructor). `info()` se calcula una vez en el constructor (no en cada llamada). (B)
- `setItem` valida el largo del nombre **antes** de tocar disco y lanza excepción al JS si no cabe (`Key too long for a save file name: `). (A: string; B: umbral exacto)
- `storeBuy`/`storeConsume`/`storeQuery` **no** devuelven resultados por valor: el resultado llega por el evento `store`. (A/B)

### 5.3 Eventos nativo → JS (`KDRHost`)

| Evento | Payload | Cuándo | Certeza |
|---|---|---|---|
| `pause` | string vacío / flag | `onPause` | A nombre / B payload |
| `resume` | string vacío / flag | `onResume` | A/B |
| `audioFocus` | booleano serializado | `onResume`/`onPause` y cambios de foco | B |
| `back` | — (el JS devuelve si consume) | gesto/back de Android (callback de `OnBackInvoked`) | A nombre / B mecánica |
| `insets` | `{"top":…,"right":…,"bottom":…,"left":…}` | cambios de ventana/insets | A |
| `notifications` | string JSON-quoted `on`/`ask`/`asked`/`blocked` | `onResume` y `onPageFinished` | A/B |
| `store` | JSON `{type,result,productId,status,message}` | query/buy/consume | B |
| `league` | `(id, status, text)` como argumentos del callback | respuesta de liga/nube | B |

El host JS registra handlers para todos (`index-CsJrbsTP.js:468-500`); `onStore` se usa en el adaptador de tienda y `onNotifications`/`back`/`pause`/`resume` en el shell. (A/B)

### 5.4 Errores y bordes

- Todo evento nativo→JS va en `try/catch`; un fallo solo produce `console.error` (no crashea la app). (A: string de `Lo4.a`)
- `league()` valida la ruta contra un set fijo: el JS **no puede** pedir rutas arbitrarias del API. (A: refs `Lhm.b` + `Set.contains`)
- `openLink()`: allowlist = solo `store.steampowered.com`; descarta `userinfo` y puerto no estándar. (A)
- `share()`: exige URL `https://`; el archivo se escribe en cache y se comparte por `FileProvider` (no expone `filesDir`). (A/B)
- Los métodos `askReview`, `askNotifications`, `gameReady`, `exitApp` comparten un único runnable fusionado por R8 (`Lpp`), con un `switch` por byte: no son clases distintas. (A: refs)

---

## 6. Storage y saves

### 6.1 Contrato del storage en JS

`index-CsJrbsTP.js:383-395` envuelve el bridge en un objeto con `getItem`, `setItem`, `removeItem`, `key`, `length`; si no hay nativo cae a `localStorage` (`396-403`). Los valores se guardan **como string JSON** (el host no serializa: lo hace el juego). Existe además:

- `seal()` (`423-425`): marca el storage como **sellado** y devuelve `setItem`/`removeItem` directos (a partir de ahí las escrituras se hacen sin cola/contabilidad del host). Se usa al restaurar/transferir un save. (A)
- `flush()` (`426-428`) → `KDRNative.flush()`; `exitApp` (`446-448`) hace `flush()` antes de cerrar. (A)

### 6.2 Save store nativo (`Lcw` + `Ld7` + `Lo7`)

| Aspecto | Comportamiento | Evidencia |
|---|---|---|
| Ubicación | Directorio de saves bajo `filesDir`; el ZIP de backup lo referencia como `kdr-store/` | `backup_rules.xml`, `data_extraction_rules.xml` (A) + `Lbm.a` (`getFilesDir`) (B) |
| Nombre de archivo | `URLEncoder.encode(clave, "UTF-8") + ".json"` | `Lsp.setItem` strings (A) |
| Carga | Al construir, lista `*.json`; acepta solo nombres que sean clave codificada + `.json` (si no, log `Skipping …: not a save file name`); decodifica UTF-8 estricto; si el JSON está corrupto, renombra a `.bad` y sigue (`Save "…" is unreadable; kept as .bad and skipped`) | `Lcw.<init>`, `Lcw.a` (B) |
| Escritura | Un **único hilo** (`newSingleThreadExecutor`, nombre de thread `kdr-save-writer` en `strings.txt:9557`); usa `AtomicFile`, `FileOutputStream`, `FileDescriptor.sync()`; errores `Could not save "…"`, `Failed to sync file output stream` | `Lo7.run` refs/strings (A/B) |
| Memoria | `ConcurrentHashMap<String,String>` + `HashSet` de pendientes; `close()` = flush + shutdown; tras cerrar, error `Save store is closed` | `Lcw` fields + strings (B) |
| Flush | `Lcw.a()` encola y espera hasta **1500 ms**; si no termina: `Saves not on disk after 1500 ms` | strings de `Lcw` (A) |

Detalle: el store mantiene los valores "en caliente" en el mapa; `getItem`/`keys` no tocan disco una vez cargados. `removeItem` borra del mapa y encola el borrado del archivo. (B)

### 6.3 Claves persistidas

Todas pasan por el bridge (el nativo no conoce su semántica). Lista de claves halladas en el JS:

| Clave | Contenido | Evidencia |
|---|---|---|
| `crownward-royal-v1` | save principal (modo "royal") | `main:947`, `main:49784` (A) |
| `crownward-trial-v3` | save del modo "trial" (variante de partida) | `main:4502`, `4630` (A) |
| `crownward-journey-v3` | save del modo "journey" | `main:4503`, `4527` (A) |
| `crownward-hints-v1` / `crownward-news-v1` | estado de hints y novedades | `main:23744`, `23766` (A) |
| `kdr-language` | idioma elegido (lo lee hasta el fallback de `index.html`) | `index.html:44`, `index.js:91`, `main:49784` (A) |
| `kdr-analytics-v1` | contador/estado del recorder de analytics | `main:48796` (A) |
| `kdr-stats-v1` | registro del recorder de estadísticas | `main:49325` (A) |
| `kdr-league-v1` | uuid v4 del jugador para ligas/nube | `main:49646` (A) |
| `kdr-league-unsent-v1` | cola de envíos de liga pendientes | `main:49647` (A) |
| `kdr-android-carried-v1` | save Android antiguo (migración a royal) | `main:49086` (A) |
| `kdr-cloud-v1` | estado de cuenta/nube (`email`, `rev`, `print`, flags) | `main:49784` (A) |
| `kdr-cloud-device-v1` | id de dispositivo (32 hex) para la nube | `main:49784` + backup rules (A) |
| `kdr-race-try-lengths` | duraciones de intentos de carrera | `main:52724` (A) |
| `kdr-reminders` (SharedPreferences, no bridge) | plan de recordatorios (`plan-version`, `plan`, `at`, …) | `Lqu.<init>` (A) |
| `kdr-install` (SharedPreferences, no bridge) | `invite` y datos de instalación/referrer | `Lqk.<init>`, `Lsp.invite` (A) |

En `strings.txt` aparecen además `kdr-haptics`, `kdr-store`, `kdr-save-writer` (9554-9559); `kdr-store` también es la ruta de la función de verificación de compras. (A)

### 6.4 Backup y migración

- `allowBackup=true`; `fullBackupContent`/`dataExtractionRules` **incluyen** `files/ kdr-store/` y **excluyen** `kdr-store/kdr-cloud-device-v1.json` tanto en cloud backup como en device transfer (A). Consecuencia: los saves viajan con el usuario, pero el id de dispositivo no (evita colisiones de nube al restaurar).
- El juego migra el save Android viejo a `crownward-royal-v1` una sola vez: lee `kdr-android-carried-v1`, convierte coronas/fragmentos/compras/cofres a la economía royal y escribe el save nuevo (`main:49086-49229`). (B)
- Formato: JSON plano por clave (no hay cifrado ni firma local visible; la integridad depende del servidor para la nube). (B)

### 6.5 `trustedNow`

- `Lkx` combina **dos fuentes** `Lsg` (implementaciones `Lix`/`Ljx`) con un par de longs (`Lrr` k/l) y devuelve un `double` en milisegundos. (B/C)
- El host lo usa como "reloj de economía" (`economyNow`) para planificar recordatorios y para sellar la nube; si devuelve `NaN` o ≤0, cae a `Date.now()` (`index:511-514`). (A)
- Intención probable: resistir el cambio de hora del usuario (anclaje a reloj monótono/uptime). La fórmula exacta no se puede reconstruir sin bytecode. (C)

---

## 7. Notificaciones y recordatorios

### 7.1 Canales y permisos

| Canal | Nombre visible | Descripción (recurso) | Uso |
|---|---|---|---|
| `reminders` | "Reminders" | el tributo del día / el trono esperando | recordatorios diarios del juego |
| `offers` | "Offers" | oferta de la Tesorería en su último día | ofertas con vencimiento (`starter_ending`, `decree_ending`) |

Evidencia: `Lqu.c` strings `reminders`/`offers` + `arsc_dump.txt:115-118` (A).

- Permiso `POST_NOTIFICATIONS`; estados calculados por `Lqu.d()`: `on` (habilitadas), `ask` (se puede pedir), `asked` (ya se pidió y no volver a insistir), `blocked` (denegado permanentemente o rationale). El bridge `notifications()` devuelve ese string; el host lo normaliza a `on/ask/blocked/none`. (`Lqu.d` strings; `index:515`; A/B)
- `askNotifications()` abre el flujo de permiso o los ajustes de notificación de la app (`android.settings.APP_NOTIFICATION_SETTINGS` + extra `APP_PACKAGE`); si no hay ajustes: log `No notification settings to open`. (B: `Lpp.run`)
- Preferencias: `kdr-reminders` guarda el plan serializado (`plan-version`, `plan`, `at`) además del detalle por recordatorio. (`Lqu.<init>`, `Lsp.setReminders`; A/B)

### 7.2 Planificación en JS

El planificador vive en `main-CCS9BKh0.js:49586-49644`:

| Regla | Valor |
|---|---|
| Ventana local | 09:00–22:00; si el aviso cae fuera, se mueve a las 09:00 (si la hora local ≥22, al día siguiente) |
| Máximo de recordatorios | 8 |
| Separación mínima entre avisos | 20 h |
| Antelación mínima / máxima | 60 s / 31 días |
| IDs | `[a-z0-9_]`, máx. 24 chars; default `notice` |
| Canal | `offers` solo para `starter_ending` y `decree_ending`; resto `reminders` |
| Campos enviados | `{id, in, title, text, channel}` |

`lF.send()` solo llama a `setReminders(...)` si `notifications() !== 'none'`, y manda `[]` para borrar. (A)

### 7.3 Lado nativo

- `setReminders(json)`: parsea el array; normaliza `in` con `System.currentTimeMillis()` (si es absoluto) y guarda; ordena; `Lqu.b(list)` cancela alarmas previas y programa cada una con `AlarmManager.setAndAllowWhileIdle`. (`Lsp.setReminders`, `Lqu.b`; A/B)
- `PendingIntent.getBroadcast` con `Intent` action **`com.outlane.kingdiesrich.REMIND`** y extra `index`; protección contra overflow de índice (`Index overflow has happened.`). (`Lqu.a`, `Lqu.b`; A)
- `ReminderReceiver` (exported=false) recibe: `BOOT_COMPLETED` y `MY_PACKAGE_REPLACED` (reprograma el plan con `Lqu.e()`/`Lqu.b()`), y `REMIND` (índice): comprueba permiso, construye la notificación y la publica. (`ReminderReceiver.onReceive` strings; A/B)
- Contenido: icono `ic_notification`, color `kdr_gold` (`#f2c75c`), imagen escalada por dimensiones, `PendingIntent.getActivity` a `MainActivity` con extras `com.outlane.kingdiesrich.reminder` y `reminder` (el flag `android.support.useSideChannel` de `NotificationCompat` también aparece). (B: refs; A: recursos)
- `onStart` cancela la alarma/notificación si la app se abrió desde el recordatorio; `onNewIntent`/`onCreate` consumen el extra y emiten el evento analytics **`reminder_open`**. (`MainActivity.k`; A/B)
- Además, el sistema de "ofertas" puede mostrar notificaciones con *timestamps* de vencimiento: el JS solo manda el plan; el nativo no evalúa contenido. (B)

---

## 8. Billing (Google Play Billing 9.1.0)

### 8.1 Integración

- Librería: `com.android.billingclient:billing` **9.1.0** (meta `play.billingclient.version`, manifest 69); actividades proxy del cliente (`ProxyBillingActivity`, `ProxyBillingActivityV2`, líneas 71/73, exported=false); permiso `BILLING` y `<queries>` de los servicios de billing (12-23). (A)
- `Llz` (KDR/Store) es el dueño del `BillingClient`: reconexión en `onResume`, manejo de compras **pendientes** (mapa/cola), listener de purchases, query de `ProductDetails` con params `inapp`, y `launchBillingFlow` con **`offerToken`** (soporta ofertas de suscripción/one-time con offer token). (B: refs `Llz.e`, `Llz.g`, `Llz.i`, strings `offerToken can not be empty`, `Google Play is not available right now.`)
- El puente JS↔billing es asíncrono por evento: `storeQuery(ids)` (init) → evento `store` type `products`; `storeBuy(productId)`; `storeConsume(token)`; y `store` type `purchase`/`result` para el resultado. (A: JS + `Llz.h` que arma `{type,result,productId,status,message}`) (B)

### 8.2 Flujo de compra (cliente)

1. Init: el adaptador JS pide `storeQuery(ao.map(p => p.id))`; el nativo responde `products:[{id, price}]` con el precio **formateado por Play** (se recorta a 24 chars). (A: `main:49217-49322`, `Wq`)
2. `buy(productId)`:
   - pre-chequeos: SKU en catálogo; starter ya comprado; pase de temporada ya comprado; piggybank fuera de rango → rechazo local; sin precio/`storeAvailable` → "Google Play is not available right now."; (A)
   - si el juego ya lo posee: "It is already yours, Your Majesty."; (A)
   - llama `KDRNative.storeBuy(productId)` y deja la orden `pending`.
3. Evento `store`:
   - `purchase {productId, orderId?, token?}`: entrega al modelo (`deliverPurchase`), luego `storeConsume(token)`; si la entrega falla, el mensaje avisa que Play reembolsa en 3 días.
   - `result {productId, status}`: `cancelled` → `closed`; `pending` → `pending`; resto `unavailable`/`failed`.
   - Órdenes ya procesadas se deduplican por `orderId`/token y solo se consume el token. (A)
4. `config {country}`: el nativo/envío de país alimenta el precio localizado y el `country` del report de stats. (A: `Wq`; B: origen nativo exacto)

### 8.3 Catálogo (cliente)

| SKU | Precio USD (catálogo) | Contenido |
|---|---|---|
| `kdr_crowns_1` | 1.99 | 80 coronas |
| `kdr_crowns_2` | 4.99 | 220 coronas |
| `kdr_crowns_3` | 9.99 | 500 coronas |
| `kdr_crowns_4` | 19.99 | 1.100 coronas |
| `kdr_crowns_5` | 39.99 | 2.400 coronas |
| `kdr_crowns_6` | 99.99 | 6.500 coronas |
| `kdr_starter` | 2.99 | 240 coronas + 100 fragmentos |
| `kdr_wall` | 4.99 | 400 coronas + 30 fragmentos |
| `kdr_hoard` | 4.99 | piggybank (alcancía) |
| `kdr_pass` | 7.99 | pase de temporada (decreto) |

Fuente: `main:1031-1042` (A). Además existen compras usadas por ligas/carreras: `kdr_race` y `kdr_friend_head` (referenciadas en la analítica y en las reglas de `payer`). (A/B)

- Los precios de la tabla son **referencia**; lo que se muestra es el precio de Play (`products`). El `usd` local se usa para calcular `spentUSD`/`paid` de saves migrados (mapa `jq`, con valores viejos distintos: p.ej. `kdr_starter` 1.99 y `kdr_crowns_5` 49.99 — legado). (A)

### 8.4 Verificación server-side

- Cada compra se reporta a `https://mcqukkghtdvxymdlzmhx.supabase.co/functions/v1/kdr-store` (función Supabase), con `apikey: sb_publishable_s4HGUS83JV4_rpLj_-OEng_sRv-JvmD` y `Content-Type: application/json`. (A: strings de `Lkt.a`, `Lcz.a`)
- Payload (strings del verificador): `{action, verify, packageName, productId, purchaseToken, orderId}`; el cliente interpreta estados `pending`, `package`, `invalid`, `refunded`, `replayed` (`Lkt` clinit). (A/B)
- `Llz.d(Purchase)` decide si reporta (`purchaseState`/token/orderId; si falta token queda `pending`) y `Llz.b` reintenta consumos fallidos (`Consume failed (attempt …)`, `asking again in … s`) sin bloquear la UI. (B)
- `Llz.h(type,result,productId,status,message)` construye el JSON que recibe JS. (B)

**Caveat**: que el servidor **conceda** o no el contenido no se puede verificar estáticamente; el cliente entrega localmente tras el `purchase` y consume. (C/D)

---

## 9. Analytics

### 9.1 Firebase (nativo)

- Proyecto Firebase `kingdiesrich`: `google_app_id 1:280884381221:android:102d965767977d23d0a1cc`, sender `280884381221`, bucket `kingdiesrich.firebasestorage.app`; `google_api_key` presente en `arsc` (valor omitido aquí a propósito). (A)
- SDK: **GMS Measurement + Firebase Analytics** (receiver/services `com.google.android.gms.measurement.*`, `FirebaseInitProvider`, DataTransport con backend `cct`). (A: manifest 75-98,121-128)
- **Privacidad/ads desactivados** por manifest: ad-id, SSAID, ad storage, ad user data, ad personalization y screen-reporting automático (ver §3.2). `MetricsOptOut` del WebView. (A)
- El bridge de analytics es `Lwh` (FirebaseAnalytics.getInstance) y `Lsp`:
  - `logEvent(nombre, propsJson)` → `Lwh.a`: valida nombres contra sets (`Lj1`), convierte `Boolean`→`1/0`, números a 2 decimales, strings ≤100 chars, descarta vacíos, y llama a Firebase. (A/B)
  - `setUserProperty(nombre, valor)` → `FirebaseAnalytics.setUserProperty` (valida contra el set permitido). (A/B)
  - `setAnalytics(boolean)` → `FirebaseAnalytics.setAnalyticsCollectionEnabled` (toggle de ajustes, por defecto **on** si no hay preferencia `analytics`); emite `settings_change` con `on/off`. (A/B)

### 9.2 Catálogo de eventos (JS → bridge)

El juego instrumenta ~50 eventos. Los agrupo (nombres exactos, A):

| Grupo | Eventos |
|---|---|
| Sesión/pantalla | `screen_view` (`screen_name`, `screen_class`), `settings_change` |
| Asedio | `tutorial_begin`, `level_start` (`level_name` = `hall_id_circulo`, `step`, `siege`, `race`, `tutorial`, `gold`, `hp`, `damage`), `level_end` (resultado, `outcome` left/fell, `seconds`, `kills`, `gold`, `finds`, `gems`, `surges`, `bosses`, `new_best`, `killed_by`, `boss`, `boss_left`), `post_score` (`score`=segundos, `level`, `character:"king"`) |
| Economía | `earn_virtual_currency`, `spend_virtual_currency` (oro/coronas/fragmentos, `item_name`), `purchase`, `pass_purchase`→`decree_seal`, `shards_purchased`, `payer` (user property) |
| Progreso | `unlock_achievement` (`hall_*`, `card_*`, `fame_*`), `kingdom_build`, `hall_select`, `progress_reset`, `kingdom_topup`, `smith_topup` |
| Mercado/forja | `market_buy`, `market_gamble`, `item_reforge`, `item_upgrade`, `socket_drill`, `item_sell`, `gem_sell`, `item_equip`, `gem_socket`, `throne_gem`, `gem_combine`, `legendary_forge`, `hoard_chest`, `hoard_star`, `hoard_smelt` |
| Royal/tienda | `revive_offer`, `revive`, `revive_decline`, `siege_double`, `treasury_claim`, `treasury_advance`, `convenience_buy`, `decree_unveil`, `decree_step`, `decree_reward`, `offer_show`, `circle_gift`, `circle_gift_open`, `circle_done`, `race_try`, `share`, `steam_wishlist` |
| Recordatorios | `reminder_open` (al abrir desde notificación) |

Fuente: `main:48796-48998` (analytics) + `main:49030-49229` (instrumentación de economía) + `MainActivity.k` (`reminder_open`). (A/B)

- **User properties**: `sieges` (bucket `0/1/2-5/6-20/21-50/51+`), `best_step`, `payer`, `aim_mode`, `haptics` (`on`/`off`). (A)
- El `screen_view` es manual porque el screen-reporting automático está desactivado (A manifest + A JS).

### 9.3 Reporte propio de estadísticas

Además de Firebase, el juego mantiene un recorder (`main:49388-49580`) y envía un **snapshot de progreso** por `KDRNative.report(json)`:

- Claves del registro (`kdr-stats-v1`): `id` (uuid), `seq`, `carried`, `from`, `install`, `day`, `days`, `active[]`, `sessions`, `away`, `play`, `siege`, `sieges`, `falls`, `bosses`, `reached{}`, `orders[{id,product,at,step,play}]`, `earned`, `spent`, `forged`, `revives`, `mark`. (A)
- Snapshot enviado: agrega `step`, `gold`, `kingdom` (suma de niveles), `cards`, `crowns`, `shards`, `bought`, `paid` (centavos), `country`, `orders` con antigüedad; throttle **10 min**, solo si analytics está activo, y deduplica si el JSON no cambió. (A)
- El nativo enriquece con `country`/`id`/`seq`/`version`/`sdk`/`device`/`source` y **encola** en `Lbm.a` (cola offline) antes del POST a `kdr-stats`; `Lcz` reintenta y borra la cola. (A/B)

---

## 10. Licencia PairIP v2

- **Qué es**: `com.pairip.*` = **PairIP LicenseCheck v2**, wrapper de Google Play Licensing para apps distribuidas en Play. El manifest declara `CHECK_LICENSE` (144), `LicenseActivity` (131) y el `Application` real es `com.pairip.application.Application` (30), que extiende `KingDiesRichApp` y engancha `LicenseClient.checkLicense(context)` en `attachBaseContext()`. (A manifest; B clases)
- **Mecánica** (`LicenseClient`):
  - Bindea a los servicios de licencias de Play (`com.android.vending`): interfaz de primer plano `ILicensingService` y de fondo `IBackgroundLicensingService`; transacciones `TRANSACTION_CHECK_LICENSE_V2`, `TRANSACTION_REPORT_SUCCESSFUL_LICENSE_CHECK`. (A/B: strings `TRANSACTION_CHECK_LICENSE_V2`, nombres de interfaces)
  - Máquina de estados: `CHECK_REQUIRED`, `FULL_CHECK_OK`, `LOCAL_CHECK_OK`, `LOCAL_CHECK_REPORTED`, `REPEATED_CHECK_REQUIRED`. (A: clases enum)
  - Incluye **chequeo local de instalador** y chequeos repetidos (`RepeatedCheckMetadata` con duración/tiempo de reintento), con reintentos logueados (`Retry #%d. License check failed…`), y "skipping" en procesos aislados. (B)
  - Validación de la respuesta: `LicenseResponseHelper` verifica **JWS** (base64 → JSON, firma con clave pública `getPublicKey`, algoritmos en constantes) y extrae `packageName`, datos de licencia y metadata de reintento. (B)
  - Si falla: `LicenseActivity` con `activitytype` (paywall o diálogo de error); el diálogo dice, en inglés, un texto tipo "Something went wrong… actualiza Google Play…"; al cerrar: `finishAndRemoveTask` + `System.exit`. (B: strings de `LicenseActivity`)
- **Trial**: `TrialClient` + `TrialStatus {NOT_UNDER_TRIAL, UNDER_TRIAL, UNKNOWN}` con `checkTrialStatus()`/`stopTrial()` (reporta fin de trial custom). Se usa solo si la app se publica como trial. (A/B)
- **Importante**: el bundle JS no contiene lógica de licencia/paywall; el prefijo CSS `trial-*` y la clave de save `crownward-trial-v3` son una **variante de partida** del juego, no la licencia. (A: `main:4502`, grep de `trial` sin API de licencia)
- **Consecuencia para el clon**: no se debe replicar PairIP ni reutilizar su `Application`; el clon necesitará su propia política (gratis, pago o cuenta), porque la licencia está atada a Play/Finsky. (A/B)

---

## 11. Backends: ligas, nube y Supabase

Hay **dos backends separados** con clientes nativos distintos.

### 11.1 API propia (`kingdiesrich.com`)

| Aspecto | Valor | Evidencia |
|---|---|---|
| Base | `https://kingdiesrich.com` + `/api/` + ruta | `Lhm.a` strings (A/B) |
| Rutas permitidas | `league`, `league/try`, `cloud` (set estático validado por `Lsp.league`) | `Lhm.<clinit>`, `Lsp.league` (A) |
| Método | `POST` | `Lhm.a` (A/B) |
| Headers | `Content-Type: application/octet-stream` o `application/json; charset=utf-8`, `User-Agent: KingDiesRich-Android/1.8.0` | `Lhm.a` strings (A) |
| Cuerpo | JSON; soporta compresión gzip (`GZIPOutputStream`/`GZIPInputStream`) y `setFixedLengthStreamingMode` | `Lhm.a` (B) |
| Respuesta | par (status HTTP, texto) que el JS parsea a JSON | `Lhm.a` (B) |
| Auth | **ninguna** a nivel HTTP (identidad = `player` uuid que manda el JS) | B |

RPC del cliente de ligas (`main:49710-49748`): `league/try {record}`; `league {t}` con `t ∈ {due, delivered, circle, group, start, results, world, champion, chronicle, gift, claimGift, invite, friends, addFriend}`; `cloud {t}`. Todos con cuerpo enriquecido con `player` (uuid v4 persistido en `kdr-league-v1`), `platform:"android"` y la versión de la app. (A)

### 11.2 Nube (sincronización de save)

- Cliente JS `kF` (`main:49829-49997`) + UI (`50022-50134+`). Estado local en `kdr-cloud-v1`: `email`, `rev`, `print` (hash FNV-1a `len:hex`), flags de aviso; `kdr-cloud-device-v1`: device id de 32 hex. (A)
- RPC por `t`: `get` → `{rev,keys,summary,updated,here,moved,gone,stale}`; `put {keys,summary,base:rev}` → `{ok,rev,moved,gone,stale}`; `code {email}`; `verify {email,code}` → `{own,player,email,save:{keys,rev,summary,updated}}`; `claim`; `forget`. (A)
- Conflictos: `moved` (otro teléfono juega) y `newer` (progreso más nuevo); el merge compara hash local con remoto. Sube cada **10 min** si la app está visible. (A)
- La restauración escribe las claves con el storage `seal` (passthrough) y recarga. (A)
- El device id está **excluido del backup** para no arrastrar identidad entre dispositivos restaurados. (A: backup rules)

### 11.3 Supabase Edge Functions

| Función | URL | Auth | Cliente | Payload |
|---|---|---|---|---|
| `kdr-stats` | `https://mcqukkghtdvxymdlzmhx.supabase.co/functions/v1/kdr-stats` | header `apikey: sb_publishable_s4HGUS83JV4_rpLj_-OEng_sRv-JvmD` | `Lcz` | JSON del snapshot + enriquecido nativo |
| `kdr-store` | `…/functions/v1/kdr-store` | idem | `Lkt` (verificación de compras) | `{action,verify,packageName,productId,purchaseToken,orderId}` |

- `Content-Type: application/json`, `POST`, timeout de conexión/lectura; `Lcz` tiene una **cola offline** en `filesDir/kdr-stats-pending.json` (se envía al volver la red y se borra al aceptar). (A/B)
- La `apikey` embebida es una **publishable/anon key** (diseñada para clientes); la autorización real vive en la edge function. (B)

---

## 12. WebView: assets, configuración y seguridad

### 12.1 Servido de assets

- El WebView **nunca** carga `file://`: usa el host virtual `https://appassets.androidplatform.net/` (dominio reservado de `WebViewAssetLoader`). (A: `shouldInterceptRequest` strings)
- `shouldInterceptRequest` (en `Lei`):
  - acepta `http`/`https`, authorities `appassets.androidplatform.net`, path que empieza con `/`;
  - **quita `..`** del path y sirve desde `assets/www/` (prefijo `www/`);
  - si el path queda vacío o apunta a un directorio, sirve `index.html`;
  - MIME: mapa de ~55 extensiones (`Lh2.a`) + `guessContentTypeFromName`; `application/octet-stream` por defecto, `text/*` y JSON/XML/mapa;
  - soporta `Accept-Ranges`/`Range` y responde `206 Partial Content` con `Content-Range` (audio/vídeo);
  - si el asset no abre: `Error opening asset path: …`; sin archivo: `Not Found` (404). (A/B)
- `shouldOverrideUrlLoading` permite **solo** `https` + host `appassets.androidplatform.net` (sin puerto); cualquier otra navegación se bloquea y loguea `Blocked navigation away from the game:` (`KDR/WebView`). (A/B)

### 12.2 Configuración del WebView

| Setting | ¿Se invoca? | Valor / nota | Certeza |
|---|---|---|---|
| JavaScript | sí | habilitado (imprescindible) | A/B |
| DOM storage | sí | habilitado | A/B |
| File access | sí | invocado; valor exacto C | B/C |
| Content access | sí | invocado; valor exacto C | B/C |
| Media playback requires user gesture | sí | invocado; valor exacto C | B/C |
| Support/BuiltIn/Display zoom | sí | se desactivan en la práctica (juego fijo) | B |
| Text zoom | sí | se ajusta con la densidad y en `onConfigurationChanged` | B |
| Geolocation | sí | invocado; sin permiso de ubicación en manifest → no funcional | B/C |
| Safe Browsing | sí | desactivado también por manifest (`EnableSafeBrowsing=false`) | A |
| Métricas WebView | — | `MetricsOptOut=true` por manifest | A |
| Renderer priority | sí | `setRendererPriorityPolicy` | B |
| Fondo | `kdr_background` | `#0e0b0d` (color de recursos) | A |
| Overscroll/scrollbars/hápticas | sí | desactivados para que se sienta app | B |

### 12.3 Robustez y superficie

- `onRenderProcessGone`: si el renderer murió, loguea `The game's renderer crashed`/`was killed`, destruye el WebView y **recrea** la vista (o termina si no puede). (B: refs de `Lei.onRenderProcessGone` + `x1` lista)
- Errores de carga: `onReceivedError` loguea `Game page failed to load: …`; `onReceivedHttpError` loguea `… for …`. (A/B)
- El puente solo existe en las páginas locales (host `appassets`); como la navegación externa se bloquea, no hay exposición de `KDRNative` a contenido remoto. (B)
- El `FileProvider` expone solo `cacheDir/shared/` (paths XML) y se usa para compartir el PNG; no se comparte `filesDir`. (A)
- Side effects: Safe Browsing off + bridge local es una postura coherente para un juego offline; el riesgo residual es un XSS en el propio bundle, que tendría acceso al bridge. (B/C)

---

## 13. Recursos nativos (arsc) y assets

| Recurso | Valor | Uso |
|---|---|---|
| `color/kdr_background` | `#ff0e0b0d` | fondo de ventana/WebView (A) |
| `color/kdr_gold` | `#fff2c75c` | color de notificación/UI (A) |
| `drawable/ic_notification` | XML | icono de notificación (A) |
| `drawable/launch_background`, `splash_logo` | XML + webp xxxhdpi | splash nativo (A) |
| `mipmap/ic_launcher*` | adaptive icon (anydpi-v21 + foreground 5 densidades) | icono (A) |
| `string/app_name` | `King Dies Rich` | label (A) |
| `string/channel_offers` + `_about` | "Offers" / descripción de oferta de la Tesorería | canal (A) |
| `string/channel_reminders` + `_about` | "Reminders" / descripción del tributo diario | canal (A) |
| `string/webview_update_*` | título/mensaje/acción/salir del update de WebView | diálogo de compatibilidad (A) |
| `string/project_id`, `google_app_id`, `gcm_defaultSenderId`, `google_storage_bucket` | proyecto Firebase | analytics (A) |
| `integer/google_play_services_version` | 12451000 | GMS (A) |
| `style/Theme.KingDiesRich`, `Theme.PlayCore.Transparent` | — | tema de la app y de Play Core (A) |
| `xml/game_mode_config` | battery/performance on, downscaling off, fps override on | integración con Game Mode de Android 12+ (A) |
| `xml/backup_rules`, `data_extraction_rules`, `shared_files`, `splits0` | ver §6.4 y §2 | backup, FileProvider, splits (A) |
| `assets/www/pixel.ttf` | fuente pixel | preload en `index.html` (A) |

- **No hay textos de UI en recursos**: toda la interfaz y el contenido están en los bundles JS (diccionarios incluidos); el nativo solo aporta los strings de notificación/WebView/Firebase. (A)
- Las 11.442 strings del DEX son en su mayoría de librerías (GMS/Firebase, Play Core, Billing, AndroidX, PairIP). (A: `strings.txt` + `classes.json`)

---

## 14. Correcciones al informe previo

Deltas respecto de `APK_REPORT.md` y suposiciones frecuentes:

1. **"No hay decompilación / no se puede ver la app nativa"**: el informe previo se centró en JS. Aquí se recupera la **estructura** de `classes.dex` (clases, campos, firmas, strings y refs cruzadas por método) sin bytecode: suficiente para atribuir roles, pero **no** para reconstruir lógica exacta. (A/B)
2. **Splits**: el informe previo menciona base + `arm64_v8a` + `en` + `mdpi`; además existen **~80 splits de idioma** (`config.*`) declarados en `splits0.xml` y `derived.apk.id=4`. El XAPK analizado no los incluye todos. (A)
3. **Sin librerías nativas**: se confirma (`extractNativeLibs=false`, no `lib/`); por lo tanto no hay JNI ni ofuscación nativa tipo DLL. El APK es **Java/Kotlin + assets**. (A)
4. **Paquete/versión**: confirmados `com.outlane.kingdiesrich` / `1.8.0` (22). El informe los tenía bien. (A)
5. **Firma**: sigue **no verificada** (no hay `apksigner` en el entorno del informe); no debe afirmarse que el APK es original de Play solo por el `stamp` del manifest. (D)
6. **"trial"**: el prefijo CSS `trial-*`, el save `crownward-trial-v3` y la clase `TrialClient` de PairIP son **tres cosas distintas**. El modo trial del juego no implementa paywall en JS; la licencia la hace PairIP. (A)
7. **Billing**: no es un wrapper genérico: Billing **9.1.0**, `ProxyBillingActivityV2`, compras pendientes, `offerToken`, y **verificación server-side en Supabase**; el catálogo cliente tiene 10 SKUs + `kdr_race`/`kdr_friend_head`. (A/B)
8. **Storage**: no es `localStorage` ni un único blob: es un archivo JSON por clave, con nombre codificado, escritura atómica en un hilo dedicado y recuperación `.bad`. (B)
9. **Backends**: hay **dos** (API propia `kingdiesrich.com` para ligas/nube y Supabase para stats/compras), no uno. (A)
10. **Analytics**: las señales publicitarias y el screen-reporting automático están **desactivados por manifest**; el `screen_view` es manual. (A)
11. **Puente**: son **29 métodos** con firmas exactas (§5.2), no "una API genérica"; los resultados de billing llegan por evento, no por retorno. (A/B)
12. **Recordatorios**: canales y límites son concretos (2 canales, máx. 8, ventana 9-22, 20 h, 31 días, 60 s); no es "schedule local notifications" genérico. (A)
13. **WebView**: `EnableSafeBrowsing=false` y `MetricsOptOut=true`; navegación externa bloqueada; `openLink` limitado a Steam. (A)
14. **Assets**: el juego se sirve desde un host virtual `appassets.androidplatform.net`, no desde `file:///android_asset`. (A)
15. **Wallpaper/live**: no aplica; no hay componentes de sistema más allá de notificaciones y billing. (A)

---

## Evidencia

| Afirmación | Fuente primaria |
|---|---|
| package/versión/SDK/splits/permisos/componentes/flags | `AndroidManifest.xml:1-146` (A) |
| `Application` real y hook de licencia | `AndroidManifest.xml:30`; `classes.json` `com.pairip.application.Application`, `LicenseClient` (A/B) |
| 29 métodos y firmas del bridge | `classes.json` `Lsp;`; refs en `allcalls2.json` (A/B) |
| Semántica JS del bridge (`KDRNative`, `KDRHost`, storage, store, league, share) | `index-CsJrbsTP.js:372-571` (A) |
| Puente nativo: `addJavascriptInterface`, settings, `evaluateJavascript` | refs de `Lo4.<init>`, `Lo4.a` en `allcalls2.json` (A) |
| Save store (nombres, AtomicFile, flush 1500 ms, `.bad`) | `Lcw`, `Lo7.run`, `Ld7.g` refs + `strings.txt:9554-9559` (A/B) |
| Claves persistidas | `main-CCS9BKh0.js:947,4502-4503,49086,49325,49646-49784,52724`; `index.html:44` (A) |
| Backup/saves | `res/xml/backup_rules.xml`, `data_extraction_rules.xml` (A) |
| Notificaciones (canales, alarmas, payload) | `Lqu.a-d`, `ReminderReceiver.onReceive`, `Lsp.setReminders` refs; `arsc_dump.txt:115-118` (A/B) |
| Planificador JS (límites 8/20 h/31 d/9-22) | `main-CCS9BKh0.js:49586-49644` (A) |
| Billing 9.1.0, catálogo, flujo | `AndroidManifest.xml:12,69-73`; `main-CCS9BKh0.js:1031-1042,49217-49322`; `Llz`/`Lkt` refs (A/B) |
| Supabase stats/compras (URLs, apikey, payloads) | `strings.txt:9306-9307,10701`; `Lcz.a`, `Lkt.a`, `Lsp.report` refs (A) |
| API propia y rutas | `Lhm.<clinit>`/`Lhm.a` refs (`kingdiesrich.com`, UA 1.8.0) (A) |
| Analytics (eventos, props, normalización) | `main-CCS9BKh0.js:48796-48998`; `Lwh.a` refs (A/B) |
| Licencia PairIP v2 (estados, JWS, dialogs) | `classes.json` `com.pairip.*`; strings de `LicenseClient`/`LicenseActivity`; manifest 30,131,144 (A/B) |
| WebView (asset loader, MIME, Range, bloqueo de navegación) | `Lei.shouldInterceptRequest`/`shouldOverrideUrlLoading` refs; `Lh2.a` (A/B) |
| Recursos | `arsc_dump.txt:1-151`; `arsc_strings.txt` (A) |
| Fallback de arranque/idiomas | `index.html:26-72` (A) |
| Stack/splits/sin libs/tamaños | `APK_REPORT.md` (B, informe previo) |

---

## Gaps / no verificado

1. **Sin runtime**: no se ejecutó el APK (regla del proyecto). Valores booleanos exactos de `WebSettings`, `setRendererPriorityPolicy`, `textZoom`, `requestAudioFocus`, `setSystemGestureExclusionRects` y patrones de vibración: solo se sabe **que se invocan** (B/C).
2. **`trustedNow`**: fórmula exacta y tolerancia del ancla temporal (C); no hay bytecode para reconstruirla.
3. **PairIP**: no se puede verificar el comportamiento real ante licencia inválida/paywall ni el formato JWS completo; los estados y textos se infieren de strings (B/C). Tampoco se sabe si el build analizado es "trial" (el `Application` de PairIP podría activarlo por configuración de Play).
4. **Billing**: no hay verificación server-side observable (edge function opaca). No se puede confirmar qué concede `kdr-store`, cómo responde ante `refunded`/`replayed`, ni si el contenido se entrega antes o después de consumir. (C/D)
5. **Analytics**: no se puede confirmar qué eventos llegan a Firebase (DataTransport/GMS internos), ni la retención/consentimiento en la UE ni si hay `AnalyticsStorage` específico; el bridge solo muestra la intención. (C)
6. **API `kingdiesrich.com`**: semántica de cada `t` de liga/nube, formato exacto de respuesta, autenticación real (no hay cookie/token visible en el cliente) y reglas anti-trampas. (C)
7. **Nube**: no se ve hashing/cripto de contenido (solo FNV-1a para dedupe local); la autorización y el control de conflictos son del servidor. (C)
8. **R8**: varias clases son **fusiones** de runnables/lambdas (`Lpp`, `Lnp`, `Lrp`, `Lo7`, `Lni`, `Le8`): una misma clase sirve a varios flujos por un `switch` sobre un byte; atribuir "una clase = una función" es incorrecto. Quedan identidades parciales (p.ej. `Lni` contiene GMS/insets; `Le8` contiene SQLite de GMS + billing + review). (B)
9. **Firma del APK**: no verificada (no `apksigner`); hash y origen Play solo por `stamp` del manifest y por el informe previo. (D)
10. **Procesos**: no se puede confirmar si PairIP corre en proceso separado (`isIsolatedProcess`) en esta build ni si `LicenseContentProvider` se usa realmente. (D)
11. **Assets faltantes**: el XAPK analizado no incluye todos los splits de idioma (`config.*`), así que el contenido localizado de algunos idiomas no está en `assets/www/` de esta copia (se descargan de Play). (A/B)
12. **Modo de prueba/dev**: el host JS acepta flags/`devLeague` (ver cap. 07), pero no se verificó cómo se activan en producción. (C)

