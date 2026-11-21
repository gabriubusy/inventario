# Inventario

App Flutter (escritorio Windows) para gestionar inventario. Formato numérico venezolano (`1.234,5`).

## Comandos

El SDK está en `D:\src\flutter` (no está en el PATH).

```powershell
D:\src\flutter\bin\flutter analyze      # debe quedar sin avisos
D:\src\flutter\bin\flutter test
D:\src\flutter\bin\dart format lib test
D:\src\flutter\bin\flutter run -d windows
```

Antes de dar algo por terminado: `analyze` limpio, `test` en verde y código formateado.

## Arquitectura

Organización por funcionalidad (feature-first) con capas. Las dependencias solo apuntan hacia dentro: `presentation → application → domain ← data`.

```
lib/
  main.dart              # solo arranque y wiring de dependencias
  app/                   # MaterialApp, tema, rutas
  core/                  # utilidades puras compartidas (numeros, unidad, errores)
  features/
    <feature>/
      domain/            # entidades, value objects, contratos de repositorio. Dart puro, sin Flutter
      data/              # implementaciones de repositorios, DTOs, fuentes de datos
      application/       # casos de uso / controladores de estado
      presentation/      # pantallas y widgets
test/                    # misma estructura que lib/
```

- `domain/` no importa `package:flutter` ni nada de `data/`.
- Los widgets no hablan con la base de datos ni con APIs: pasan por `application/`.
- `core/` solo contiene código sin estado y sin dependencias de features.

## Principios

**SOLID**
- Una responsabilidad por clase y por archivo. Si un widget o clase pasa de ~200 líneas, partirlo.
- Abierto/cerrado: añadir comportamiento con nuevos tipos (enums con datos, `sealed class`) en vez de `if`/`switch` repartidos.
- Inversión de dependencias: `application/` depende de contratos abstractos de `domain/`, nunca de implementaciones concretas. Las dependencias se inyectan por constructor.
- Interfaces pequeñas: un repositorio por agregado, sin métodos que el consumidor no use.

**Modelo de datos**
- Cantidades y dinero siempre como `int` escalado (ver `core/numeros.dart` y `UnidadBase.fraccionesPorUnidad`). Nunca `double` para stock ni precios.
- Entidades inmutables: campos `final`, constructores `const` cuando se pueda, `copyWith` para cambios.
- Igualdad por valor en entidades y value objects (`==`/`hashCode` o `Equatable`).
- Estados y resultados con `sealed class` + `switch` exhaustivo; sin `default` que oculte casos nuevos.
- Validar en los bordes (formularios, parseo de datos externos); el dominio recibe datos ya válidos.

**Errores**
- Errores esperados (validación, no encontrado, stock insuficiente) se devuelven como tipos del dominio, no como excepciones genéricas.
- Nunca `catch (e) {}` vacío. Capturar tipos concretos.
- Solo se lanzan `Exception`/`Error` propios, nunca strings.

**Widgets**
- Preferir `StatelessWidget`; `StatefulWidget` solo para estado efímero de UI (animaciones, `TextEditingController`).
- Extraer widgets en clases, no en métodos `_buildX()`, para que Flutter pueda reconstruir solo lo necesario.
- `const` en todo lo que lo admita.
- Liberar en `dispose()` todo controller, `FocusNode`, `StreamSubscription`.
- Tras un `await`, comprobar `context.mounted` antes de usar `context`.
- Colores, tipografía y espaciado desde `Theme.of(context)`; nada de colores o tamaños sueltos repetidos.
- `build()` sin efectos secundarios ni trabajo pesado.

**Async**
- Todo `Future` se espera o se marca con `unawaited(...)` a propósito.
- Las operaciones de E/S van en `data/`, nunca en `build()`.

## Convenciones

- Identificadores del dominio en español (`producto`, `existencia`, `UnidadBase`), como el código actual.
- Comentarios en inglés, cortos (máx. 2 líneas) y solo cuando aportan el porqué.
- Imports `package:inventario/...`, nunca relativos.
- Archivos en `snake_case.dart`; una clase pública principal por archivo.

## Tests

- Toda lógica de `core/` y `domain/` lleva test unitario.
- Casos de uso con repositorios falsos (implementaciones en memoria del contrato), no mocks de la base de datos real.
- Widgets críticos (formularios de entrada de stock) con `testWidgets`.
- Un test por comportamiento, con nombre que describe el comportamiento.

## Decisiones tomadas

- Un solo usuario: el login pide solo un PIN de 4 dígitos (`Pin`), con teclado en pantalla y teclado físico. Sin nombre de usuario, perfiles ni roles. Diseño elegido: opción C del lienzo "Login Inventario" en Claude Design.
- Rapidez ante todo: pocos pasos por proceso, atajos de teclado visibles en la propia UI como texto suave junto a la acción (`TeclaAtajo`), nunca en recuadros tipo tecla y deshacer en vez de diálogos de confirmación. En los grupos de opciones (tarjetas, chips o botones para elegir uno), cada opción lleva solo su nombre o sus datos (stock, precio), sin atajo ni explicación fija: atajos y explicaciones van en un tooltip "?" sobre el nombre del campo (`ConEtiqueta(ayuda:)`), no uno por opción. Los filtros sin nombre llevan el tooltip sobre el grupo. Los botones de acción siguen con su atajo al lado.
- Inicio: opción B del lienzo "Dashboard Inventario" (acciones de mostrador). F1 salida, F2 entrada, F3 merma, F4 productos, Ctrl+K buscar (en Productos), Ctrl+L bloquear, Ctrl+N nuevo producto.
- Crear producto: ventana rápida (diseño "Crear producto · B con piezas, kilos y marcas" del lienzo "Módulos Inventario"). Enter recorre los campos y crea en el último; Alt+1–4 categoría, Alt+Q/W/E/R forma de conteo, Ctrl+M otra marca, Ctrl+Enter crea y deja la ventana lista para otro. Nombre único sin distinguir mayúsculas ni tildes (`NombreRepetido`).
- Modelo de stock: cada `Producto` tiene una `FormaConteo` (piezas y kilos, por kilo, por litro, por unidad) y una lista de `LoteMarca` (marca, proveedor, piezas enteras, pieza abierta, cantidad escalada). El mínimo y el stock bajo van sobre el total: piezas (enteras + abiertas) o cantidad. Marca + proveedor identifican cada lote.
- Salidas (F1 desde el inicio): opción A del lienzo "Salidas Inventario" (un producto por salida), elegida por velocidad. Pieza entera = se pesa y se descuenta 1 pieza + su peso real; por kilo = abre una pieza si no hay abierta (`vender`). La marca viene sugerida (pieza abierta o la de más stock, `loteSugerido`), "cómo se vende" recuerda la última vez por producto (Alt+P / Alt+K), el foco va directo a la cantidad y Enter registra; nunca se vende más de lo que hay. Importe = precio de la marca × cantidad, en $ y Bs. Marca sin precio = se registra sin importe. "Deshacer" en el aviso; Ctrl+Z en el inicio deshace el último movimiento, sea entrada o salida. Sin historial de ventas todavía.
- Proveedores (F5 desde el inicio): opción A del lienzo "Proveedores Inventario" (lista + ficha). Esc vuelve, ↑/↓ elige, Ctrl+K busca por nombre o marca, Ctrl+N nuevo, Ctrl+E editar. Solo se guardan nombre (único), RIF, teléfono, contacto y notas; marcas y productos se derivan de los `LoteMarca` cuyo `proveedor` coincide por nombre (`suministrosDe`). Renombrar un proveedor renombra sus lotes (`renombrarProveedor`).
- Entradas (F2 desde el inicio, o desde la ficha de un proveedor con su marca ya elegida): opción A del lienzo "Entradas Inventario" (un producto por entrada). Se busca el producto, Alt+1… elige marca u "Otra marca", piezas + peso o cantidad (> 0), nota opcional; vista previa "quedará: antes → después". La entrada se suma al `LoteMarca` de igual marca + proveedor o crea uno nuevo (`sumarEntrada`). Ctrl+Enter registra y deja la ventana lista. "Deshacer" en el aviso y Ctrl+Z en el inicio (fuera de campos de texto) devuelven el producto a como estaba, solo si no cambió después. Sin precio de compra ni historial de movimientos todavía.
- Productos (F4 desde el inicio): lista a todo el ancho (basada en la opción A de la fila "Productos (F4) · con marcas y foto" del lienzo "Módulos Inventario"). Crear y editar son ventanas modales, no un panel fijo (lo pidió el usuario): la misma ventana que "Nuevo producto" (`mostrarDialogoNuevoProducto` / `mostrarDialogoEditarProducto`, ambas con `FormularioProducto`: vacío crea, con `producto` edita). Clic en un producto o ↑/↓ + Enter abre su ventana; la lista absorbe ↑/↓/Enter para que Flutter no mueva el foco a otros botones. Al editar, las existencias se ven pero no se escriben (cambian con entradas, salidas y mermas) y la forma de conteo se bloquea si hay existencias. Esc limpia la búsqueda y luego vuelve; Ctrl+S guarda, cierra la ventana con "Deshacer" en el aviso (no Ctrl+Z, que es deshacer al escribir); Ctrl+T tasa; Alt+F foto.
- Precios: cada `LoteMarca` tiene su `precio` en céntimos de dólar por kg, l o und (marcas y proveedores distintos venden a precios distintos). Los bolívares nunca se guardan: se calculan con la tasa del día (`ControladorTasa`, guardada con `shared_preferences`); sin tasa de hoy se usa la última y se avisa.
- Tasa del dólar: oficial BCV desde DolarApi (`https://ve.dolarapi.com/v1/dolares/oficial`, `FuenteTasaDolarApi`). Al arrancar, si no hay tasa de hoy, se consulta una vez y se guarda sola con `origen: bcv`; nunca se consulta en cada operación. Sin internet o con la API caída queda la última y el aviso pide escribirla a mano (Ctrl+T, `origen: manual`); una tasa escrita a mano gana a la que llegue después. Se ve siempre en la cabecera del inicio (en el centro, con menú y nombre a la izquierda y Caja/Gasto a la derecha) y de Productos. Junto a ella, "Calculadora" (Ctrl+R, `DialogoCalculadoraTasa`): dólares ⇄ bolívares a la tasa actual, escribiendo en cualquiera de los dos campos; no guarda nada.
- Inicio actualizado: opción C del lienzo "Inicio con movimientos". Botones F1–F4 bajos; cuatro cifras del día (vendido hoy en $ y Bs, kilos vendidos, más vendido, cuántos hay que reponer); "Últimas ventas" de hoy y "Hay que reponer" (agotados y bajos con su proveedor, `porReponer`). Sin tarjetas de existencias (lo pidió el usuario): el stock se ve en Productos (F4, y Ctrl+K desde el inicio abre ahí la búsqueda) y arriba un aviso `AvisoStock` ("No tienes X · tienes poco Y", con "Hacer pedido F2") mientras algo esté agotado o bajo. La cabecera muestra siempre texto + atajo (sin iconos) y se encoge si no cabe. Ventas y entradas se anotan en el historial `ControladorMovimientos` (feature `movimientos`) y deshacer las quita; en memoria hasta decidir persistencia.
- Fase 4 (opción B del lienzo "Fase 4 Inventario"): F11 "Caja" (`PantallaCaja`): sin caja abierta pide el fondo (efectivo $ y Bs); abierta muestra "Debería haber ahora" por `MedioPago` y el total en $ a la tasa de hoy, y todos los movimientos de dinero desde la apertura (`movimientosDeCaja`: ventas con su vuelto, anulaciones y devoluciones, compras de contado, abonos a proveedores, gastos e ingresos). El vuelto y lo devuelto salen del efectivo $ si la venta recibió dólares en efectivo, si no del efectivo Bs a la tasa de la venta; las devoluciones de cliente salen de su `medioReembolso` (las antiguas, sin él, de efectivo $). Ctrl+S cierra: por cada forma de pago viene lo esperado y se corrige lo contado ("Cuadra" / "Faltan" / "Sobran"), con nota. Ctrl+G "Gasto o ingreso" (`DialogoGasto`, desde el inicio y la caja): Alt+Q gasto / Alt+W ingreso, categoría (`CategoriaGasto`, Alt+A…), forma de pago Alt+1–6, monto en la moneda de esa forma; "Deshacer" en el aviso. F12 "Reportes" (`PantallaReportes`): ventas, ganancia (ventas − costo − gastos), más vendidos, inventario valorizado (al costo y a precio), cuentas por pagar y gastos (Alt+1–6), periodo Alt+P; Ctrl+P imprime/guarda PDF (`printing`) y Ctrl+E guarda un Excel `.xlsx` (`ExportadorArchivos`, `xlsxDeReporte`): se arma a mano con `archive` porque el paquete `excel` choca con `pdf` (piden versiones distintas de `xml`); las columnas numéricas van como números (`numeroDeCelda`) y el resto como texto. Cada reporte es un `Reporte` genérico (cifras + tabla ya formateada) que sirve igual a pantalla, PDF y CSV. Tablas Drift `Cajas` y `Gastos` (schemaVersion 4).
- Fase 3 (opción A del lienzo "Fase 3 Inventario"): F2 es "Pedido a proveedor" (`DialogoCompra`; F1 en el inicio se llama "Vender": el usuario encontró confusos "Registrar salida" y "Registrar compra"): proveedor, n° de factura opcional y varias líneas (producto, marca del proveedor o una nueva, piezas, peso o cantidad y costo por kg/l/und, que viene con el último costo de esa marca); Enter en el costo añade la línea, Alt+1… marca. Contado (Alt+Q, con `MedioPago` Alt+A–G) o crédito (Alt+W, "vence en N días", 15 por defecto); Ctrl+S guarda la compra con la tasa del día y la deja pendiente de recibir (el stock ya no sube aquí: ver "Pedidos y recepción"); "Deshacer" en el aviso. F10 "Cuentas por pagar" (`PantallaCuentas`): facturas a crédito con total, abonado, debe y vencimiento (rojo vencidas, ámbar las que vencen en 7 días); Alt+A por pagar, Alt+T pagadas, ↑/↓, Alt+P paga o abona (`DialogoPago`): Alt+1–5 forma de pago (la moneda sale de la forma: efectivo $ y Zelle en dólares; efectivo Bs, transferencia y pago móvil en bolívares a la tasa de hoy, guardada en el pago), Alt+T pagar todo. La ficha del proveedor (F5) muestra cuánto se le debe; renombrar un proveedor renombra sus compras. Tablas Drift `Compras`, `LineasCompra`, `Pagos` (schemaVersion 2). El viejo `DialogoEntrada` ya no se abre desde ningún sitio.
- Fase 2 (opción B del lienzo "Fase 2 Inventario": cada cosa donde nace). F3 merma o robo (`DialogoAjuste`, Alt+Q merma / Alt+W robo, Alt+A–F motivo, Alt+1… marca, nunca más de lo que hay, "Deshacer" en el aviso). F9 conteo físico de varios productos a la vez (`PantallaConteo`): se escribe lo contado por marca, vacío = no cambia, Ctrl+S guarda todas las diferencias (`conteoFalta`/`conteoSobra`) y se pueden deshacer juntas. Devolución de cliente desde F7 "Ventas" (opción A del lienzo "Devoluciones Inventario": cualquier día con Alt+←/→ u Hoy/Ayer, Ctrl+K filtra por producto, ventas agrupadas por ticket con cómo se pagó; anular con Supr solo hoy), Alt+D: parcial o total, vuelve al stock o va a merma (Alt+Q/W), devuelve la parte proporcional del importe y se resta del vendido del día; "Cómo se le devuelve el dinero" (Alt+1–6 con el número de su `MedioPago`, sin punto de venta; viene elegido como pagó, `medioSugerido`) se guarda en `Movimiento.medioReembolso` (schemaVersion 5) y el monto en Bs usa la tasa de esa venta (`Movimiento.tasa` de la devolución). Una venta con devolución ya no se puede anular entera ni deshacer. Lo devuelto de una pieza sin la pieza entera queda como pieza abierta. Devolución a proveedor: opción B del lienzo "Devolución a proveedor Inventario". Ventana "Devolver a proveedor" (`DialogoDevolucionProveedor`, Ctrl+D desde el inicio y la ficha del proveedor; desde F6 con Ctrl+D sobre una incidencia abierta viene llena y la deja "Se devolvió"): proveedor, por qué (`MotivoDevolucion`, Alt+Z–V), varias líneas con `EditorLineaCompra` sin "Otra marca" (valor = costo × cantidad), y cómo compensa (`Compensacion`): Alt+Q descuenta de una factura a crédito (la más vieja con deuda, Alt+T otra; nunca más de lo que debe) y baja `CuentaPorPagar.devuelto`; Alt+W devuelve dinero (Alt+A–G forma, en Bs a la tasa de hoy) que entra a la caja; Alt+E repone (pendiente hasta Alt+R en la lista). Saca del stock con `sacarDeLote` (salvo que la incidencia ya lo sacó) y anota `TipoMovimiento.devolucionProveedor` en el kardex, todo en una transacción; "Deshacer" en el aviso. Lista en F6 con Alt+D (`PantallaDevolucionesProveedor`). F10 muestra "Devuelto −$" junto a lo abonado. Tablas Drift `DevolucionesProveedor` y `LineasDevolucion` (schemaVersion 6). F8 kardex (`PantallaKardex`, desde el inicio con búsqueda o desde F4 sobre el producto elegido): resumen del periodo, filtros Alt+1–4 (todo/ventas/entradas/pérdidas), Alt+P periodo y marca; el saldo se calcula hacia atrás desde el stock actual (`lineasKardex`), sin guardarlo en cada movimiento. `TipoMovimiento` lleva `signo` y `grupo`; `Movimiento` lleva `nota` y `origenId` (venta de una devolución).
- Incidencias con proveedores (lienzo "Incidencias Inventario", A y B juntas): ventana "Registrar incidencia" con Ctrl+I desde el inicio y desde la ficha del proveedor (con él ya puesto), y Ctrl+N en la pantalla F6. Proveedor → producto+marca de lo que trae (Alt+1…) → qué pasó (`TipoIncidencia`, Alt+Q–T) → piezas/peso → "Sacar del inventario" (Alt+S; marcada salvo "Faltó peso o piezas", descuenta del `LoteMarca` con `sacarDeLote`) → nota; Ctrl+S registra, "Deshacer" en el aviso. Queda abierta hasta marcar cómo respondió el proveedor (`RespuestaProveedor`: repuso, descuento, se devolvió, sin respuesta); sin dinero. La ficha F5 muestra sus incidencias y la lista cuántas abiertas; F6 lista todas con filtro Abiertas/Todas (Alt+A/Alt+T), ↑/↓ y Alt+1–4 responde; en rojo las abiertas de más de 7 días. Fecha siempre la de hoy. Renombrar un proveedor renombra sus incidencias (`alRenombrar`).
- Cada módulo nuevo se diseña primero en Claude Design y se programa solo tras elegirlo.
- Estilos: tema Material 3 en `lib/app/tema.dart`, solo modo claro, acento vinotinto (`#8F1D2C`), segundo color gris (`#6B6B72`; opción C de la muestra de paleta) y bordes finos en vez de sombras. Espaciado con la extensión `Espaciado` (`context.espaciado`: 4, 8, 12, 16, 24, 32). Sin Tailwind ni paquetes de estilos.
- Logo: opción A4 del lienzo "Logo Inventario" (tres cajas en tonos de granate sobre un cuadrado granate redondeado). La forma vive en `core/marca.dart` (`Marca`) y se dibuja, no es imagen: `LogoInventario` en pantalla (PIN y cabecera del inicio) y `logoPdf` en los PDF. Los iconos (Windows `app_icon.ico`, web, asistente del instalador) se generan con `python tool/generar_iconos.py .`; si cambia `Marca`, actualizar también el script y regenerarlos.
- Estado (provisional): `ChangeNotifier` en `application/` con estados `sealed`, inyectado por constructor. Revisar si crece la app.
- Fotos de producto: archivos JPEG en la carpeta de la app (`AlmacenImagenesArchivos`, `imagenes/` dentro de `getApplicationSupportDirectory()`), nunca base64 ni dentro de la base de datos. Se guardan reducidas a 800 px y con miniatura de 200 px (`TamanoImagen`); el producto solo guarda el id. Se crean con `crearAlmacenImagenesLocal()` (import condicional: en web van en memoria), nunca importando `AlmacenImagenesArchivos` directamente. Una foto subida y no guardada se borra al cerrar el formulario; la sustituida se borra cuando ya no se puede deshacer (`GestorFotos.soltarSustituida`).
- La sesión abierta se guarda con `shared_preferences` (`AlmacenSesionPreferencias`) y se restaura en `main()` antes del primer frame; dura hasta pulsar Bloquear (Ctrl+L). En tests se usa `AlmacenSesionEnMemoria`.
- Fase 1 (lienzo "Fase 1 Inventario", aprobado). Sin historial de tasas.
  - Cambiar PIN: enlace junto a Bloquear (Ctrl+Shift+L), tres pasos (actual, nuevo, repetir). Se guarda solo la huella PBKDF2-SHA256 con sal (`HuellaPin`, `RepositorioAutenticacionPreferencias`); sin huella guardada vale el PIN de la cuenta de desarrollo.
  - Presentaciones (`Presentacion`: nombre, factor, precio fijo igual para todas las marcas, código de barras único entre productos, una predeterminada) solo en productos por kilo, litro o unidad; quesos y jamones siguen con piezas. Ctrl+P añade una en el formulario. Si hay presentaciones, el precio de venta es el de la presentación; si no, el de la marca.
  - Stock legible: `textoStock` → "26,5 kg (1 saco + 11,5 kg)" con el paquete más grande que cabe (`desglosarStock`).
  - Salida por presentación: el buscador acepta el código exacto y deja elegida la presentación; Alt+1… presentación y, si las hay, Alt+Q… marca. Cantidad con 3 decimales en paquetes.
  - Anular venta (F7 o "Ver y anular" en Últimas ventas): ventana "Ventas de hoy", ↑/↓ elige, Supr pide confirmación (la única del app, la pidió el usuario; Enter anula, Esc no). Devuelve el stock a su lote y cierra la pieza que la venta abrió (`devolverVenta`); la venta queda tachada como "Anulada" y no cuenta en el resumen del día.
  - Tasa obligatoria: sin tasa de hoy no se vende (`SinTasaDelDia`; F1 abre antes la ventana de tasa) y al entrar al inicio se pide una vez si internet no la trajo (`PedirTasaSiFalta`, `hayQuePedirla`). Cada venta guarda la tasa usada (`Movimiento.tasa`) y su costo (`Movimiento.costo`, `costoDeSalida`).
  - Costo: opcional por marca (`LoteMarca.costo`, $ por kg/l/und, campo "Costo" junto a "Precio"), como el precio.
  - Borrar producto: en su ventana de edición, "Borrar producto" o Alt+Supr (Ctrl+Supr borra palabras al escribir), con confirmación (`confirmar` en `app/dialogo_confirmar.dart`, para acciones delicadas sin deshacer). El historial guarda su propia copia del nombre.
- Persistencia: SQLite con Drift (`app/base_datos/`: `BaseDatos`, `abrirBaseDatos()`). Cada funcionalidad declara sus tablas en su `data/` (`tablas_productos.dart`, `tabla_movimientos.dart`…) y su `Repositorio…Drift`; los `…EnMemoria` quedan para tests. Ids de texto (`nuevoId`), enums guardados por nombre, fechas como texto (`build.yaml`) para conservar hora local y microsegundos. Archivo `inventario.sqlite` en `getApplicationSupportDirectory()`, claves foráneas y WAL. En web usa `web/sqlite3.wasm` y `web/drift_worker.js` (de sqlite3 3.5.2 y drift 2.35.3: actualizarlos si cambian esas versiones). Solo en debug, una base vacía se llena con los datos de ejemplo (`sembrarEjemplos`); la app compilada empieza vacía. Tras cambiar tablas: `dart run build_runner build` y subir `schemaVersion` con su migración. PIN, sesión y tasa siguen en `shared_preferences`.

- Transacciones: lo que cambia stock e historial a la vez (ventas, anular, entradas, mermas, conteo, devoluciones, incidencias, y sus deshacer) va dentro de `Transacciones.enUna` (`core/transacciones.dart`), inyectado por constructor: `TransaccionesDrift` en la app (las llamadas a repositorios dentro se unen a la misma transacción SQLite) y `SinTransaccion` por defecto en tests. Si falla a mitad, nada queda escrito.
- Vender (F1, opción B del lienzo "Venta completa Inventario"): la ventana rápida de siempre con un ticket de varios productos debajo. Enter agrega la línea (`Ticket.agregar`, que comprueba el stock contando las líneas ya puestas), Alt+↑/↓ elige línea, Alt+Supr la quita y Alt+Z la recupera (Supr y Ctrl+Z son de los campos de texto). Esc cierra sin perder el ticket (`ControladorSalidas.ticketEnCurso`). F10 agrega la línea en curso y abre "Cobrar": forma de pago con Alt+1–6 (`MedioPago` en `core/medio_pago.dart`, compartido con compras; recuerda la última), monto vacío = exacto, Ctrl+M añade otro pago (mixto), vuelto en $ y Bs; solo hay vuelto si algún pago es en efectivo (`ResumenCobro`). Al cobrar, en una transacción: la `Venta` (total, tasa, pagos; tablas `ventas` y `pagos_venta`), el stock de cada producto y un `Movimiento` por línea con su `ventaId`. "Deshacer" y Ctrl+Z en el inicio deshacen la venta entera. Anular (F7) sigue siendo por línea. Bajo el buscador, "Más vendidos": hasta 8 botones con los productos vendidos más veces en los últimos 30 días (`masVendidos`), Ctrl+1–8 los elige.

- Fase 5 (lienzo "Fase 5 Inventario", A y A):
  - Configuración (Ctrl+, desde el inicio, `PantallaConfiguracion`): una sola página con datos del negocio (nombre, RIF, dirección, teléfono; tabla Drift `Negocio`, una fila, schemaVersion 7), que salen arriba de los PDF (`DatosNegocio.encabezado`); respaldo; y cambiar PIN. Ctrl+S guarda, Ctrl+B respalda, Esc vuelve.
  - Respaldo (`ControladorRespaldo`, `GestorRespaldosArchivos`): un archivo `.inventario` (zip con copia `VACUUM INTO` de la base + `imagenes/` + `respaldo.json`) en la carpeta elegida, con fecha y hora en el nombre. Carpeta, cada cuántos días recordar (3/7/15/30) y último respaldo van en `shared_preferences` (`AjustesRespaldo`). El inicio avisa si toca (`AvisoRespaldo`: "Respaldar ahora Ctrl+B" o "Mañana"). Restaurar: primero respalda lo de ahora ("antes de restaurar…"), deja el archivo como `restaurar.inventario` y cierra la app; `main()` lo aplica antes de abrir la base (`aplicarRestauracionPendiente`), porque no se puede reemplazar una SQLite abierta. En web no hay respaldo.
  - Listas de precios (`ListaPrecio`: Detal, Mayor, Especial). Detal es el precio de cada marca; Mayor y Especial tienen una regla por producto (`ReglaPrecio`: `MargenSobreCosto` en centésimas de % sobre el costo de la marca, o `PrecioFijo` por kg/l/und), tabla `ReglasPrecio` (schemaVersion 8). Sin regla, o margen sin costo, vale Detal (`precioDeLote`, `precioDePresentacion`, que escala por el tamaño del paquete). En la ventana del producto, sección "Listas de precios" plegada mientras no haya reglas (Alt+L la abre y va a Mayor) con "Queda" por marca. En Vender, Alt+L cambia la lista de todo el ticket y recalcula las líneas (`Ticket.conLista`); la venta guarda su lista (`Venta.lista`, columna `ventas.lista`) y el siguiente ticket vuelve a Detal. Ajuste masivo desde F4 (Ctrl+Shift+A, `DialogoAjustePrecios`, `ControladorAjustePrecios`): sube/baja (Alt+Q/W) un %, lista Alt+1–3, a todos / una categoría / un proveedor (Alt+A/S/D; repetir la tecla pasa a la siguiente), con vista previa; Enter o Ctrl+Enter aplica en una transacción (`ajustarPrecios`: en Mayor/Especial mueve la regla para que el precio final cambie igual) y "Deshacer" en el aviso si nada cambió después.
  - Instalador: `installer/inventario.iss` (Inno Setup, por usuario, sin administrador). Antes hay que compilar con `flutter build windows --release`, que necesita Visual Studio con C++. Los datos quedan en AppData al desinstalar.

- Arreglos del QA (octubre 2026):
  - Ctrl+Z en el inicio solo deshace la venta si sigue siendo el último movimiento del historial (`sonLosUltimos`); tras un pedido, una merma o un conteo ya no la alcanza.
  - El historial guarda el importe que se cobró en el ticket, no el precio del momento de cobrar.
  - Los reportes restan las devoluciones de cliente del periodo. Al volver al stock, la devolución guarda su costo proporcional; si va a merma, no. La última devolución parcial se lleva lo que quede, para no pasarse del vendido.
  - El cobro en Bs se calcula en unidades exactas (céntimos de $ × tasa), con media centésima de Bs de tolerancia por el redondeo del monto exacto.
  - Una anulación cuenta en la caja abierta cuando se anuló (`Movimiento.anuladaEl`, schemaVersion 9).
  - Sin tasa del día no se registra un pedido de contado en Bs (`CompraSinTasa`) ni un gasto en Bs.
  - El ajuste masivo no deja bajar 100 % o más; "por proveedor" solo toca las marcas de ese proveedor y no las presentaciones.
  - Renombrar un proveedor también renombra el historial y va todo en una transacción.
  - Restaurar extrae primero a `restaurando/` y solo entonces reemplaza; si falla, deja los datos y aparta el archivo como `restaurar-fallido.inventario`. Los respaldos llevan segundos en el nombre y nunca se pisan.

- Cantidades en la unidad pequeña: los campos de peso o volumen (vender, pedido, merma, incidencia, devolución, entrada y conteo) aceptan "0,25", "0,25 kg", "250 g" o "250g" (y "500 ml" en litros) con `UnidadBase.leer`; el ejemplo se ve bajo el campo de la venta. Un punto solo es decimal ("0.250" = 250 g, como la balanza). Dentro del campo, el selector "kg | g" (`SelectorUnidadMinima`, fuera del orden de foco) hace que un número sin unidad se lea en gramos; el modo vive en el `ControladorCantidad` y se mantiene al limpiar el campo. Piezas y dinero siguen siendo solo números.

- Nunca piezas sin peso: merma, incidencia y devolución a proveedor no dejan piezas enteras con 0 kg (`dejaPiezasSinPeso` en `sacarDeLote`; el aviso en rojo dice "Quedarían N piezas sin peso"). En Vender, "Pieza entera" avisa en ámbar "Se va 1 pieza entera de X kg. ¿Solo un trozo? Por kilo · Alt+K".

- Mejoras de uso (QA de procesos, octubre 2026):
  - Ctrl+S guarda en todas las ventanas que registran algo; Enter sigue valiendo donde ya valía. Los botones muestran "Ctrl+S".
  - Cada forma de pago tiene el mismo Alt+número en Cobrar, gastos, devoluciones y abonos (`teclasMedioPago[medio.index]`), aunque falte alguna; solo Pedido F2 y Devolución a proveedor usan letras, porque ahí Alt+número elige la marca.
  - Cobrar: un monto escrito que no alcanza se añade como pago parcial con Enter ("Añadir este pago"); "Falta" y el vuelto se ven en $ y Bs (`faltaEnBolivares`).
  - Esc no pierde trabajo: el pedido F2 (`ControladorCompras.borrador`) y el conteo F9 (`ControladorConteo.borrador`) quedan como borrador, igual que el ticket de Vender.
  - Inicio: aviso "La caja de hoy no está abierta" (`AvisoCaja`, `faltaAbrirHoy`); la cabecera deja a la vista Caja y Gasto (si caben) y todo lo demás, con Ctrl+I y Ctrl+D, va al menú lateral (`MenuLateral`, un `Drawer` que se abre desde la izquierda con el botón de hamburguesa al principio de la cabecera). F10 en el inicio vuelve al ticket a medias si lo hay; si no, abre Cuentas.
  - Cerrar caja: lo contado empieza vacío (hay que contarlo) y el cierre tiene "Deshacer" (`deshacerCierre`).
  - F7: Mayús+Supr anula el ticket entero con una sola confirmación; no se ofrece anular una venta con devolución. Las listas siguen la fila elegida con ↑/↓ (`SeguirElegido`).
  - Gasto en efectivo $ por defecto. La tasa trae la última escrita y seleccionada, y un salto de más del 10 % pide un segundo Enter. El ajuste masivo no aplica con Enter en "Cuánto" y su botón dice a cuántos productos aplica.
  - Los avisos con "Deshacer" se cierran solos (`persist: false`). El resumen del día cuenta tickets, no líneas, y resta lo devuelto.

- Procesos difíciles a fáciles (octubre 2026):
  - Incidencia: con más de 6 productos del proveedor aparece "Buscar producto o marca" (Enter elige el primero); "Sacar del inventario" pasa a Alt+X (Alt+S se confundía con Ctrl+S).
  - Pedido F2: cada línea acepta costo por kg/l/und o el "Total" de la línea (calcula el costo); el lápiz de una línea la devuelve al editor para corregirla.
  - Merma F3: primero el producto y la marca, después qué pasó y el motivo; sin nada escrito se ve "Hay X", no un aviso en rojo.
  - Nuevo producto recuerda la categoría y la forma de conteo del último creado (`ultimoCreado`). El campo de existencia se llama "Peso" con piezas y "Hay" si no.
  - Tasa: si el BCV no respondió, el aviso tiene "Reintentar BCV".
  - Pago a proveedor: monto vacío = paga todo.
  - Kardex se llama "Historial del producto" en la UI (F8); el código sigue como `kardex`.
  - Reportes: un producto vendido sin costo muestra "sin costo" y "—" de margen, no 100 %.
  - Login: el 4.º dígito entra solo, sin Enter.
  - F5: Esc limpia primero la búsqueda. Configuración guarda los datos del negocio al salir si cambiaron.
  - F6 y F10 siguen la fila elegida con ↑/↓ (`SeguirElegido`).

- Arreglos del QA (noviembre 2026):
  - El teléfono del proveedor se valida con `telefonoValido` (`core/telefono.dart`): formato venezolano escrito como sea ("0414-000.00.00", "+58 414…", sin el 0); vacío sigue valiendo y la etiqueta dice "(opcional)".
  - `EditorLineaCompra` reparte sus campos en dos filas (marca, piezas y peso arriba; costo, total y Añadir abajo) porque en una sola el peso quedaba tapado por el selector "kg | g", que además ocupa menos.
  - Los PDF llevan margen propio (`_margen` en `ExportadorArchivos`; el diálogo de impresión puede dar un formato sin márgenes) y, al volver, avisan "PDF guardado o impreso" (`ExportadorReportes.pdf` devuelve si se imprimió o se guardó).
  - Borrado el código que ya no se abría: `DialogoEntrada` y `CamposEntrada` (con sus tests), `BuscadorProductos` y `FiltroCategorias`. `ControladorEntradas` sigue ahí porque el inicio lo usa para deshacer con Ctrl+Z, pero ninguna ventana registra ya una entrada suelta: las entradas van por el pedido F2.
  - Foto de producto: nada que pase de `maximoMegasImagen` (25 MB) se abre (`ImagenMuyGrande`, aviso "Esa foto pesa más de 25 MB"); decodificar una de 100 megapíxeles se lleva la app por delante. `procesarImagen` también devuelve nulo ante `FormatException`, `RangeError` o `ArgumentError`, no solo `ImageException`.
  - La huella del PIN va a 100.000 rondas y se calcula en otro isolate (`HuellaPin.crear`/`coincide` ahora son `Future`; las versiones síncronas se llaman `crearAhora`/`coincideAhora`). Cada huella guarda sus rondas, así que las de 20.000 siguen abriendo y se reescriben al entrar (`_ponerAlDia`). Con 10.000 PINs posibles esto solo encarece el ataque: lo que de verdad protege es la espera tras un PIN errado.
  - Auto-bloqueo por inactividad (`BloqueoPorInactividad` sobre el inicio, `ControladorBloqueo`, `AlmacenBloqueoPreferencias`): tras el rato elegido sin tocar teclado ni ratón pide el PIN otra vez. Se elige en Configuración (`SeccionBloqueo`: Nunca · 5 · 15 · 30 min) y viene en "Nunca", porque con una sola persona en el mostrador estorba.
  - PIN con espera progresiva: los dos primeros fallos no cuestan nada y del tercero en adelante `ControladorSesion` no acepta ningún PIN durante 5 s, luego 15 s y luego 30 s (`SesionCerrada.esperaHasta`, `esperaRestante`). El teclado se apaga y el aviso cuenta los segundos. Un PIN de 4 cifras son 10.000 combinaciones: sin esto se probaban a mano en la caja.
  - Restaurar no deja escribir fuera de la carpeta: los nombres del zip se parten por `/` y por `\` y se rechaza cualquiera con parte vacía, `.`, `..` o `:`. El zip propio solo escribe `/`, pero otra herramienta puede guardar `..\..\algo` y así se salía de `restaurando/`.
  - Los gastos deciden en `application/`, como ventas y pedidos: `ControladorGastos.registrar` devuelve `ResultadoGasto` (`GastoSinTasa` si el monto va en bolívares y no hay tasa de hoy) en vez de dejar la regla solo en el diálogo, y `deshacer(gasto)` solo deshace si ese gasto sigue siendo el último (antes el "Deshacer" del aviso borraba el último, que podía ser otro). El aviso vive en `gastos/presentation/aviso_gasto.dart`.
  - La tasa se revisa mientras la app sigue abierta: `PedirTasaSiFalta` mira la fecha cada minuto y, al cambiar el día, `ControladorTasa.revisarDia` vuelve a consultar al BCV una vez y a pedirla a mano si no responde. Antes, con la app abierta toda la noche, amanecía sin tasa del día y no se podía vender hasta reiniciarla.
  - Quitar una marca de un proveedor: ✕ en cada chip de "Marcas que trae" de la ficha F5 (`ControladorProveedores.quitarMarca`, `proveedores/domain/quitar_marca.dart`): saca ese `LoteMarca` de todos los productos de ese proveedor en una transacción, con "Deshacer" en el aviso (vuelve solo si ningún producto cambió después). Si queda stock de esa marca el ✕ está apagado y el tooltip manda a ventas, mermas o Conteo (F9); el ✕ de la ventana del producto sigue estando.

- Pedidos y recepción (opción B del lienzo "Pedidos Inventario", la eligió el usuario): el pedido F2 **ya no sube el stock** al registrarse, porque el proveedor trae más o menos de lo pedido y el inventario se descuadraba. Queda pendiente y la mercancía entra al confirmar lo que llegó, línea por línea.
  - `LineaCompra` guarda `piezasRecibidas` y `cantidadRecibida` (nulas mientras espera) y `Compra` guarda `recibidaEl`; de ahí sale `EstadoPedido` (pendiente, parcial, recibido, recibido con diferencias) y `diferencia`. La factura y la deuda (F10) siguen saliendo de lo pedido, no de lo que llegó. Columnas nuevas en `compras` y `lineas_compra` (schemaVersion 10; los pedidos viejos, que ya habían subido el stock, se migran como recibidos).
  - `ControladorCompras.recibir(compraId, llegadas, nota:)` sube el stock con `recibirLinea` (también fija `LoteMarca.costo`), anota una entrada por línea en el kardex ("Factura X · nota") y guarda la recepción, todo en una transacción; `deshacerRecepcion` la quita si ningún producto cambió después. `deshacerCompra` ya solo borra el pedido y se niega si algo llegó.
  - Pantalla "Pedidos a proveedores" (Ctrl+P desde el inicio y desde el menú lateral, `PantallaPedidos`): cuatro cifras (`ResumenPedidos`), tabla a todo el ancho (fecha, proveedor, factura, líneas, total, pago, estado), filtros Alt+1–4 (`FiltroPedidos`), Ctrl+K busca por proveedor, factura o producto, ↑/↓ elige, F2 nuevo pedido, F10 la factura en Cuentas.
  - Enter abre la recepción en un panel abajo, en la misma pantalla (`PanelRecepcion`): cada línea pendiente viene con lo pedido escrito (si llegó todo, basta Ctrl+S), Alt+T vuelve a ponerlo, lo que se deja vacío sigue pendiente y la diferencia se ve por línea; a la derecha `ResumenDeRecepcion` (`ResumenRecepcion`: líneas, valor, diferencia) y nota opcional. Ctrl+S guarda con "Deshacer" en el aviso, Esc cierra el panel.
  - El inicio avisa mientras haya pedidos sin recibir (`AvisoPedidos`: "Hay N pedidos por recibir", su mercancía no cuenta en el inventario).

- Rendimiento (noviembre 2026, medido con un año de historial: 18.000 ventas y 55.000 líneas):
  - Nada que recorra el historial se calcula en `build`. `ControladorCaja` guarda los movimientos y saldos de una caja y los recalcula solo cuando cambia alguna de las seis listas de las que salen (se comparan por identidad: todos esos controladores reemplazan la lista al cambiar, nunca la mutan). `ControladorMovimientos.resumenDeHoy` caduca al anotar algo o al cambiar el día, y `porReponer` vive en `ControladorExistencias` (invalidado en `_ponerProductos`), no en el widget.
  - `movimientosDeCaja` cuenta las líneas de cada ticket con un mapa en una pasada; buscarlas dentro de todo el historial costaba ~450 ms por repintado (ahora ~30 ms).
  - Las tablas largas se construyen al desplazarse, con `DecoratedSliver` para que la tarjeta se vea igual: historial del producto (F8, `TablaKardex`) y reportes (F12, `TablaReporte`). Con 5.000 filas se construyen 15. El radio del borde sale de `TemaApp.radioTarjeta`.
  - Conteo F9 sigue construyendo todas sus filas a propósito: con slivers, el "Enter pasa al siguiente" se corta al final de lo construido. Hacerlo perezoso pide un `FocusNode` por fila y mover el foco con `ensureVisible`.
  - Cargar los 55.000 movimientos de SQLite cuesta ~1,2 s, una vez al arrancar y en segundo plano. Se deja así; pasados ~100.000 habría que leer por rango de fechas en vez de todo.
- Bóveda (Ctrl+O desde el inicio y el menú, `PantallaBoveda`; opción A del lienzo "Bóveda Inventario"): todo el dinero que no es venta. Contraseña propia de 6 dígitos (`ClaveBoveda`, `ControladorAccesoBoveda`; huella PBKDF2 en `shared_preferences`; se crea la primera vez, se pide en cada visita con la misma espera progresiva que el PIN y se bloquea al salir). Un periodo abierto con saldo inicial por forma de pago (`PeriodoBoveda`, `AbrirBoveda`, sugerido con lo contado al último cierre) y su cierre contando cada forma de pago ("Cuadra" / "Faltan" / "Sobran", con "Deshacer"). Los movimientos son gastos, ingresos, pagos y compras de contado a proveedores y dinero devuelto por proveedores (`movimientosDeBoveda`, que reutiliza `movimientosDeCaja` sin ventas), más lo que se anota a mano (`RegistroBoveda`): Alt+A agregar, Alt+Q quitar, Alt+N nómina (un solo monto, sin empleados; Quincena/Mes/Semana va en la nota). Nunca se quita ni se paga más de lo que hay de esa forma (`BovedaSinSaldo`); "Deshacer" solo del último. Filtros Todos/Entra/Sale/Nómina; Ctrl+S cierra, Ctrl+L bloquea. Tablas Drift `PeriodosBoveda` y `RegistrosBoveda` (schemaVersion 11).
- Caja solo con ventas (noviembre 2026): `ControladorCaja` ya no recibe compras, gastos ni devoluciones a proveedor; su lista, "Debería haber ahora" y el cierre cuentan la apertura, ventas, anulaciones y devoluciones de cliente. Se quitó "Gasto o ingreso" de la pantalla de caja (Ctrl+G sigue en el inicio y el gasto cae en la bóveda).
- Pieza entera con peso promedio (noviembre 2026): en Vender, con "Pieza entera" el campo de peso se esconde y se muestra el peso promedio de la pieza de esa marca (`pesoPromedioPieza`: cantidad del lote entre sus piezas, la abierta cuenta como una más; `PesoPromedioPiezaSalida`). Enter la vende tal cual; "Cambiar peso" (Alt+W) devuelve el campo, con el promedio escrito y seleccionado, para teclear el peso real. Cambiar de producto, marca o modo vuelve al promedio. Si el lote no tiene piezas enteras no hay promedio y el campo se ve como siempre. "Por kilo" sigue igual.

## Decisiones pendientes

Registrar aquí cuando se decidan:
- Recuperar PIN y contraseña de la bóveda: esperar a que el cliente elija el método (hoy, si se olvida la de la bóveda, no se puede recuperar).
- Navegación (p. ej. go_router). Por ahora `app/puerta_sesion.dart` alterna entre el login y el inicio.
- Fuente (Inter incluida como asset, con cifras tabulares).
