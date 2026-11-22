/// "1 pedido" / "2 pedidos".
String cuantos(int n, String singular, String plural) =>
    '$n ${n == 1 ? singular : plural}';
