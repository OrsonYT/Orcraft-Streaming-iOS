# Orcraft Streaming — iOS / iPadOS

**Client iOS / iPadOS de streaming faible latence basé sur [Moonlight iOS](https://github.com/moonlight-stream/moonlight-ios), conçu pour fonctionner avec [Orcraft Host](https://github.com/OrsonYT/Sunshine).**

---

## 📦 Écosystème Orcraft

| Projet | Plateforme | Dépôt GitHub | Basé sur |
| :--- | :--- | :--- | :--- |
| **Orcraft Host** | Serveur hôte (Windows) | [`OrsonYT/Sunshine`](https://github.com/OrsonYT/Sunshine) | [LizardByte / Sunshine](https://github.com/LizardByte/Sunshine) |
| **Orcraft Streaming Desktop** | Windows, macOS, Linux | [`OrsonYT/moonlight-qt`](https://github.com/OrsonYT/moonlight-qt) | [Moonlight PC (`moonlight-qt`)](https://github.com/moonlight-stream/moonlight-qt) |
| **Orcraft Streaming Android** | Android | [`OrsonYT/moonlight-android`](https://github.com/OrsonYT/moonlight-android) | [Moonlight Android](https://github.com/moonlight-stream/moonlight-android) |
| **Orcraft Streaming iOS** | iOS / iPadOS | [`OrsonYT/moonlight-ios`](https://github.com/OrsonYT/moonlight-ios) | [Moonlight iOS](https://github.com/moonlight-stream/moonlight-ios) |

---

## ✨ Nouveautés & Changements dans Orcraft Streaming iOS

Par rapport à Moonlight iOS officiel, **Orcraft Streaming iOS** ajoute :

### 👆 Trois modes tactiles sélectionnables
Disponibles dans les réglages (iPhone & iPad, persistés dans Core Data `Moonlight v1.12`) et modifiables en direct depuis le menu rapide :
- **Trackpad** : conserve le fonctionnement trackpad classique.
- **Souris directe** : simule un clic souris à l'endroit touché.
- **Tactile natif** (`NativeTouchHandler`) : transmet de véritables interactions tactiles à Windows via ses API natives (`LiSendTouchEvent`), avec prise en charge complète du **multitouch**, du **zoom**, des **gestes** et des **indicateurs visuels tactiles Windows**.

### ⌨️ Clavier tactile Windows 11 automatique (avec Orcraft Host)
- Interrupteur dédié dans les réglages rapides (*Clavier visuel Windows*, activé par défaut).
- En mode **Tactile natif**, communique automatiquement avec **Orcraft Host** (`/orcraft/touchkeyboard`) pour activer instantanément le clavier tactile Windows 11 lors de la saisie, puis le restaurer dès que tu passes en Trackpad/Souris directe, désactives l'option ou quittes le stream.

### ⚡ Menu Rapide (Quick Menu) & Animations
- **Bouton circulaire flottant** permanent en haut de l'écran (logo Moonlight) pour ouvrir le menu rapide.
- **Sélecteur de mode tactile** en haut à droite pour basculer à la volée entre *Trackpad*, *Souris directe* et *Tactile natif*.
- **Statistiques live** en haut à gauche (statut de connexion, FPS, latence, bande passante).
- **Barre d'actions rapide** avec icônes SF Symbols :
  - **Raccourcis Windows** (menu dédié : `Win`, `Alt+Tab`, `Ctrl+Alt+Suppr`, etc.)
  - **Manette virtuelle** (affichage/masquage à la volée)
  - **Clavier** & **Réglages rapides** (bitrate, clavier tactile Windows)
  - **Redémarrer le streaming** (effet de flou natif `UIBlurEffect` sur l'image figée + icône animée et reconnexion sécurisée sans crash)
  - **Quitter le streaming** et **Éteindre le PC**
- **Animation de démarrage** centrée lors de la connexion au PC.

---

## 🛠️ Compilation

1. Installer **Xcode** depuis l'App Store.
2. Cloner le dépôt et télécharger les dépendances :
   ```bash
   git clone --recursive https://github.com/OrsonYT/moonlight-ios.git
   cd moonlight-ios
   python3 setup-deps.py
   ```
3. Ouvrir `Moonlight.xcodeproj` dans Xcode.
4. Dans l'onglet **Signing & Capabilities** de la cible `Moonlight`, sélectionner ton compte développeur (*Team*) et personnaliser le *Bundle Identifier* pour compiler sur ton iPhone/iPad (ou lancer directement sur simulateur).

---

## 🙏 Remerciements & Crédits

Un immense merci aux créateurs originaux et à toute la communauté open-source :

- **[Moonlight Game Streaming](https://moonlight-stream.org/) et tous les [contributeurs de `moonlight-ios`](https://github.com/moonlight-stream/moonlight-ios/graphs/contributors)** (notamment Cameron Gutman, Diego Waxemberg, et toute la communauté Moonlight).
- **[LizardByte / Sunshine](https://github.com/LizardByte/Sunshine) et ses [contributeurs](https://github.com/LizardByte/Sunshine/graphs/contributors)** pour le serveur hôte et le support tactile natif.

## 📄 Licence

Ce projet est distribué sous licence **GPL-3.0**, conformément à Moonlight iOS. Voir [LICENSE](LICENSE).
