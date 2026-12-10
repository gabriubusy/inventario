/// What a line of the summary offers to do about itself (Alt+1, Alt+2...
/// in the order the lines are shown).
enum AccionCierre {
  contarCaja('Contar'),
  verCaja('Ver'),
  abrirBoveda('Abrir'),
  verPedidos('Ver'),
  verCuentas('Ver'),
  verVencimientos('Ver'),
  verReposicion('Ver'),
  verIncidencias('Ver'),
  respaldar('Respaldar');

  const AccionCierre(this.etiqueta);

  final String etiqueta;
}
