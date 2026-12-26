# Guía Paso a Paso: Credenciales, Claves y Publicación de Inbly

Esta guía detalla exactamente **cómo crear, obtener y configurar cada clave, secreto, webhook y firma** necesarios para llevar **Inbly** (`pe.inbly.app`) a **Staging** y **Producción** en Google Play.

> [!CAUTION]
> **Regla de oro de seguridad:**
> - **NUNCA** subas archivos `.env`, `key.properties`, `*.jks`, `*.keystore` ni archivos `service-account*.json` a Git.
> - Las claves privadas (`SUPABASE_SERVICE_ROLE_KEY`, `WHATSAPP_ACCESS_TOKEN`, `WHATSAPP_APP_SECRET`, `CULQI_PRIVATE_KEY`, `CULQI_WEBHOOK_SECRET`, `GOOGLE_PLAY_SERVICE_ACCOUNT_JSON`, `FIREBASE_SERVICE_ACCOUNT_JSON`, `INTERNAL_WORKER_SECRET`) van **únicamente** en **Supabase Secrets** (backend), **jamás** en Flutter (`--dart-define`).

---

## 0. Mapa rápido de dónde va cada credencial

| Variable / Archivo | Dónde se obtiene | Dónde se guarda | ¿Pública o Secreta? |
|---|---|---|---|
| `APP_ENV` | Tú eliges (`staging` o `prod`) | `--dart-define` al compilar Flutter | Pública |
| `SUPABASE_URL` | Supabase → Settings → API | `--dart-define` en Flutter | Pública |
| `SUPABASE_ANON_KEY` | Supabase → Settings → API | `--dart-define` en Flutter | Pública (protegida por RLS) |
| `PRIVACY_POLICY_URL` | Tu web (`https://inbly.pe/privacidad`) | `--dart-define` en Flutter | Pública |
| `TERMS_URL` | Tu web (`https://inbly.pe/terminos`) | `--dart-define` en Flutter | Pública |
| `ACCOUNT_DELETION_URL` | Tu web (`https://inbly.pe/eliminar-cuenta`) | `--dart-define` en Flutter | Pública |
| `SUPPORT_EMAIL` | Tu correo (`soporte@inbly.pe`) | `--dart-define` en Flutter | Pública |
| `PLAY_SUBSCRIPTION_PRODUCT_ID` | Play Console (`pro_subscription`) | `--dart-define` en Flutter | Pública |
| `SUPABASE_SERVICE_ROLE_KEY` | Supabase → Settings → API | Automática en Supabase Edge Functions | **SECRETA** |
| `INTERNAL_WORKER_SECRET` | Generada por ti (aleatoria) | Supabase Secrets + Cron SQL | **SECRETA** |
| `WHATSAPP_VERIFY_TOKEN` | Generada por ti (aleatoria) | Supabase Secrets + Meta Webhook | **SECRETA** |
| `WHATSAPP_APP_SECRET` | Meta Developers → Basic Settings | Supabase Secrets | **SECRETA** |
| `WHATSAPP_ACCESS_TOKEN` | Meta Business → System User | Supabase Secrets | **SECRETA** |
| `CULQI_PRIVATE_KEY` | Panel Culqi → API Keys | Supabase Secrets | **SECRETA** |
| `CULQI_WEBHOOK_SECRET` | Panel Culqi → Webhooks | Supabase Secrets | **SECRETA** |
| `GOOGLE_PLAY_PACKAGE_NAME` | Play Console (`pe.inbly.app`) | Supabase Secrets | Interna |
| `GOOGLE_PLAY_SERVICE_ACCOUNT_JSON` | Google Cloud IAM → Service Account | Supabase Secrets | **SECRETA** |
| `PUBSUB_RTDN_AUDIENCE` | URL de tu función `billing-rtdn` | Supabase Secrets + Pub/Sub | Interna |
| `FIREBASE_PROJECT_ID` | Firebase Console → General | Supabase Secrets | Interna |
| `FIREBASE_SERVICE_ACCOUNT_JSON` | Firebase → Cuentas de servicio | Supabase Secrets | **SECRETA** |
| `inbly-upload-keystore.jks` + `app/android/key.properties` | Generados con `keytool` en tu PC | Solo en tu PC / CI secrets (fuera de Git) | **SECRETA** |

---

## Paso 1. Supabase (Base de datos, Auth, Storage y Edge Functions)

### 1.1 Crear el proyecto en Supabase
1. Entra a [https://supabase.com/dashboard](https://supabase.com/dashboard) e inicia sesión.
2. Haz clic en **New project**.
3. Completa:
   - **Name:** `inbly-prod` (se recomienda crear primero uno `inbly-staging` para pruebas).
   - **Database Password:** genera una contraseña fuerte y guárdala en un gestor de contraseñas (ej. Bitwarden / 1Password).
   - **Region:** `South America (São Paulo)` (menor latencia para Perú) o `US East (N. Virginia)`.
4. Espera 1–2 minutos a que termine el aprovisionamiento.

### 1.2 Sacar `SUPABASE_URL`, `SUPABASE_ANON_KEY` y `SUPABASE_SERVICE_ROLE_KEY`
1. En tu proyecto de Supabase, ve al menú izquierdo: **Project Settings (engranaje) → API** (o **API Keys**).
2. Copia:
   - **Project URL** → este es tu `SUPABASE_URL` (ejemplo: `https://abcdefghijklm.supabase.co`). Guarda también tu `<PROJECT_REF>` (la parte `abcdefghijklm`).
   - **anon / public** (o **Publishable key**) → este es tu `SUPABASE_ANON_KEY`.
   - **service_role** (o **Secret key**) → este es tu `SUPABASE_SERVICE_ROLE_KEY` *(nota: Supabase ya inyecta `SUPABASE_URL` y `SUPABASE_SERVICE_ROLE_KEY` automáticamente en Edge Functions, pero anótala solo si la necesitas para administración; nunca la pongas en Flutter)*.

### 1.3 Configurar redirección de Auth (Deep Links)
1. En Supabase ve a **Authentication → URL Configuration**.
2. En **Site URL**, coloca `https://inbly.pe`.
3. En **Redirect URLs**, haz clic en **Add URL** y agrega:
   - `inbly://auth-callback`
4. Guarda los cambios. Esto permite que los correos de confirmación y recuperación de contraseña abran tu app Android.

### 1.4 Generar `INTERNAL_WORKER_SECRET` y `WHATSAPP_VERIFY_TOKEN`
Abre **PowerShell** en tu PC y ejecuta:
```powershell
# Generar INTERNAL_WORKER_SECRET (64 caracteres hex)
-join ((1..32) | ForEach-Object { '{0:x2}' -f (Get-Random -Maximum 256) })

# Generar WHATSAPP_VERIFY_TOKEN (48 caracteres hex)
-join ((1..24) | ForEach-Object { '{0:x2}' -f (Get-Random -Maximum 256) })
```
Guarda ambos valores en tu gestor de contraseñas.

### 1.5 Instalar Supabase CLI, subir migraciones y desplegar las 10 Edge Functions
1. Instala Supabase CLI en Windows (elige una opción):
   ```powershell
   # Opción A: Scoop (recomendada en Windows)
   scoop bucket add supabase https://github.com/supabase/scoop-bucket.git
   scoop install supabase

   # Opción B: npx sin instalar globalmente (requiere Node.js)
   npx supabase --version
   ```
2. Desde la raíz del proyecto (`C:\proyectosandroid\autocommerce`), inicia sesión y enlaza tu proyecto:
   ```powershell
   cd C:\proyectosandroid\autocommerce
   supabase login
   supabase link --project-ref TU_PROJECT_REF
   ```
3. Aplica las 2 migraciones SQL (tablas, RLS, Storage `product-images`, RPCs y Realtime):
   ```powershell
   supabase db push
   ```
   *(Verifica en **Supabase → Table Editor** que existan las 23 tablas y en **Storage** el bucket privado `product-images`.)*
4. Despliega las **10 Edge Functions**.
   > [!IMPORTANT]
   > Las 4 funciones marcadas con `--no-verify-jwt` **deben** llevar esa bandera porque son invocadas por Meta, Culqi, Google Pub/Sub o el Cron interno (que no envían un JWT de usuario de Supabase, sino sus propias firmas HMAC / OIDC / secreto interno que cada función ya valida).

   ```powershell
   # Funciones llamadas por webhooks externos o Cron (validan HMAC / OIDC / secreto interno)
   supabase functions deploy whatsapp-webhook --no-verify-jwt
   supabase functions deploy payment-webhook --no-verify-jwt
   supabase functions deploy billing-rtdn --no-verify-jwt
   supabase functions deploy outbox-worker --no-verify-jwt

   # Funciones llamadas desde la app Flutter con JWT de usuario autenticado
   supabase functions deploy send-message
   supabase functions deploy order-command
   supabase functions deploy create-payment
   supabase functions deploy payment-status
   supabase functions deploy billing-verify
   supabase functions deploy account-deletion
   ```

### 1.6 Activar el Cron automático de `outbox-worker` (cada 1 minuto)
1. En Supabase Dashboard ve a **Database → Extensions** y habilita:
   - `pg_cron`
   - `pg_net`
2. Ve a **SQL Editor → New Query**, reemplaza `TU_PROJECT_REF` y `TU_INTERNAL_WORKER_SECRET` y ejecuta:
   ```sql
   SELECT cron.schedule(
     'inbly-outbox-worker-every-minute',
     '* * * * *',
     $$
     SELECT net.http_post(
       url := 'https://TU_PROJECT_REF.supabase.co/functions/v1/outbox-worker',
       headers := jsonb_build_object(
         'Content-Type', 'application/json',
         'x-internal-worker-secret', 'TU_INTERNAL_WORKER_SECRET'
       ),
       body := '{}'::jsonb
     );
     $$
   );
   ```

---

## Paso 2. Meta / WhatsApp Cloud API (Oficial)

### 2.1 Crear la aplicación en Meta for Developers
1. Entra a [https://developers.facebook.com](https://developers.facebook.com) e inicia sesión con tu cuenta de Facebook/Meta Business.
2. Haz clic en **My Apps → Create App**.
3. Selecciona **Other → Business** (o caso de uso *Connect with customers through WhatsApp*).
4. Asigna el nombre **Inbly**, correo de contacto y vincula tu **Business Portfolio** (Meta Business Suite).

### 2.2 Sacar `WHATSAPP_APP_SECRET`
1. Dentro de tu app en Meta Developers, ve al menú izquierdo: **App settings → Basic**.
2. En el campo **App Secret**, haz clic en **Show**, ingresa tu contraseña y copia el valor → este es tu `WHATSAPP_APP_SECRET`.

### 2.3 Agregar WhatsApp y sacar `Phone Number ID`
1. En el menú izquierdo de tu app, agrega el producto **WhatsApp** → ve a **WhatsApp → API Setup**.
2. Verás un número de prueba (para `staging`) o podrás hacer clic en **Add phone number** para vincular tu número real de empresa (para `prod`).
3. Debajo del número elegido, copia el **Phone number ID** (un número largo como `102938475610293`).
   - Este `Phone Number ID` **NO es secreto**: luego lo ingresarás dentro de la app Inbly en **Negocio → Integraciones → Configurar Phone Number ID**.

### 2.4 Generar `WHATSAPP_ACCESS_TOKEN` permanente (System User)
> [!WARNING]
> El token que aparece en *API Setup* caduca en **24 horas**. Para producción **debes** crear un **System User Token** permanente.
> **Nota:** Meta solo permite **1 System User con rol `Admin`** por portafolio comercial, pero **sí permite crear múltiples System Users con rol `Employee` (Empleado)** — y para WhatsApp Cloud API **no necesitas rol `Admin`**, `Employee` funciona igual y además aísla completamente a Inbly de otros bots que ya tengas.

1. Entra a [https://business.facebook.com/settings](https://business.facebook.com/settings) (Configuración del negocio).
2. Ve a **Users → System Users** → clic en **Add**:
   - **Name:** `inbly-backend`
   - **Role:** **`Employee` (Empleado)** *(recomendado: evita el límite de 1 Admin y aísla los permisos solo a Inbly)*.
   - *(Alternativa si prefieres reutilizar tu System User `Admin` existente: no crees otro usuario; solo asígnale los assets de `Inbly` sin quitar los de tu otro bot y genera un **nuevo token** seleccionando únicamente la App `Inbly`. Generar un token nuevo para otra App **no invalida** el token de tu otro bot.)*
3. Selecciona el usuario `inbly-backend` → clic en **Assign Assets**:
   - En **Apps**, selecciona **solo** tu app **Inbly** y activa **Full control**.
   - En **WhatsApp Accounts**, selecciona **solo** la cuenta de WhatsApp Business de Inbly y activa **Full control**.
4. Haz clic en **Generate new token**:
   - Selecciona tu app **Inbly**.
   - **Token expiration:** `Never` (o el máximo permitido).
   - Marca los permisos: `whatsapp_business_messaging` y `whatsapp_business_management`.
5. Copia el token generado (empieza por `EAA...`) → este es tu `WHATSAPP_ACCESS_TOKEN`.

### 2.5 Configurar el Webhook en Meta *(hacer después del Paso 6 cuando ya hayas cargado los secretos en Supabase)*
1. En Meta Developers ve a **WhatsApp → Configuration → Webhook → Edit**.
2. Completa:
   - **Callback URL:** `https://TU_PROJECT_REF.supabase.co/functions/v1/whatsapp-webhook`
   - **Verify token:** el `WHATSAPP_VERIFY_TOKEN` que generaste en el Paso 1.4.
3. Haz clic en **Verify and save** (debe responder `200 OK`).
4. En **Webhook fields → Manage**, suscríbete al campo **`messages`**.
5. Para salir a producción, cambia el interruptor superior de tu app en Meta de **Development** a **Live** (requiere cargar tu URL de Política de Privacidad en *App Settings → Basic*).

---

## Paso 3. Culqi (Cobros de pedidos en Perú — PEN)

> [!NOTE]
> Para **Staging** usa [https://integ-panel.culqi.com](https://integ-panel.culqi.com) (tarjetas/Yape de prueba).
> Para **Producción** usa [https://panel.culqi.com](https://panel.culqi.com) (requiere afiliación del comercio con RUC y cuenta bancaria).

### 3.1 Sacar `CULQI_PRIVATE_KEY`
1. Inicia sesión en el panel de Culqi (Integración o Producción).
2. Ve al menú izquierdo: **Desarrollo → API Keys**.
3. Copia la **Llave privada** (`sk_test_...` para staging o `sk_live_...` para producción) → este es tu `CULQI_PRIVATE_KEY`.

### 3.2 Configurar el Webhook y sacar `CULQI_WEBHOOK_SECRET`
1. En el panel de Culqi, ve a **Desarrollo → Webhooks** → clic en **Crear webhook** (o **Agregar URL**).
2. Configura:
   - **URL:** `https://TU_PROJECT_REF.supabase.co/functions/v1/payment-webhook`
   - **Eventos a suscribir:**
     - `order.status.changed`
     - `charge.creation.succeeded`
     - `charge.creation.failed`
3. Guarda el webhook y copia el **Secret / Firma del webhook** (o configura tu clave secreta de firma en el panel) → este es tu `CULQI_WEBHOOK_SECRET`.

---

## Paso 4. Firebase (Notificaciones Push FCM HTTP v1)

### 4.1 Crear proyecto Firebase y sacar `FIREBASE_PROJECT_ID`
1. Entra a [https://console.firebase.google.com](https://console.firebase.google.com) → **Agregar proyecto** → nómbralo `inbly-prod`.
2. Dentro del proyecto, haz clic en el engranaje superior izquierdo → **Configuración del proyecto → General**.
3. Copia el **ID del proyecto** (ej. `inbly-prod-12345`) → este es tu `FIREBASE_PROJECT_ID`.

### 4.2 Sacar `FIREBASE_SERVICE_ACCOUNT_JSON`
1. En **Configuración del proyecto**, ve a la pestaña **Cuentas de servicio** (*Service accounts*).
2. En **SDK de Firebase Admin**, haz clic en **Generar nueva clave privada** → descarga el archivo `.json` (guárdalo fuera del repo, ej. `C:\secretos-inbly\firebase-sa.json`).
3. Para cargarlo en Supabase Secrets, conviértelo a una sola línea en PowerShell (sin saltos de línea):
   ```powershell
   $firebaseJson = (Get-Content -Raw 'C:\secretos-inbly\firebase-sa.json' | ConvertFrom-Json | ConvertTo-Json -Compress)
   ```
   Ese texto compacto es tu `FIREBASE_SERVICE_ACCOUNT_JSON`.

---

## Paso 5. Google Play Console, Billing y RTDN

### 5.1 Crear cuenta y app en Google Play Console
1. Regístrate en [https://play.google.com/console](https://play.google.com/console) (pago único de USD 25 y verificación de identidad).
2. Haz clic en **Crear aplicación**:
   - **Nombre:** `Inbly`
   - **Idioma predeterminado:** Español (Latinoamérica)
   - **Tipo:** Aplicación · **Gratis** (con compras integradas / suscripciones).
3. El identificador de paquete de tu app es `pe.inbly.app` → este es tu `GOOGLE_PLAY_PACKAGE_NAME`.

### 5.2 Crear el producto de suscripción (`pro_subscription`)
> Nota: Google Play requiere haber subido al menos un `.aab` en **Pruebas internas** antes de habilitar la creación de suscripciones en algunos casos. Si el menú aparece bloqueado, completa primero el Paso 8 y sube un primer borrador a Pruebas internas.

1. Ve a **Monetizar con Play → Productos → Suscripciones → Crear suscripción**.
2. Completa exactamente estos IDs (coinciden con `app_config.dart` y `billing-verify/index.ts`):
   - **ID del producto:** `pro_subscription` (este es tu `PLAY_SUBSCRIPTION_PRODUCT_ID`).
   - **Nombre:** `Inbly Pro`
3. Dentro de `pro_subscription`, crea **2 planes base** (*Base plans*):
   - Plan base 1: **ID del plan base:** `monthly` · Renovación automática mensual · Precio PEN (ej. S/ 49.00). Haz clic en **Activar**.
   - Plan base 2: **ID del plan base:** `annual` · Renovación automática anual · Precio PEN (ej. S/ 470.00). Haz clic en **Activar**.

### 5.3 Crear Service Account para Google Play Developer API (`GOOGLE_PLAY_SERVICE_ACCOUNT_JSON`)
1. Entra a [https://console.cloud.google.com](https://console.cloud.google.com) y selecciona o crea un proyecto Google Cloud (ej. `inbly-play-billing`).
2. Ve a **APIs y servicios → Biblioteca**, busca y habilita:
   - **Google Play Android Developer API**
   - **Cloud Pub/Sub API**
3. Ve a **IAM y administración → Cuentas de servicio → Crear cuenta de servicio**:
   - **Nombre:** `inbly-play-verifier`
   - Crea y copia su correo (`inbly-play-verifier@TU-PROYECTO.iam.gserviceaccount.com`).
4. Abre esa cuenta de servicio → pestaña **Claves → Agregar clave → Crear clave nueva → JSON** → guárdala fuera del repo (`C:\secretos-inbly\play-sa.json`).
5. **Conceder acceso en Google Play Console:**
   - Entra a **Google Play Console → Usuarios y permisos → Invitar a nuevos usuarios**.
   - Pega el correo `inbly-play-verifier@TU-PROYECTO.iam.gserviceaccount.com`.
   - En **Permisos de la aplicación**, selecciona **Inbly** y activa:
     - **Ver datos financieros, pedidos y respuestas de encuestas de cancelación**
     - **Gestionar pedidos y suscripciones**
   - Haz clic en **Invitar usuario** y **Guardar cambios** (puede tardar hasta 24h en propagarse en Google; para forzarlo, edita ligeramente la descripción de un producto en Play Console).
6. Convierte el JSON a una sola línea para Supabase:
   ```powershell
   $playJson = (Get-Content -Raw 'C:\secretos-inbly\play-sa.json' | ConvertFrom-Json | ConvertTo-Json -Compress)
   ```
   Ese texto es tu `GOOGLE_PLAY_SERVICE_ACCOUNT_JSON`.

### 5.4 Configurar RTDN (Google Cloud Pub/Sub) y `PUBSUB_RTDN_AUDIENCE`
1. En **Google Cloud Console → Pub/Sub → Temas (Topics) → Crear tema**:
   - **ID del tema:** `inbly-play-rtdn`
   - Copia el nombre completo: `projects/TU-GCP-PROJECT-ID/topics/inbly-play-rtdn`.
2. Abre el tema `inbly-play-rtdn` → pestaña **Permisos → Agregar principal**:
   - **Principal:** `google-play-developer-notifications@system.gserviceaccount.com`
   - **Rol:** `Pub/Sub Publisher` (Publicador de Pub/Sub).
3. En **Pub/Sub → Suscripciones → Crear suscripción**:
   - **ID de suscripción:** `inbly-play-rtdn-push`
   - **Tema:** `inbly-play-rtdn`
   - **Tipo de entrega:** `Push`
   - **URL de extremo:** `https://TU_PROJECT_REF.supabase.co/functions/v1/billing-rtdn`
   - Marca **Habilitar autenticación (Enable authentication)**:
     - **Cuenta de servicio:** selecciona `inbly-play-verifier@...`
     - **Audiencia (Audience):** `https://TU_PROJECT_REF.supabase.co/functions/v1/billing-rtdn` → este mismo valor exacto es tu `PUBSUB_RTDN_AUDIENCE`.
4. En **Google Play Console → tu app Inbly → Monetizar con Play → Configuración de monetización**:
   - En **Notificaciones de desarrollador en tiempo real**, activa las notificaciones y pega:
     `projects/TU-GCP-PROJECT-ID/topics/inbly-play-rtdn`
   - Haz clic en **Enviar notificación de prueba** (después de cargar los secretos en el Paso 6).

### 5.5 Agregar License Testers (para probar pagos sin cobro real)
1. En **Google Play Console → Configuración (menú raíz) → Pruebas de licencias**.
2. Crea una lista de correos Gmail de prueba y guárdala. Esos correos podrán comprar suscripciones en `staging` / Pruebas internas con tarjeta de prueba sin cargo real.

---

## Paso 6. Cargar todos los secretos en Supabase

Crea un archivo temporal **fuera del repositorio** (por ejemplo `C:\secretos-inbly\supabase.secrets.env`) con tus valores reales y ejecútalo con Supabase CLI:

```powershell
# 1. Crear archivo temporal con todos los secretos (ejemplo de estructura)
@"
INTERNAL_WORKER_SECRET=PEGA_AQUI_TU_SECRETO_64_HEX
WHATSAPP_VERIFY_TOKEN=PEGA_AQUI_TU_VERIFY_TOKEN
WHATSAPP_APP_SECRET=PEGA_AQUI_TU_META_APP_SECRET
WHATSAPP_ACCESS_TOKEN=PEGA_AQUI_TU_SYSTEM_USER_TOKEN
CULQI_PRIVATE_KEY=PEGA_AQUI_TU_SK_TEST_O_SK_LIVE
CULQI_WEBHOOK_SECRET=PEGA_AQUI_TU_CULQI_WEBHOOK_SECRET
GOOGLE_PLAY_PACKAGE_NAME=pe.inbly.app
GOOGLE_PLAY_SERVICE_ACCOUNT_JSON=$playJson
PUBSUB_RTDN_AUDIENCE=https://TU_PROJECT_REF.supabase.co/functions/v1/billing-rtdn
FIREBASE_PROJECT_ID=PEGA_AQUI_TU_FIREBASE_PROJECT_ID
FIREBASE_SERVICE_ACCOUNT_JSON=$firebaseJson
"@ | Set-Content -Encoding UTF8 'C:\secretos-inbly\supabase.secrets.env'

# 2. Subir todos los secretos a tu proyecto Supabase
cd C:\proyectosandroid\autocommerce
supabase secrets set --env-file 'C:\secretos-inbly\supabase.secrets.env'

# 3. Verificar que quedaron registrados (solo muestra nombres y hashes, nunca valores)
supabase secrets list
```

> Después de confirmar que `supabase secrets list` muestra las 11 variables, elimina `C:\secretos-inbly\supabase.secrets.env` y guarda tus backups solo en un gestor de contraseñas cifrado.

---

## Paso 7. URLs legales obligatorias (Google Play + Ley N.º 29733 Perú)

Antes de enviar a revisión en Google Play, publica estas 3 páginas estáticas en HTTPS (pueden ir en Cloudflare Pages, Vercel o tu dominio `inbly.pe`):

1. **`https://inbly.pe/privacidad` (`PRIVACY_POLICY_URL`):**
   - Qué datos recolecta la app (correo, nombre, datos de negocio, catálogo, pedidos, conversaciones).
   - Terceros procesadores (Supabase, Meta WhatsApp Cloud API, Culqi, Google Play, Firebase).
   - Derechos ARCO bajo la Ley N.º 29733 (Perú) y correo de contacto `soporte@inbly.pe`.
2. **`https://inbly.pe/terminos` (`TERMS_URL`):**
   - Alcance del servicio SaaS, planes Gratis / Pro, responsabilidad comercial de los pedidos/cobros de cada tienda.
3. **`https://inbly.pe/eliminar-cuenta` (`ACCOUNT_DELETION_URL`):**
   - Explica los pasos para eliminar la cuenta desde la app (*Negocio → Cuenta y seguridad → Solicitar eliminación de cuenta*) y ofrece un formulario o correo para solicitarlo sin tener la app instalada (requisito obligatorio de Google Play).

---

## Paso 8. Generar el Keystore de firma Android (`.jks` y `key.properties`)

> [!CAUTION]
> **Si pierdes tu archivo `.jks` o sus contraseñas**, tendrás que solicitar un restablecimiento de clave de carga en Play Console. Guárdalo **fuera de la carpeta Git** (ej. `C:\secretos-inbly\inbly-upload-keystore.jks`) y haz una copia de seguridad cifrada.

### 8.1 Generar el Upload Keystore con `keytool`
Ejecuta en PowerShell (usa el JDK incluido con Android Studio si `keytool` no está en tu PATH):

```powershell
New-Item -ItemType Directory -Force -Path 'C:\secretos-inbly' | Out-Null

# Si keytool está en PATH:
keytool -genkey -v `
  -keystore 'C:\secretos-inbly\inbly-upload-keystore.jks' `
  -storetype JKS `
  -keyalg RSA `
  -keysize 2048 `
  -validity 10000 `
  -alias inbly-upload
```
*(Si PowerShell dice que `keytool` no existe, usa `"C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe"` en lugar de `keytool`.)*

Te pedirá:
- **Contraseña del almacén (`storePassword`)** y **contraseña de clave (`keyPassword`)**: usa contraseñas fuertes y guárdalas.
- **Nombre, organización, ciudad (Ayacucho), departamento, código de país (`PE`)**.

### 8.2 Crear `app/android/key.properties`
Copia la plantilla [app/android/key.properties.example](../app/android/key.properties.example) a `app/android/key.properties` (este archivo ya está bloqueado en `.gitignore` y en el CI `secret_guard`):

```properties
storePassword=TU_STORE_PASSWORD
keyPassword=TU_KEY_PASSWORD
keyAlias=inbly-upload
storeFile=C:/secretos-inbly/inbly-upload-keystore.jks
```
*(Usa barras inclinadas `/` en `storeFile` para que Gradle en Windows lea la ruta sin problemas de escape.)*

---

## Paso 9. Compilar el App Bundle (`.aab`) firmado y publicar en Google Play

### 9.1 Compilar para Staging (pruebas internas con Sandbox)
```powershell
cd C:\proyectosandroid\autocommerce\app
flutter analyze --fatal-infos
flutter test
flutter build appbundle --release `
  --dart-define=APP_ENV=staging `
  --dart-define=SUPABASE_URL=https://TU_PROJECT_REF_STAGING.supabase.co `
  --dart-define=SUPABASE_ANON_KEY=TU_ANON_KEY_STAGING `
  --dart-define=PRIVACY_POLICY_URL=https://inbly.pe/privacidad `
  --dart-define=TERMS_URL=https://inbly.pe/terminos `
  --dart-define=ACCOUNT_DELETION_URL=https://inbly.pe/eliminar-cuenta `
  --dart-define=SUPPORT_EMAIL=soporte@inbly.pe `
  --dart-define=PLAY_SUBSCRIPTION_PRODUCT_ID=pro_subscription
```

### 9.2 Compilar para Producción
Antes de cada nueva publicación, sube el número de versión en `app/pubspec.yaml` (ej. `version: 1.0.0+1` → `1.0.1+2`) y ejecuta:

```powershell
cd C:\proyectosandroid\autocommerce\app
flutter build appbundle --release `
  --dart-define=APP_ENV=prod `
  --dart-define=SUPABASE_URL=https://TU_PROJECT_REF_PROD.supabase.co `
  --dart-define=SUPABASE_ANON_KEY=TU_ANON_KEY_PROD `
  --dart-define=PRIVACY_POLICY_URL=https://inbly.pe/privacidad `
  --dart-define=TERMS_URL=https://inbly.pe/terminos `
  --dart-define=ACCOUNT_DELETION_URL=https://inbly.pe/eliminar-cuenta `
  --dart-define=SUPPORT_EMAIL=soporte@inbly.pe `
  --dart-define=PLAY_SUBSCRIPTION_PRODUCT_ID=pro_subscription
```

El archivo listo para subir quedará en:
`app\build\app\outputs\bundle\release\app-release.aab`

### 9.3 Checklist final en Google Play Console
1. **Firma de aplicaciones de Play (Play App Signing):** acéptala al subir el primer `.aab` en **Pruebas → Pruebas internas**.
2. **Ficha de Play Store:** sube icono 512×512 PNG, gráfico de funciones 1024×500 PNG y al menos 2–4 capturas de pantalla de teléfono.
3. **Contenido de la app (obligatorio):**
   - **Política de privacidad:** `https://inbly.pe/privacidad`
   - **Seguridad de los datos (Data Safety):** declara correo/nombre (gestión de cuentas), fotos de productos opcionales, datos cifrados en tránsito, y eliminación de cuenta disponible (`https://inbly.pe/eliminar-cuenta`).
   - **Acceso a la app:** si el revisor de Google necesita iniciar sesión, crea una cuenta de prueba dedicada y proporciona correo y contraseña en *Acceso a la app*.
   - **Clasificación de contenido**, **Público objetivo** (mayores de 18 / comercios) y **Declaración de anuncios** (No contiene anuncios).
4. **Flujo recomendado de lanzamiento:**
   - **Pruebas internas** (tú y tu equipo: verificar login, onboarding, catálogo con foto, WhatsApp webhook, cobro Culqi sandbox, compra con License Tester, eliminación de cuenta).
   - **Pruebas cerradas** (requerido por Google Play para cuentas personales nuevas: 12 testers durante 14 días continuos).
   - **Producción:** promover la versión validada y enviar a revisión.
