# Divide la Cuenta · Micro app con agente de IA (Flutter Web + Gemini)

**Autor:** _Juan Jose Garcia Alas_ · **Carné:** _261574_

Micro app de una sola pantalla de chat. Un asistente basado en **Gemini** (vía **Firebase AI Logic**, paquete `firebase_ai`) recibe pedidos en lenguaje natural y **decide** cuándo usar la herramienta propia de la app `dividir_cuenta(total, personas, porcentaje_propina)`. La **app** valida los argumentos, ejecuta el cálculo y devuelve el resultado al modelo con `Content.functionResponses`; el modelo redacta la respuesta final con ese resultado.

El chat muestra la **trazabilidad** de cada paso:

1. 🟣 **Decisión del agente**: nombre de la herramienta y argumentos propuestos.
2. 🟢 **Resultado** ejecutado por la app (o 🔴 error de validación devuelto al modelo).
3. 💬 **Respuesta final** del agente basada en ese resultado.

---

## Arquitectura

```
lib/
├─ main.dart                      Inicializa Firebase y Riverpod
├─ app.dart                       MaterialApp (Material 3)
├─ agente/
│  ├─ agente.dart                 Bucle agéntico con máximo de iteraciones
│  ├─ herramienta.dart            Contrato de una herramienta
│  ├─ herramientas_tareas.dart    FunctionDeclaration + ejecución de dividir_cuenta
│  ├─ mensajes.dart               Mensajes del chat (incluye trazas)
│  └─ modelo_agente.dart          Abstracción del modelo (Gemini o simulado)
├─ ia/
│  ├─ gemini_modelo_agente.dart   Gemini vía Firebase AI Logic + instrucciones del sistema
│  └─ modelo_simulado.dart        Modelo determinista para tests / demo sin red
├─ dominio/
│  ├─ tarea.dart                  DivisionCuenta: cálculo en centavos
│  ├─ validadores.dart            Validación de argumentos
│  ├─ fechas.dart                 Formato de hora
│  └─ repositorio_tareas.dart     Contrato del historial del chat
├─ datos/repositorio_memoria.dart Historial en memoria
├─ estado/providers.dart          Providers de Riverpod
└─ pantallas/
   ├─ asistente_screen.dart       Pantalla de chat
   └─ tareas_screen.dart          Vista de la declaración e instrucciones
```

Flujo: `Usuario → Agente → Gemini → (FunctionCall) → la APP valida y ejecuta → Content.functionResponses → Gemini → respuesta final`.

---

## Instrucciones del sistema

Definidas en `lib/ia/gemini_modelo_agente.dart` (`GeminiModeloAgente.instruccionesSistema`):

```text
Eres "Cabal", un asistente en español, amigable y claro, que ayuda a dividir cuentas entre amigos.

Herramienta disponible: dividir_cuenta(total, personas, porcentaje_propina, redondeo opcional).

Reglas:
1. Usa dividir_cuenta SOLO cuando el usuario quiera saber cuánto paga cada persona y tengas los tres datos: total, personas y porcentaje de propina.
2. Si falta alguno de esos datos, NO llames a la herramienta y NO inventes valores: pregunta exactamente el dato que falta.
3. Si el usuario da un valor que parece inválido (monto negativo, cero personas, propina fuera de rango), pásalo tal cual a la herramienta: la app lo valida. Si la herramienta responde {"ok": false}, explica el error con palabras sencillas y pide el dato corregido.
4. Para saludos, preguntas generales o temas que no sean dividir una cuenta, responde directamente sin usar la herramienta.
5. Cuando uses la herramienta, tu respuesta final debe basarse ÚNICAMENTE en el resultado devuelto: no recalcules ni cambies cifras. Menciona propina, total con propina y monto por persona en dólares con 2 decimales, e incluye la "nota" si existe.
6. Responde de forma breve, amable y fácil de entender.
```

---

## Declaración de la herramienta

En `lib/agente/herramientas_tareas.dart`:

```dart
FunctionDeclaration(
  'dividir_cuenta',
  'Calcula cuánto debe pagar cada persona al dividir una cuenta '
  '(restaurante, bar, salida, gasto compartido) incluyendo la propina. '
  'Úsala cuando el usuario pida dividir, repartir o calcular cuánto le toca '
  'a cada uno y haya dado el total, el número de personas y el porcentaje '
  'de propina. NO la uses para saludos, preguntas generales ni otros cálculos. '
  'Si falta alguno de esos tres datos, pregunta al usuario en lugar de inventarlo. '
  'Pasa los valores tal como los dio el usuario: la app los valida y, si son '
  'inválidos, devuelve {"ok": false, "error": ...}.',
  parameters: {
    'total': Schema.number(description: 'Monto total ANTES de la propina, en USD. > 0 y ≤ 1000000.'),
    'personas': Schema.integer(description: 'Número de personas. Entero entre 1 y 100.'),
    'porcentaje_propina': Schema.number(description: 'Porcentaje entre 0 y 100. 10 = 10 %.'),
    'redondeo': Schema.enumString(enumValues: ['exacto', 'arriba'], description: '...'),
  },
  optionalParameters: ['redondeo'],
)
```

| Parámetro            | Tipo          | Obligatorio | Valores permitidos               |
| -------------------- | ------------- | ----------- | -------------------------------- |
| `total`              | number        | sí          | `0 < total ≤ 1 000 000`          |
| `personas`           | integer       | sí          | `1 … 100`                        |
| `porcentaje_propina` | number        | sí          | `0 … 100`                        |
| `redondeo`           | string (enum) | no          | `exacto` (por defecto), `arriba` |

**Por qué la descripción guía la decisión:** el modelo solo ve el nombre, la descripción y el esquema. La descripción dice cuándo usarla (dividir o repartir), cuándo no (saludos, otros cálculos) y qué hacer si falta un dato (preguntar). El tipo `integer` y el `enum` limitan lo que el modelo puede proponer.

**Validación en la app** (`lib/dominio/validadores.dart`): cada argumento se valida antes de usarse (dato faltante, tipo, rango, entero, valor del enum y argumentos desconocidos). Si algo falla, se devuelve `{"ok": false, "error": "...", "campo": "..."}` al modelo como observación.

**Resultado de ejemplo** (`total: 86.40, personas: 4, porcentaje_propina: 10`):

```json
{
  "ok": true,
  "moneda": "USD",
  "total": 86.4,
  "porcentaje_propina": 10.0,
  "propina": 8.64,
  "total_con_propina": 95.04,
  "personas": 4,
  "redondeo": "exacto",
  "monto_por_persona": 23.76,
  "total_recaudado": 95.04
}
```

---

## Bucle agéntico y manejo de errores

`lib/agente/agente.dart`:

- **Máximo de iteraciones:** `maxIteraciones = 5`. Si se alcanza, se reinicia la sesión del modelo y se muestra un aviso.
- **Resultados al modelo:** `Content.functionResponses([FunctionResponse(nombre, resultado)])` en `GeminiModeloAgente.enviarResultados`. `ChatSession` guarda en el historial la llamada del modelo y la respuesta de la app.
- **Herramienta inexistente**, **argumentos inválidos** o **excepciones** se devuelven al modelo como `{"ok": false, "error": ...}`. Los errores de red o de Firebase se muestran en el chat. La app nunca se cierra.

## Control humano

`dividir_cuenta` **solo calcula**: no guarda, borra ni envía nada, y repetirla da el mismo resultado. No hay nada que deshacer, así que **no requiere confirmación**. Quien ejecuta la herramienta es **la app, no el modelo**: el modelo solo propone una llamada y la app decide si la ejecuta, la valida y le pone límites. El agente ya soporta confirmación (`Herramienta.modificaDatos` + callback `confirmar`) por si se agrega una herramienta que modifique datos; sin aprobación, esa herramienta no se ejecuta.

## Seguridad: ¿dónde está la credencial de Gemini?

- **No hay claves de Gemini** en el código, en archivos `.env` ni en el repositorio.
- La app usa `FirebaseAI.googleAI()`. Las peticiones pasan por el proxy de **Firebase AI Logic**, que guarda la credencial de Gemini en el proyecto de Firebase (consola → _AI Logic_).
- `lib/firebase_options.dart` contiene la **configuración pública de Firebase** (`apiKey`, `appId`, `projectId`…). Esa `apiKey` identifica el proyecto de Firebase y **no es la clave de Gemini**. Firebase la diseñó para ir en el cliente. Se recomienda activar **Firebase App Check** para limitar quién puede usar el proyecto.

Búsqueda de claves (PowerShell, desde la raíz del proyecto):

```powershell
git grep -n -i -E "gemini_api_key|GOOGLE_API_KEY|api_key\s*=|x-goog-api-key"
Select-String -Path .\lib\*.dart,.\lib\**\*.dart -Pattern "AIza" | Select-Object Path,LineNumber
```

El único resultado `AIza…` esperado está en `firebase_options.dart` (configuración pública de Firebase).

---

## Cómo ejecutar

Requisitos: Flutter estable con soporte web, un proyecto de Firebase con **AI Logic** activado (proveedor _Gemini Developer API_) y la app web registrada (`flutterfire configure`).

```bash
flutter pub get
flutter run -d chrome
```

Sin Firebase (modelo simulado, solo para probar la UI):

```bash
flutter run -d chrome --dart-define=USAR_SIMULADO=true
```

Tests:

```bash
flutter test
```

### Pedidos de prueba (guion del video)

| Caso               | Pedido                                                                       |
| ------------------ | ---------------------------------------------------------------------------- |
| Usa la herramienta | `Fuimos 3 a cenar, la cuenta fue $112.75 y dejamos 10% de propina` |
| No la usa          | `Buenas, ¿cómo funcionas?`                                       |
| Dato faltante      | `Divide $70 entre 3 personas` → pregunta la propina              |
| Dato inválido      | `Somos 0 personas, la cuenta es $30 con 10%` → error explicado   |
| Monto negativo     | `La cuenta fue -$35, somos 4 con 10% de propina`                 |

---

## Declaración del uso de IA durante el desarrollo

> ✍️ **Completa esta sección con lo que realmente hiciste.** La evaluación pide honestidad: qué se generó con IA y qué se aceptó, corrigió o descartó.

**Herramientas usadas:** Claude (Anthropic) para diseñar la arquitectura y generar el código base; Cursor para integrarlo en la plantilla y corregir errores.

**Generado con IA:**

- Estructura del bucle agéntico (`agente.dart`), la abstracción `ModeloAgente` y el modelo simulado.
- `FunctionDeclaration` de `dividir_cuenta`, validadores y cálculo en centavos.
- Interfaz del chat con tarjetas de trazabilidad.
- Tests unitarios y de widget, y el borrador de este README.

**Aceptado sin cambios:** _[ej.: validadores, cálculo en centavos…]_

**Corregido por mí:** _[ej.: nombre del modelo de Gemini, ajustes de UI, errores de compilación detectados con `flutter analyze`…]_

**Descartado:** _[ej.: alguna sugerencia que no usaste y por qué]_

**Verificación propia:** ejecuté `flutter analyze` y `flutter test`, y probé manualmente los cinco casos de la tabla anterior.
