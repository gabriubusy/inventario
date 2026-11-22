/// How a line of the end-of-day summary stands. It always shows next to a
/// word, never alone.
enum Semaforo {
  /// Done or nothing to do.
  verde,

  /// Pending: worth doing before leaving, but it never blocks closing.
  ambar,

  /// Something is wrong or overdue.
  rojo;

  /// The worse of the two.
  Semaforo peor(Semaforo otro) => index >= otro.index ? this : otro;
}
