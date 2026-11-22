/// The built-in PDF fonts only have Latin-1; swaps the few symbols outside
/// it.
String textoLatin(String texto) => texto
    .replaceAll('−', '-')
    .replaceAll('≈', '~')
    .replaceAll('—', '-')
    .replaceAll('–', '-')
    .replaceAll('→', '>');
