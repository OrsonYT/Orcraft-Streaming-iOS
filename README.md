# Orcraft Streaming — iOS / iPadOS

🌐 **Site officiel :** [https://streaming.orcraft.net](https://streaming.orcraft.net)

**Client iOS / iPadOS de streaming faible latence basé sur [Moonlight iOS](https://github.com/moonlight-stream/moonlight-ios), conçu pour fonctionner avec [Orcraft Host](https://github.com/OrsonYT/Orcraft-Host).**

---

## 📦 Écosystème Orcraft

| Projet | Plateforme | Dépôt GitHub | Basé sur |
| :--- | :--- | :--- | :--- |
| **Orcraft Host** | Serveur hôte (Windows) | [`OrsonYT/Orcraft-Host`](https://github.com/OrsonYT/Orcraft-Host) | [LizardByte / Sunshine](https://github.com/LizardByte/Sunshine) |
| **Orcraft Streaming Desktop** | Windows, macOS, Linux | [`OrsonYT/Orcraft-Streaming-Desktop`](https://github.com/OrsonYT/Orcraft-Streaming-Desktop) | [Moonlight PC (`moonlight-qt`)](https://github.com/moonlight-stream/moonlight-qt) |
| **Orcraft Streaming Android** | Android | [`OrsonYT/Orcraft-Streaming-Android`](https://github.com/OrsonYT/Orcraft-Streaming-Android) | [Moonlight Android](https://github.com/moonlight-stream/moonlight-android) |
| **Orcraft Streaming iOS** *(ce dépôt)* | iOS / iPadOS | [`OrsonYT/Orcraft-Streaming-iOS`](https://github.com/OrsonYT/Orcraft-Streaming-iOS) | [Moonlight iOS](https://github.com/moonlight-stream/moonlight-ios) |

---

## ✨ Nouveautés & Changements dans Orcraft Streaming iOS

Par rapport à Moonlight iOS officiel, **Orcraft Streaming iOS** ajoute :

### 👆 Trois modes tactiles sélectionnables (dont le vrai Tactile natif Windows)
Disponibles dans les réglages (iPhone & iPad, persistés dans Core Data `Moonlight v1.12`) **et** modifiables en direct depuis la pilule en haut à droite du Menu Rapide :
- **Trackpad** : conserve le fonctionnement trackpad classique.
- **Souris directe** : simule un clic souris exactement à l'endroit touché.
- **Tactile natif Windows** (`NativeTouchHandler`) : transmet de véritables interactions tactiles à Windows via ses API natives (`LiSendTouchEvent` + `libvirtualhid` côté hôte), avec prise en charge complète du **multitouch**, du **zoom (pincement)**, des **gestes tactiles** et des **indicateurs visuels tactiles Windows**.

### ⌨️ Clavier tactile Windows 11 automatique et instantané (avec Orcraft Host)
- Interrupteur dédié dans les réglages rapides (*Clavier visuel Windows*, activé par défaut).
- En mode **Tactile natif**, communique automatiquement avec **Orcraft Host** (`/orcraft/touchkeyboard`) pour activer instantanément le clavier tactile Windows 11 lors de la saisie (via notification WNF côté hôte).
- Se désactive et restaure automatiquement le réglage Windows dès que tu passes en Trackpad/Souris directe, désactives l'option, te déconnectes ou fermes Orcraft Host.

### ⚡ Menu Rapide (Quick Menu) & Statistiques live
- **Bouton circulaire flottant** permanent en haut de l'écran avec le **logo Moonlight** pour ouvrir le menu rapide.
- **Pilule de mode tactile** en haut à droite pour basculer à la volée entre *Trackpad*, *Souris directe* et *Tactile natif*.
- **Statistiques en temps réel** en haut à gauche (statut de connexion, FPS, latence, bande passante).
- **Barre d'actions rapide responsive** avec icônes natives SF Symbols (contraintes adaptatives iPhone & iPad) :
  - **Raccourcis Windows enrichis & Presse-papiers** (touche Windows, `Alt+Tab`, `Ctrl+Alt+Suppr`, `Win+L`, `Ctrl+C`, `Ctrl+V`, `Win+E`, Gestionnaire des tâches + boutons **Presse-papiers → PC** et **PC → Appareil**)
  - **Contrôleur virtuel** (afficher/masquer la manette virtuelle à l'écran)
  - **Clavier** & **Réglages rapides** (bitrate, clavier tactile Windows)
  - **Redémarrer le streaming**
  - **Quitter le streaming** et **Éteindre le PC hôte**

### 🔄 Animations fluides de démarrage et de redémarrage
- **Redémarrage du streaming** : fige la dernière image du bureau (sans le menu) avec un **effet de flou natif `UIBlurEffect`** et une **icône animée** (*Redémarrage du streaming…*), puis reconnecte proprement (gestion asynchrone sécurisée sans crash).
- **Connexion au PC** : animation de démarrage centrée sur fond sombre lors de la sélection d'un PC.

### 🖥️ Résolution & Mise à l'échelle Windows (DPI) automatiques par appareil
- Nouveau sélecteur **Mise à l'échelle Windows** (`Auto`, `100%` à `300%`) disponible dans les paramètres (sous Résolution) **et** en direct dans le Menu Rapide.
- Envoyé de façon synchrone avant le lancement/reprise du stream pour adapter la résolution et le DPI de Windows sur l'écran actif, avec restauration automatique à la déconnexion.

### 🎨 Cartes PC modernes, Fonds d'écran & Spécifications matérielles
- **Cartes PC 16:10 inspirées de Windows App** : fond d'écran arrondi, dégradé sombre, badge de statut en haut à gauche et **barre lumineuse verte** en dessous lorsque le PC est connecté.
- **Fonds d'écran & nom personnalisables** : 6 fonds d'écran intégrés + **import depuis Photos** et **renommage du PC** via appui long sur une carte.
- **Spécifications matérielles automatiques** (CPU / GPU dédié) reçues directement depuis **Orcraft Host** (`<OrcraftSpecs>`).
- **Menu Applications modernisé** : cartes arrondies, en-tête de navigation avec nom/specs du PC et **barre de recherche native**, **carte « Desktop » avec le fond d'écran du PC** (*Bureau Windows*), badge vert **En cours**, et **épinglage en favoris (★)** par appui long.
- **Logo anneau Orcraft** : appliqué sur toutes les tailles d'icône d'application iPhone/iPad (`AppIcon` conforme App Store Connect) et sur le bouton circulaire flottant du Menu Rapide.

---

## 🛠️ Compilation

1. Installer **Xcode** depuis l'App Store.
2. Cloner le dépôt et télécharger les dépendances :
   ```bash
   git clone --recursive https://github.com/OrsonYT/Orcraft-Streaming-iOS.git
   cd Orcraft-Streaming-iOS
   python3 setup-deps.py
   ```
3. Ouvrir `Moonlight.xcodeproj` dans Xcode.
4. Dans l'onglet **Signing & Capabilities** de la cible `Moonlight`, sélectionner ton compte développeur (*Team*) et personnaliser le *Bundle Identifier* pour compiler sur ton iPhone/iPad (ou lancer directement sur simulateur).

---

## 🙏 Remerciements & Crédits

Un immense merci aux créateurs originaux et à toute la communauté open-source :

- **[Moonlight Game Streaming](https://moonlight-stream.org/) et tous les [contributeurs de `moonlight-ios`](https://github.com/moonlight-stream/moonlight-ios/graphs/contributors)** (notamment Cameron Gutman, Diego Waxemberg, et l'ensemble de la communauté Moonlight).
- **[LizardByte / Sunshine](https://github.com/LizardByte/Sunshine) et ses [contributeurs](https://github.com/LizardByte/Sunshine/graphs/contributors)** pour le serveur hôte et le support tactile natif Windows.

## 📄 Licence

Ce projet est distribué sous licence **GPL-3.0**, conformément à Moonlight iOS. Voir [LICENSE](LICENSE).
