# Tutoriales guiados

Infraestructura compartida para explicar una vista con [`tutorial_coach_mark`](https://pub.dev/packages/tutorial_coach_mark). La apertura es **manual**: no se muestra sola, no guarda “ya visto” y no hay pantalla de catálogo. Cada vista define su tutorial y lo lanza desde un botón o un menú.

> **Regla de oro:** las definiciones viven en `lib/src/tools/tutorials/<vista>/`. No se crean tutoriales dentro de los módulos ni se duplican estilos.

---

## 1. Estructura

```text
lib/src/tools/tutorials/
├── tutorials.dart                        # barrel: índice de exports
├── core/
│   ├── app_tutorial.dart                 # contrato común
│   ├── tutorial_launcher.dart            # show() manual + estilo global
│   ├── tutorial_target_builder.dart      # helper para crear TargetFocus
│   └── widgets/
│       ├── tutorial_content_card.dart    # tarjeta de texto reutilizable
│       └── tutorial_help_button.dart     # botón "Ver tutorial"
└── <vista>/                              # se crea al agregar cada vista
    ├── <vista>_tutorial.dart
    └── <vista>_tutorial_keys.dart
```

`tutorials.dart` es el índice: cada tutorial nuevo se exporta ahí. No se crean carpetas vacías; la primera vista que use el sistema crea su subcarpeta.

El primer tutorial implementado es `home/`: recorre la sucursal activa, la búsqueda rápida, la cuenta del usuario y los diez módulos raíz disponibles según la sucursal y los permisos. Sirve como referencia para las demás vistas.

---

## 2. Contrato

```dart
abstract interface class AppTutorial {
  String get id;       // snake_case: 'home', 'product_list'
  String get title;    // texto para la etiqueta semántica
  List<TargetFocus> buildTargets(BuildContext context);
}
```

Cada tutorial de vista implementa este contrato. No hay versiones ni almacenamiento porque la apertura es manual.

---

## 3. Reglas

1. Las `GlobalKey` se crean en el `State` de la vista, **nunca** como `static final`. Así se evita un conflicto si la misma ruta se abre dos veces.
2. Un tutorial por vista, no por plataforma. Los objetivos se filtran solos según las llaves montadas.
3. Usa `buildTutorialTarget` para los pasos estándar; devuelve `null` si el objetivo no está montado.
4. Los textos deben ser cortos (1–2 oraciones) y el tutorial no debería superar 5–6 pasos.
5. Si el objetivo está dentro de un scroll, la vista debe estar en su estado inicial o con el objetivo visible al lanzar el tutorial. `tutorial_coach_mark` omite objetivos que no puede localizar.
6. Si el objetivo está cerca del borde inferior, usa `ContentAlign.top` para que el contenido no choque con el botón “Saltar”.
7. No hay persistencia ni auto-show. Si se agrega después, va en `core/`, sin tocar las definiciones de cada vista.

---

## 4. Cómo agregar una vista

Ejemplo con una vista ficticia `product_list`; reemplaza los nombres por los de tu pantalla.

### 4.1 Llaves

```dart
// lib/src/tools/tutorials/product_list/product_list_tutorial_keys.dart
import 'package:material_ui/material_ui.dart';

class ProductListTutorialKeys {
  final searchKey = GlobalKey();
  final createButtonKey = GlobalKey();
}
```

### 4.2 Tutorial

```dart
// lib/src/tools/tutorials/product_list/product_list_tutorial.dart
import 'package:material_ui/material_ui.dart';
import 'package:tutorial_coach_mark/tutorial_coach_mark.dart';

import '../core/app_tutorial.dart';
import '../core/tutorial_target_builder.dart';
import 'product_list_tutorial_keys.dart';

class ProductListTutorial implements AppTutorial {
  ProductListTutorial(this.keys);

  final ProductListTutorialKeys keys;

  @override
  String get id => 'product_list';

  @override
  String get title => 'Catálogo de productos';

  @override
  List<TargetFocus> buildTargets(BuildContext context) {
    return [
      buildTutorialTarget(
        key: keys.searchKey,
        title: 'Busca productos',
        description: 'Filtra por nombre, código o categoría.',
        align: ContentAlign.bottom,
      ),
      buildTutorialTarget(
        key: keys.createButtonKey,
        title: 'Crea un producto',
        description: 'Registra un producto nuevo con su precio inicial.',
        align: ContentAlign.top,
      ),
    ].whereType<TargetFocus>().toList();
  }
}
```

> `buildTutorialTarget` devuelve `TargetFocus?`. Usa `.whereType<TargetFocus>()` para descartar los pasos cuyos widgets no estén montados.

### 4.3 Vista

```dart
class _ProductListScreenState extends State<ProductListScreen> {
  late final _tutorialKeys = ProductListTutorialKeys();
  late final _tutorial = ProductListTutorial(_tutorialKeys);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        actions: [
          TutorialHelpButton(tutorial: _tutorial),
        ],
      ),
      body: Column(
        children: [
          TextField(key: _tutorialKeys.searchKey),
          ElevatedButton(
            key: _tutorialKeys.createButtonKey,
            onPressed: _openCreateDialog,
            child: const Text('Crear producto'),
          ),
        ],
      ),
    );
  }
}
```

Si el tutorial se lanza desde un drawer o un menú, cierra primero el overlay y usa un contexto que siga montado (por ejemplo, el de la pantalla). El drawer recibe un callback:

```dart
// En la pantalla:
MiDrawer(
  onShowTutorial: () => TutorialLauncher.show(context, _tutorial),
);

// En el drawer:
onTap: () {
  Navigator.of(context).pop();
  onShowTutorial();
},
```

### 4.4 Exportar

```dart
// tutorials.dart
export 'product_list/product_list_tutorial.dart';
export 'product_list/product_list_tutorial_keys.dart';
```

### 4.5 Objetivos dentro de listas

Cuando el tutorial recorre tarjetas o ítems de una lista, el objetivo puede quedar fuera de pantalla. Usa `beforeFocus` para desplazarlo antes de enfocarlo:

```dart
TutorialHelpButton(
  tutorial: _tutorial,
  beforeFocus: scrollTutorialTargetIntoView,
)
```

`scrollTutorialTargetIntoView` busca el primer scrollable ancestro que realmente pueda moverse; funciona también con grillas `shrinkWrap`. Si solo algunos pasos necesitan scroll, envuelve la llamada en una función propia:

```dart
Future<void> _beforeFocus(TargetFocus target) async {
  if (target.keyTarget == _tutorialKeys.headerKey) return;
  await scrollTutorialTargetIntoView(target);
}
```

> Para que las llaves de ítems fuera de pantalla existan, la lista debe construirlos. En listas cortas puedes ampliar el caché con `scrollCacheExtent: const ScrollCacheExtent.pixels(5000)`. Evita tutoriales sobre listas lazy infinitas.

---

## 5. Estilo y comportamiento

`TutorialLauncher.show` aplica:

- Sombra `ColourPalette.primary`, opacidad `0.88`.
- Botón “Saltar” visible también en el último paso.
- `useSafeArea: true`.
- `disableBackButton: true` para que el botón atrás de Android no saque de la pantalla mientras el tutorial está abierto.
- Etiqueta semántica `Tutorial: <title>`.

`TutorialContentCard` muestra título, descripción e icono opcional con ancho máximo de 340 px. Usa estilos explícitos porque `tutorial_coach_mark` renderiza con Material legacy y no comparte el tema de `material_ui`.

Paleta actual: “Saltar” en `Colors.amber.shade200`; título `#F8FAFC`; descripción `#E2E8F0`; hint `#CBD5E1`; icono ámbar 200.

Los pasos estándar usan `enableOverlayTab: true` y muestran el hint “Toca para avanzar”: tocar fuera del objetivo también avanza. La tarjeta de contenido envuelve su texto en `IgnorePointer` para que el tap llegue al overlay.

El lanzador:

- Filtra los pasos cuyas `GlobalKey` no estén montadas.
- Devuelve `null` si no queda ningún paso disponible.
- Evita overlays duplicados si se pulsa dos veces el botón.
- Devuelve el `TutorialCoachMark` para controlarlo programáticamente (`next()`, `finish()`, etc.).

---

## 6. Verificación

- `flutter analyze --no-pub`
- `flutter test --no-pub test/tutorial_infrastructure_test.dart`
- Prueba manual: abrir la vista, pulsar el botón de ayuda y recorrer el tutorial en móvil y escritorio.

El test de infraestructura monta una pantalla mínima con `material_ui`, abre el tutorial, verifica el contenido y lo cierra con “Saltar”.

---

## 7. `main` vs `lite`

Es código compartido de UI. Entra por `main` y se sincroniza a `lite` con `git merge main` cuando corresponda. Las llaves y textos de una vista exclusiva de una edición se mantienen en su propia rama.
