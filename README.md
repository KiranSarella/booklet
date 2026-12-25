# .booklet

A free and open-source, component-based document application for education.

![License: GPL v3](https://img.shields.io/badge/License-GPLv3-blue.svg)

Version: 0.1

Contributions are welcome.

# Supported Platforms
Used flutter to make it platform independent.

**write mode**
- [X] linux desktop (working)
- [X] mac desktop (working)
- [ ] windows desktop

**read-only mode**
- [x] android tablet (working)
- [ ] android mobile
- [ ] iOS tablet
- [ ] iOS mobiles
- [ ] web (published from desktop app)

# Presentation Tools

Open **Presentation Tools** beside **fun** in the status bar. Choose the laser pointer, 2× magnifier, or spotlight, then move the mouse over the document. With the laser pointer, click and drag to draw a curve. Each curve stays visible for two seconds after release and fades over the next second. Right-click in the document to cycle tools. Press **Esc** to resume editing and scrolling.

# Screenshots

#### Side bar, Editor, Minimap
![](/readme-screenshots/preview.jpeg)

#### AI Chat
![](/readme-screenshots/ai.jpeg)

#### Table Component
![](/readme-screenshots/table.jpeg)

#### Drawing Component
![](/readme-screenshots/drawing.jpeg)

#### Chart Component
![](/readme-screenshots/statistical-chart.jpeg)

#### Math Graph Component
![](/readme-screenshots/math.jpeg)

#### 3d-model Component
![](/readme-screenshots/3d-model.jpeg)

#### Read-only mode highlight text options, Search option
![](/readme-screenshots/highlight.jpeg)

#### Icon Component
![](/readme-screenshots/icons.jpeg)

#### Custom Components Composer
![](/readme-screenshots/compose.jpeg)

#### Page Borders and Patterns
![](/readme-screenshots/page-border.jpeg)


# Flutter

```
flutter run -d macos
flutter run -d chrome

flutter build macos


flutter clean
flutter pub get
flutter build macos --release


// Run on a connected Android tablet or emulator:

flutter devices
flutter run -d <android-device-id>


```



## License

This project is licensed under the GNU General Public License v3.0 (GPLv3) - see the [LICENSE](LICENSE) file for details.