# Yu-Gi-Oh! Card Scanner

An iOS app that uses your device's camera to scan Yu-Gi-Oh! cards, fetch their details from the YGOProdeck API, and manage your collection.

## Features

- **Set Code Detection**: Advanced OCR automatically detects both card names AND set codes (e.g., LOB-EN005)
- **Exact Printing Identification**: Correctly identifies specific card printings with accurate prices and rarities
- **Smart Card Scanning**: Use your camera to detect and scan multiple cards at once using Vision framework OCR
- **Automatic Card Recognition**: Fuzzy name matching to find cards even with partial text detection
- **Multiple Printings Support**: Store the same card from different sets with unique pricing for each
- **Collection Management**: Store and organize your scanned cards locally by specific printing
- **Price Tracking**: View individual card prices (accurate per printing) and total collection value
- **Flexible Sorting**: Sort your collection by date, price, or name
- **Offline Storage**: All cards stored locally using SwiftData

## Requirements

- iOS 17.0+
- Xcode 15.0+
- Camera-equipped iOS device (simulator won't work for scanning)

## Architecture

This app is built with clean architecture principles for scalability and maintainability:

### Design Patterns

- **MVVM**: ViewModels handle business logic, keeping views lightweight
- **Repository Pattern**: Data layer abstraction allows easy swapping between storage solutions (SwiftData → Firebase)
- **Protocol-Oriented**: `CardRepository` protocol makes data source interchangeable
- **Async/Await**: Modern concurrency throughout
- **Actor-based Rate Limiting**: Respects API limits (20 req/sec)

### Project Structure

```
YugiohCardScanner/
├── App/
│   ├── YugiohCardScannerApp.swift    # App entry point
│   └── MainTabView.swift              # Tab navigation
├── Models/
│   ├── Card.swift                     # SwiftData model
│   ├── CardRepository.swift           # Repository protocol
│   ├── SwiftDataCardRepository.swift  # Local storage implementation
│   └── YGOProDeckModels.swift        # API DTOs
├── Services/
│   └── YGOProDeckService.swift       # API service layer
└── Views/
    ├── Scanner/
    │   ├── ScannerView.swift
    │   ├── ScannerViewModel.swift
    │   └── CameraView.swift           # AVFoundation + Vision
    └── Collection/
        ├── CollectionView.swift
        ├── CollectionViewModel.swift
        ├── CardRowView.swift          # Reusable component
        └── CardDetailView.swift
```

## Technologies Used

- **SwiftUI**: Modern declarative UI
- **SwiftData**: Local persistence
- **AVFoundation**: Camera access and video capture
- **Vision**: OCR text recognition on cards
- **Async/Await**: Structured concurrency
- **URLSession**: Network requests

## How Set Code Detection Works

The app uses advanced regex pattern matching to detect Yu-Gi-Oh! set codes from the camera feed:

### Set Code Patterns
Set codes follow these formats:
- `LOB-EN005` (Legend of Blue Eyes White Dragon)
- `SDK-001` (Starter Deck: Kaiba)
- `YGLD-ENA03` (Yugi's Legendary Decks)
- `MAGO-EN031` (Maximum Gold)

### Detection Process
1. **OCR Scanning**: Vision framework extracts all text from camera feed
2. **Pattern Matching**: Regex identifies set codes vs. card names
3. **Smart Pairing**: Automatically pairs detected names with set codes
4. **API Matching**: Finds exact printing in YGOProdeck database
5. **Accurate Storage**: Saves card with correct price/rarity for that specific printing

### Why This Matters
The same card name can have vastly different values:

| Card | Set Code | Rarity | Price |
|------|----------|--------|-------|
| Dark Magician | LOB-EN005 | Ultra Rare | $200+ |
| Dark Magician | SDK-001 | Ultra Rare | $15-30 |
| Dark Magician | YGLD-ENA03 | Common | $2-5 |

Without set code detection, the app would incorrectly price all "Dark Magician" cards the same!

## API

Uses the [YGOProdeck API](https://db.ygoprodeck.com/api-guide/):
- Base URL: `https://db.ygoprodeck.com/api/v7/cardinfo.php`
- Free, no authentication required
- Rate limit: 20 requests per second
- Returns card data, images, prices, and metadata

## Setup Instructions

1. **Clone the repository**
   ```bash
   git clone https://github.com/werbowym-sheridan/Yugioh-Card-Scanner.git
   cd Yugioh-Card-Scanner
   ```

2. **Open in Xcode**
   ```bash
   open YugiohCardScanner/YugiohCardScanner.xcodeproj
   ```

   *Note: If the `.xcodeproj` doesn't exist, you'll need to create it in Xcode:*
   - Open Xcode
   - Create New Project → iOS → App
   - Name: `YugiohCardScanner`
   - Interface: SwiftUI
   - Storage: SwiftData
   - Add all source files from the repository

3. **Configure signing**
   - Select the project in Xcode
   - Go to Signing & Capabilities
   - Select your team
   - Update bundle identifier if needed

4. **Run on a physical device**
   - Camera functionality requires a real device
   - Select your device from the scheme selector
   - Build and run (⌘R)

## Usage

### Scanning Cards

1. Navigate to the **Scanner** tab
2. Grant camera permissions when prompted
3. Tap **Scan** to start scanning
4. Point your camera at Yu-Gi-Oh! cards laid out face-up
5. The app will detect card names using OCR
6. Tap **Process Cards** to fetch details and save to collection
7. View scan results in real-time

### Managing Collection

1. Navigate to the **Collection** tab
2. View all scanned cards with images and prices
3. See total collection value at the top
4. Sort by date, price, or name using the sort menu
5. Tap a card to view full details
6. Swipe left to delete a card

## Future Enhancements

- [ ] Firebase integration for cloud sync
- [ ] Multi-device support
- [ ] Share collections with friends
- [ ] Deck builder functionality
- [ ] Barcode scanning support
- [ ] Card condition tracking
- [ ] Price history graphs
- [ ] Export to CSV/PDF

## Migration to Firebase

The app is designed for easy migration to Firebase:

1. Create `FirebaseCardRepository` implementing `CardRepository`
2. Replace `SwiftDataCardRepository` initialization with `FirebaseCardRepository`
3. No changes needed in ViewModels or Views
4. Repository pattern handles the abstraction

## Contributing

Contributions welcome! Please follow these guidelines:
- Use SwiftUI best practices
- Maintain MVVM architecture
- Write reusable components
- Add comments for complex logic
- Test on physical devices

## License

MIT License - feel free to use this project for learning or commercial purposes.

## Acknowledgments

- [YGOProdeck](https://ygoprodeck.com) for the excellent free API
- Apple's Vision framework for powerful OCR capabilities
