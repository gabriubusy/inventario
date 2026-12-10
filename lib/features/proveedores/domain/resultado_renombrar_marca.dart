sealed class ResultadoRenombrarMarca {
  const ResultadoRenombrarMarca();
}

class MarcaRenombrada extends ResultadoRenombrarMarca {
  const MarcaRenombrada(this.cuantos);

  /// How many products carried the brand and got the new name.
  final int cuantos;
}

/// This supplier already brings a different lot under that name.
class RenombreMarcaChoca extends ResultadoRenombrarMarca {
  const RenombreMarcaChoca();
}
