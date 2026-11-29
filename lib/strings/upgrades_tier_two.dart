abstract final class TierTwoUpgradeText {
  static const List<String> ingredientNames = [
    'Salat',
    'Tomaten',
    'Gurken',
    'Knoblauchsauce',
    'Scharfe Sauce',
    'Kräutersauce',
    'Zwiebeln',
    'Rotkohl',
    'Peperoni',
    'Schafskäse',
    'Granatapfelsirup',
    'Grillgemüse',
  ];
  static const String ingredientsName = 'Bessere Zutaten';
  static const String ingredientsDescription =
      'Frische Zutaten auf dem Tresen machen die Kunden zufriedener.';
  static String nextIngredient(String name) => 'Nächste Zutat: $name';

  static const String farmlandName = 'Farmland';
  static const String farmlandDescription =
      'Eine Wiese mit deiner Farm. Über den Farm-Knopf links oben '
      'erreichbar, dort liefern die Tiere Dönerspieße.';
  static const String meadowOwned = 'Wiese gekauft';
  static const String noMeadow = 'Keine Wiese';
}
