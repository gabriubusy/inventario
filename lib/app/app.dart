import 'package:flutter/material.dart';
import 'package:inventario/app/menu_app.dart';
import 'package:inventario/app/puerta_sesion.dart';
import 'package:inventario/app/tema.dart';
import 'package:inventario/features/ajustes/application/controlador_ajustes.dart';
import 'package:inventario/features/autenticacion/application/controlador_bloqueo.dart';
import 'package:inventario/features/autenticacion/application/controlador_sesion.dart';
import 'package:inventario/features/boveda/application/controlador_acceso_boveda.dart';
import 'package:inventario/features/boveda/application/controlador_boveda.dart';
import 'package:inventario/features/caja/application/controlador_caja.dart';
import 'package:inventario/features/clientes/application/controlador_clientes.dart';
import 'package:inventario/features/compras/application/controlador_compras.dart';
import 'package:inventario/features/configuracion/application/controlador_negocio.dart';
import 'package:inventario/features/conteo/application/controlador_conteo.dart';
import 'package:inventario/features/devoluciones_proveedor/application/controlador_devoluciones_proveedor.dart';
import 'package:inventario/features/entradas/application/controlador_entradas.dart';
import 'package:inventario/features/gastos/application/controlador_gastos.dart';
import 'package:inventario/features/incidencias/application/controlador_incidencias.dart';
import 'package:inventario/features/movimientos/application/controlador_movimientos.dart';
import 'package:inventario/features/productos/application/controlador_ajuste_precios.dart';
import 'package:inventario/features/productos/application/controlador_existencias.dart';
import 'package:inventario/features/productos/application/controlador_lista_productos.dart';
import 'package:inventario/features/productos/application/gestor_fotos.dart';
import 'package:inventario/features/proveedores/application/controlador_proveedores.dart';
import 'package:inventario/features/recibos/application/controlador_recibos.dart';
import 'package:inventario/features/recuperacion/application/controlador_recuperacion.dart';
import 'package:inventario/features/respaldo/application/controlador_respaldo.dart';
import 'package:inventario/features/salidas/application/controlador_devoluciones.dart';
import 'package:inventario/features/salidas/application/controlador_salidas.dart';
import 'package:inventario/features/tasa/application/controlador_tasa.dart';

class InventarioApp extends StatelessWidget {
  const InventarioApp({
    super.key,
    required this.controladorSesion,
    required this.controladorExistencias,
    required this.controladorProveedores,
    required this.controladorEntradas,
    required this.controladorSalidas,
    required this.controladorIncidencias,
    required this.controladorMovimientos,
    required this.controladorCompras,
    required this.controladorGastos,
    required this.controladorCaja,
    required this.controladorAjustes,
    required this.controladorConteo,
    required this.controladorDevoluciones,
    this.controladorDevolucionesProveedor,
    required this.controladorListaProductos,
    required this.controladorTasa,
    required this.gestorFotos,
    this.controladorNegocio,
    this.controladorRespaldo,
    this.controladorAjustePrecios,
    this.controladorBoveda,
    this.controladorAccesoBoveda,
    this.controladorBloqueo,
    this.controladorRecibos,
    this.controladorClientes,
    this.controladorRecuperacion,
  });

  final ControladorSesion controladorSesion;
  final ControladorExistencias controladorExistencias;
  final ControladorProveedores controladorProveedores;
  final ControladorEntradas controladorEntradas;
  final ControladorSalidas controladorSalidas;
  final ControladorIncidencias controladorIncidencias;
  final ControladorMovimientos controladorMovimientos;
  final ControladorCompras controladorCompras;
  final ControladorGastos controladorGastos;
  final ControladorCaja controladorCaja;
  final ControladorAjustes controladorAjustes;
  final ControladorConteo controladorConteo;
  final ControladorDevoluciones controladorDevoluciones;
  final ControladorDevolucionesProveedor? controladorDevolucionesProveedor;
  final ControladorListaProductos controladorListaProductos;
  final ControladorTasa controladorTasa;
  final GestorFotos gestorFotos;
  final ControladorNegocio? controladorNegocio;
  final ControladorRespaldo? controladorRespaldo;
  final ControladorAjustePrecios? controladorAjustePrecios;
  final ControladorBloqueo? controladorBloqueo;
  final ControladorRecibos? controladorRecibos;
  final ControladorClientes? controladorClientes;
  final ControladorBoveda? controladorBoveda;
  final ControladorAccesoBoveda? controladorAccesoBoveda;
  final ControladorRecuperacion? controladorRecuperacion;

  @override
  Widget build(BuildContext context) {
    // Above the navigator, so every pushed screen reaches the same menu.
    return MenuApp(
      child: MaterialApp(
        title: 'Inventario',
        debugShowCheckedModeBanner: false,
        theme: TemaApp.claro(),
        home: PuertaSesion(
          controladorSesion: controladorSesion,
          controladorExistencias: controladorExistencias,
          controladorProveedores: controladorProveedores,
          controladorEntradas: controladorEntradas,
          controladorSalidas: controladorSalidas,
          controladorIncidencias: controladorIncidencias,
          controladorMovimientos: controladorMovimientos,
          controladorCompras: controladorCompras,
          controladorGastos: controladorGastos,
          controladorCaja: controladorCaja,
          controladorAjustes: controladorAjustes,
          controladorConteo: controladorConteo,
          controladorDevoluciones: controladorDevoluciones,
          controladorDevolucionesProveedor: controladorDevolucionesProveedor,
          controladorListaProductos: controladorListaProductos,
          controladorTasa: controladorTasa,
          gestorFotos: gestorFotos,
          controladorNegocio: controladorNegocio,
          controladorRespaldo: controladorRespaldo,
          controladorAjustePrecios: controladorAjustePrecios,
          controladorBloqueo: controladorBloqueo,
          controladorRecibos: controladorRecibos,
          controladorClientes: controladorClientes,
          controladorBoveda: controladorBoveda,
          controladorAccesoBoveda: controladorAccesoBoveda,
          controladorRecuperacion: controladorRecuperacion,
        ),
      ),
    );
  }
}
