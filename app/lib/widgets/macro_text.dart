/// Kurzform der Makronährstoffe, z. B. "E 8 g · KH 40 g · F 4 g".
String macroText(double protein, double carbs, double fat) =>
    'E ${protein.round()} g · KH ${carbs.round()} g · F ${fat.round()} g';
