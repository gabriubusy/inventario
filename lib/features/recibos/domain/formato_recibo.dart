/// The paper a receipt is made for.
enum FormatoRecibo {
  termico80('Térmico 80 mm'),
  a5('A5 en PDF');

  const FormatoRecibo(this.etiqueta);

  final String etiqueta;
}
