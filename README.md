# Calculatrice

Une calculatrice iOS minimaliste en SwiftUI : quatre opérations, pourcentage,
changement de signe, séparateurs de milliers et retour haptique.
Interface noire façon calculatrice iOS, optimisée pour l'iPhone 15 Pro Max.

## Ouvrir le projet

1. Double-clique sur `Calculatrice.xcodeproj`.
2. Dans Xcode : sélectionne le projet **Calculatrice** → onglet **Signing & Capabilities**.
3. Choisis ton **Team** (compte Apple gratuit ou développeur) dans *Team*.
4. Si Xcode se plaint de l'identifiant, remplace `com.maxime.calculatrice` par
   quelque chose d'unique, par exemple `com.tonnom.calculatrice`.
5. Branche l'iPhone, sélectionne-le dans la barre d'outils, puis **⌘R**.

Sur l'iPhone, le premier lancement demande d'autoriser le développeur :
*Réglages → Général → VPN et gestion de l'appareil → ton compte → Faire confiance*.

## Fonctionnalités

- `+`, `−`, `×`, `÷`, `=`, virgule décimale
- `AC` / `C` intelligent, `±`, `%`
- Enchaînement immédiat des opérations (comme l'app Calculatrice d'iOS)
- Affichage adaptatif (la police rétrécit pour les grands nombres)
- Séparateurs de milliers et virgule selon la région de l'iPhone
- Erreur gérée pour la division par zéro
- Retour haptique léger à chaque appui
- Icône d'application incluse

## Structure

```
Calculatrice.xcodeproj/      projet Xcode (dossier synchronisé)
Calculatrice/
  CalculatriceApp.swift      point d'entrée
  ContentView.swift          interface (afficheur, clavier, touches)
  CalculatorModel.swift      moteur de calcul et formatage
  Assets.xcassets/           icône + couleur d'accent
Apercu.png                   aperçu de l'interface
```

## Personnalisation rapide

| Quoi | Où |
| --- | --- |
| Couleurs des touches | `Theme` dans `ContentView.swift` |
| Taille maximale des touches | `LayoutMetrics.init` (`92` points) |
| Nombre de chiffres saisis | `maxDigits` dans `CalculatorModel.swift` |
| Mode paysage | `INFOPLIST_KEY_UISupportedInterfaceOrientations_iPhone` dans les *Build Settings* de la cible, et supprimer `INFOPLIST_KEY_UIRequiresFullScreen` |

## Notes

- Aucune dépendance externe, aucun réseau, aucune donnée collectée.
- Cible : iOS 17.0 minimum, donc compatible iPhone 15 Pro Max sous iOS 27.
- Le moteur de calcul est couvert par des tests hors Xcode (addition,
  enchaînements, décimaux, pourcentage, division par zéro, limite de saisie,
  formatage localisé).
