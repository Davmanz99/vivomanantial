# Graph Report - .  (2026-08-27)

## Corpus Check
- Large corpus: 452 files · ~2,066,255 words. Semantic extraction will be expensive (many Claude tokens). Consider running on a subfolder.

## Summary
- 3387 nodes · 5006 edges · 219 communities (213 shown, 6 thin omitted)
- Extraction: 95% EXTRACTED · 5% INFERRED · 0% AMBIGUOUS · INFERRED: 252 edges (avg confidence: 0.88)
- Token cost: 760,542 input · 0 output

## Community Hubs (Navigation)
- Trivia Game Logic
- Bible Search UI
- Book Order Game
- Favorites & Saved Items
- Verse Gap Game Logic
- Passage Reference Parsing
- Verse Search Index
- Desktop Plugin Registration
- Strong's Verse View
- True/False Game Logic
- Service Point Editor
- Rosco Game Logic
- Book Order Game Logic
- Bible Book Reader
- Games Content Tests
- Project Config & Assets
- Order of Service UI
- Pulpit Presentation Mode
- Rosco Game UI
- Notes Section Tests
- Strong's Data Layer
- App Routing
- Service Item Model
- Game Profile & Scoring
- Shared UI Widgets
- Bible Audio Playback
- Expositor Class Detail
- Verse Learning Panel
- Service Editor Tests
- Trivia Game UI
- Order of Service State
- Hymn Detail View
- Hymn Actions Sheet
- Study Layout Shell
- Libro 1 Samuel (Strong)
- Strong's Code Model
- Archive Toggle Tests
- Games Restart Tests
- Service Order Persistence
- Strong's Dictionary View
- Notes Section Widget
- Strong's Asset Builder
- Reading Plan Card
- Bible Text Data Source
- Linux Desktop Shell
- Home Quick Access Grid
- Splash Gate
- Libro Efesios (Strong)
- Hymn Picker Sheet
- Bible Providers
- Date Utils
- Libro 1 Corintios (Strong)
- Reader Chrome
- Notification Service
- Libro Daniel (Strong)
- Service Point Editor Page
- Service Order
- Expositor Providers
- Service Sheet Pdf
- Home Greeting
- Answer Option Tile
- Lesson Providers
- Reading Progress Providers
- Settings Local Data Source
- Win32 Window
- Libro 1 Reyes (texto)
- Book Selector Page
- Notification Providers
- Daily Verse Providers
- Text Normalizer
- Hymn Repository Impl
- Answer Review
- Lesson List Page
- Icon
- Game Providers
- Tts Service
- Strong Reader Test Tests
- Quiz Question
- Rosco Round
- Verse Anchor Test Tests
- Flutter Window
- Libro 1 Corintios (texto)
- Libro Deuteronomio (texto)
- Libro Esdras (texto)
- Libro Juan (texto)
- Libro Lucas (Strong)
- Bible Reference Text
- Service Sheet
- Expositor List Page
- Libro Salmos (texto)
- Libro Deuteronomio (Strong)
- Bible Reference Parser
- Settings Providers
- Chapter Picker Sheet
- Month Year Filter Button
- Saved Items Page
- Content Row
- Home Layout Test Tests
- Hymn Reader Test Tests
- Win32 Window
- Libro Efesios (texto)
- Libro Jueces (texto)
- Libro 1 Juan (Strong)
- Libro Eclesiastes (Strong)
- Libro Jueces (Strong)
- Section Heading
- Lesson Detail Page
- Main
- Notes Providers
- Game Profile Local Data Source
- Notes Local Data Source
- Game Summary View
- Tagged Verse Text
- Home Providers
- Bible Books
- Book Selector Page
- Saved Item
- Game Hud
- Print Service Sheet
- Strong Rows
- Games Verse Link Test Tests
- Reveal Bar
- Libro Daniel (texto)
- Libro Rut (texto)
- Libro 1 Pedro (Strong)
- Libro Malaquias (Strong)
- Libro Miqueas (Strong)
- Libro Levitico (Strong)
- Libro Santiago (Strong)
- Daily Verse Card
- Game Content Local Data Source
- Strong Definition Text
- Utils
- App Theme
- Reader Prefs Local Data Source
- Book Reader Page
- Verse Gap
- Settings Page
- Tagged Verse
- Libro 1 Juan (texto)
- Libro 1 Timoteo (texto)
- Bible Repository Impl
- Game Content Repository Impl
- Game Content Repository
- Searchable Number Dialog
- Manifest
- Libro Abdias (texto)
- Libro Filemon (texto)
- Libro Malaquias (texto)
- Libro Salmos (Strong)
- Settings Repository Impl
- Strong Entry
- Chapter End Prompt Test Tests
- Win32 Window
- Libro 2 Reyes (texto)
- Libro 1 Tesalonicenses (texto)
- Libro Colosenses (texto)
- Libro Cantares (texto)
- Libro Isaias (texto)
- Libro Zacarias (texto)
- Libro Sofonias (texto)
- Libro Romanos (texto)
- Note
- Settings Repository
- Verse Actions Sheet
- Expositor Class
- Missing Content
- Libro 1 Pedro (texto)
- Libro Jeremias (texto)
- Libro Judas (texto)
- Libro Numeros (texto)
- Libro 1 Corintios (Strong)
- Libro Mateo (Strong)
- Bible Search Providers
- Strong Index Entry
- Theme Preference
- App Exceptions
- Share Service
- Game Mode
- True False Statement
- Lesson
- Notification Preference
- Libro 1 Cronicas (texto)
- Libro Job (texto)
- Libro Genesis (texto)
- Libro Hageo (Strong)
- Libro Tito (Strong)
- Strong Repository
- Read Chapters Local Data Source
- Libro Apocalipsis (texto)
- Libro Hechos (texto)
- Libro Juan (Strong)
- Libro Oseas (Strong)
- Libro Sofonias (Strong)
- Trivia Controller
- Game Profile Repository
- Notes Repository
- Libro Jonas (texto)
- Libro Oseas (texto)
- Libro 2 Reyes (Strong)
- Libro Jonas (Strong)
- Libro Exodo (Strong)
- Libro Jeremias (Strong)
- Libro Hechos (Strong)
- Libro Nahum (Strong)
- Bible Repository
- Libro Nehemias (texto)
- Daily Verse
- Home Providers
- Generated Plugin Registrant
- Mainactivity
- Daily Verse Repository
- Libro Rut (Strong)
- Community 217
- Community 218

## God Nodes (most connected - your core abstractions)
1. `_` - 51 edges
2. `Formato de etiquetado Strong (palabra~H####/G#### separada por tabuladores)` - 26 edges
3. `Formato de referencia capitulo:versiculo por linea` - 23 edges
4. `Variante Strong de los textos planos de assets/libros (mismo texto RVR, cada palabra anotada)` - 23 edges
5. `Win32Window` - 22 edges
6. `Formato de registro de versículo (id_libro, capítulo, versículo, texto)` - 22 edges
7. `Formato de tupla (libro, capitulo, versiculo, texto)` - 22 edges
8. `gameProfileProvider` - 20 edges
9. `Codigos Strong hebreos (prefijo H) del Antiguo Testamento` - 18 edges
10. `savedItemsProvider` - 16 edges

## Surprising Connections (you probably didn't know these)
- `iOS launch screen assets customization` --semantically_similar_to--> `flutter_launcher_icons Android icon config`  [INFERRED] [semantically similar]
  ios/Runner/Assets.xcassets/LaunchImage.imageset/README.md → pubspec.yaml
- `APPLY_STANDARD_SETTINGS (Linux)` --semantically_similar_to--> `APPLY_STANDARD_SETTINGS (Windows)`  [INFERRED] [semantically similar]
  linux/CMakeLists.txt → windows/CMakeLists.txt
- `Linux relocatable bundle install step` --semantically_similar_to--> `Windows in-place install next to executable`  [INFERRED] [semantically similar]
  linux/CMakeLists.txt → windows/CMakeLists.txt
- `flutter_assemble custom target (Linux)` --semantically_similar_to--> `flutter_assemble custom target (Windows)`  [INFERRED] [semantically similar]
  linux/flutter/CMakeLists.txt → windows/flutter/CMakeLists.txt
- `Flutter web entrypoint bootstrap` --semantically_similar_to--> `flutter_assemble custom target (Linux)`  [INFERRED] [semantically similar]
  web/index.html → linux/flutter/CMakeLists.txt

## Import Cycles
- None detected.

## Hyperedges (group relationships)
- **Flutter desktop build pipeline (CMake targets across Linux and Windows)** — windows_cmakelists_windows_project_build, windows_runner_cmakelists_runner_executable, windows_flutter_cmakelists_flutter_assemble, windows_flutter_cmakelists_flutter_wrapper_app, linux_cmakelists_linux_runner_build, linux_flutter_cmakelists_flutter_assemble, linux_flutter_cmakelists_flutter_interface_library [INFERRED 0.85]
- **Strong's lexicon asset pipeline (generator, bundling, record format)** — pubspec_build_strong_assets_tool_reference, pubspec_bundled_asset_catalog, assets_strong_index_strongs_concordance_index, assets_strong_index_entry_record_format, assets_strong_index_spanish_gloss_localization [INFERRED 0.85]
- **Low-end device reach and offline print constraints shaping dependencies** — pubspec_android5_compatibility_pin, pubspec_printable_worship_materials, pubspec_vivo_manantial_manifest, pubspec_bundled_asset_catalog [INFERRED 0.75]
- **Formato común de corpus: tupla (id_libro, capítulo, versículo, 'texto')** — assets_libros_1_corintios, assets_libros_1_cronicas, assets_libros_1_juan, assets_libros_1_pedro, assets_libros_1_reyes, assets_libros_1_samuel, assets_libros_1_tesalonicenses, assets_libros_1_timoteo, assets_libros_2_corintios, assets_libros_2_cronicas, assets_libros_2_juan, assets_libros_2_pedro, assets_libros_2_reyes, assets_libros_2_samuel, assets_libros_2_tesalonicenses, assets_libros_2_timoteo, assets_libros_3_juan, assets_libros_abdias, assets_libros_amos, assets_libros_apocalipsis, assets_libros_cantares, assets_libros_colosenses [EXTRACTED 1.00]
- **Cartas paulinas con salutación 'Pablo, apóstol... gracia y paz'** — assets_libros_1_corintios, assets_libros_2_corintios, assets_libros_1_tesalonicenses, assets_libros_2_tesalonicenses, assets_libros_1_timoteo, assets_libros_2_timoteo, assets_libros_colosenses [EXTRACTED 1.00]
- **Corpus juanino: verdad, amor y advertencia contra los engañadores** — assets_libros_1_juan, assets_libros_2_juan, assets_libros_3_juan, assets_libros_apocalipsis [INFERRED 0.85]
- **Restauración postexílica bajo dominio persa** — assets_libros_esdras_ciro, assets_libros_esdras_zorobabel, assets_libros_hageo_zorobabel, assets_libros_hageo_josue_sumo_sacerdote, assets_libros_esdras_reedificacion_del_templo, assets_libros_hageo_reedificacion_de_la_casa [INFERRED 0.85]
- **Corpus de epístolas paulinas escritas desde prisión** — assets_libros_efesios_libro_efesios, assets_libros_filipenses_libro_filipenses, assets_libros_filemon_libro_filemon, assets_libros_galatas_libro_galatas [INFERRED 0.85]
- **Crisis babilónica: juicio, deportación y profecía** — assets_libros_daniel_babilonia, assets_libros_ezequiel_deportacion, assets_libros_jeremias_mal_del_norte, assets_libros_habacuc_caldeos [INFERRED 0.85]
- **Los cuatro evangelios (Mateo, Marcos, Lucas, Juan)** — assets_libros_mateo_libro, assets_libros_marcos_libro, assets_libros_lucas_libro, assets_libros_juan_libro [INFERRED 0.85]
- **Sistema sacrificial y organizacion del campamento mosaico** — assets_libros_levitico_libro, assets_libros_numeros_libro, assets_libros_levitico_moises, assets_libros_levitico_aaron, assets_libros_levitico_tabernaculo_de_reunion [INFERRED 0.85]
- **Profetas menores: juicio y restauracion de Juda e Israel** — assets_libros_oseas_libro, assets_libros_miqueas_libro, assets_libros_nahum_libro, assets_libros_sofonias_libro, assets_libros_malaquias_libro, assets_libros_zacarias_libro [INFERRED 0.85]
- **Corpus paulino anotado con Strong (salutacion y remitentes compartidos)** — assets_strong_libros_1_corintios_libro, assets_strong_libros_2_corintios_libro, assets_strong_libros_1_tesalonicenses_libro, assets_strong_libros_2_tesalonicenses_libro, assets_strong_libros_1_timoteo_libro, assets_strong_libros_2_timoteo_libro, assets_strong_libros_colosenses_libro, assets_strong_libros_1_corintios_pablo [EXTRACTED 1.00]
- **Corpus joanico anotado con Strong (verdad, amor, el anciano, la revelacion)** — assets_strong_libros_1_juan_libro, assets_strong_libros_2_juan_libro, assets_strong_libros_3_juan_libro, assets_strong_libros_apocalipsis_libro [INFERRED 0.85]
- **Narrativa monarquica hebrea anotada con Strong (Samuel-Reyes-Cronicas en torno a David y Salomon)** — assets_strong_libros_1_samuel_libro, assets_strong_libros_2_samuel_libro, assets_strong_libros_1_reyes_libro, assets_strong_libros_2_reyes_libro, assets_strong_libros_1_cronicas_libro, assets_strong_libros_2_cronicas_libro, assets_strong_libros_2_samuel_david, assets_strong_libros_2_cronicas_salomon [INFERRED 0.95]
- **Restauracion postexilica bajo dominio persa** — assets_strong_libros_esdras_ciro, assets_strong_libros_esdras_reconstruccion_del_templo, assets_strong_libros_hageo_zorobabel, assets_strong_libros_hageo_reedificacion_de_la_casa, assets_strong_libros_hageo_josue_sumo_sacerdote, assets_strong_libros_daniel_exilio_de_juda [INFERRED 0.85]
- **Corpus epistolar paulino etiquetado con Strong griego** — assets_strong_libros_efesios_libro_efesios, assets_strong_libros_filemon_libro_filemon, assets_strong_libros_filipenses_libro_filipenses, assets_strong_libros_galatas_libro_galatas, assets_strong_libros_efesios_pablo, assets_strong_libros_efesios_greek_strong_codes [EXTRACTED 1.00]
- **Esquema de anotacion Strong de los libros en assets/strong/libros** — assets_strong_libros_genesis_strong_tagging_format, assets_strong_libros_genesis_hebrew_strong_codes, assets_strong_libros_efesios_greek_strong_codes, assets_strong_libros_genesis_verse_reference_format, assets_strong_libros_genesis_variante_texto_plano [INFERRED 0.95]
- **Evangelios anotados con Strong griego** — assets_strong_libros_mateo_libro, assets_strong_libros_marcos_libro, assets_strong_libros_lucas_libro, assets_strong_libros_juan_libro, assets_strong_libros_juan_codigos_griegos [INFERRED 0.85]
- **Fórmula profética: palabra de Jehová vino a** — assets_strong_libros_oseas_palabra_de_jehova, assets_strong_libros_miqueas_palabra_de_jehova, assets_strong_libros_sofonias_palabra_de_jehova, assets_strong_libros_zacarias_palabra_de_jehova [EXTRACTED 1.00]
- **Convención poética /n en libros sapienciales y de lamento** — assets_strong_libros_salmos_saltos_de_linea, assets_strong_libros_proverbios_saltos_de_linea, assets_strong_libros_lamentaciones_saltos_de_linea [EXTRACTED 1.00]

## Communities (219 total, 6 thin omitted)

### Community 0 - "Trivia Game Logic"
Cohesion: 0.04
Nodes (53): advanced, _advanceFrom, answer, bestStreak, category, copyWith, correctCount, currentOptions (+45 more)

### Community 1 - "Bible Search UI"
Cohesion: 0.05
Nodes (46): BibleVerseTarget, _buildResults, capitalized, createState, cursor, dispose, error, _examples (+38 more)

### Community 2 - "Book Order Game"
Cohesion: 0.06
Nodes (41): ../../domain/entities/game_mode.dart, book, BookOrderGamePage, _BookTile, build, _Lives, onTap, placed (+33 more)

### Community 3 - "Favorites & Saved Items"
Cohesion: 0.06
Nodes (36): ../../../bible/domain/bible_reader_route.dart, ../../data/datasources/saved_items_local_data_source.dart, ../../data/repositories/saved_items_repository_impl.dart, ../datasources/saved_items_local_data_source.dart, ../../domain/entities/saved_item.dart, ../../domain/repositories/saved_items_repository.dart, ../../domain/saved_verse.dart, entities/saved_item.dart (+28 more)

### Community 4 - "Verse Gap Game Logic"
Cohesion: 0.05
Nodes (40): GapQuestion get, verseGapsProvider, advanced, answer, _basePoints, build, copyWith, correctCount (+32 more)

### Community 5 - "Passage Reference Parsing"
Cohesion: 0.05
Nodes (39): ../../bible/domain/bible_books.dart, abbreviated, _abbreviations, accented, book, buffer, chapter, contains (+31 more)

### Community 6 - "Verse Search Index"
Cohesion: 0.05
Nodes (40): _, _edgePunctuationPattern, empty, entries, folded, highlights, includes, indexBookVerses (+32 more)

### Community 7 - "Desktop Plugin Registration"
Cohesion: 0.06
Nodes (28): Any, Cocoa, Flutter, flutter_local_notifications, flutter_tts, FlutterAppDelegate, FlutterMacOS, FlutterPluginRegistry (+20 more)

### Community 8 - "Strong's Verse View"
Cohesion: 0.07
Nodes (33): build, GamesHubPage, _look, _searchByNumber, code, entry, _EntryBody, _Undefined (+25 more)

### Community 9 - "True/False Game Logic"
Cohesion: 0.06
Nodes (37): AutoDisposeAsyncNotifier, game_providers.dart, GameSummary get, trueFalseStatementsProvider, _advance, answer, answeredTrue, build (+29 more)

### Community 10 - "Service Point Editor"
Cohesion: 0.06
Nodes (36): ../../domain/passage_reference.dart, createState, current, currentKey, _debounce, dispose, _goToPoint, hint (+28 more)

### Community 11 - "Rosco Game Logic"
Cohesion: 0.06
Nodes (37): roscoRoundsProvider, answer, any, _articles, build, copyWith, correctCount, current (+29 more)

### Community 12 - "Book Order Game Logic"
Cohesion: 0.06
Nodes (35): AutoDisposeNotifier, bookOrderBooksPerSet, BookOrderController, bookOrderLives, bookOrderSetsPerRound, BookOrderState, build, completedSets (+27 more)

### Community 13 - "Bible Book Reader"
Cohesion: 0.06
Nodes (34): book, bookName, _buildItems, _buildVerse, _chapter, createState, dispose, hasNext (+26 more)

### Community 14 - "Games Content Tests"
Cohesion: 0.07
Nodes (30): package:vivo_manantial/core/utils/bible_verse_parser.dart, package:vivo_manantial/core/utils/text_normalizer.dart, package:vivo_manantial/features/bible/data/datasources/bible_local_data_source.dart, package:vivo_manantial/features/bible/data/repositories/bible_repository_impl.dart, package:vivo_manantial/features/bible/domain/bible_books.dart, package:vivo_manantial/features/bible/domain/bible_reference_parser.dart, package:vivo_manantial/features/bible/domain/entities/bible_verse.dart, package:vivo_manantial/features/bible/domain/verse_search.dart (+22 more)

### Community 15 - "Project Config & Assets"
Cohesion: 0.07
Nodes (32): Dart analyzer lint configuration (flutter_lints), Strong's entry record format (code|original|transliteration|glosses), Spanish glosses and transliteration for Greek lexemes, Strong's concordance index (pipe-delimited lexicon), iOS launch screen assets customization, APPLY_STANDARD_SETTINGS (Linux), Linux runner build (GTK3, cxx_std_14), Linux relocatable bundle install step (+24 more)

### Community 16 - "Order of Service UI"
Cohesion: 0.07
Nodes (31): _addMoment, book, _BookTitle, build, _confirmDelete, _controller, createState, dispose (+23 more)

### Community 17 - "Pulpit Presentation Mode"
Cohesion: 0.07
Nodes (29): Alignment, alignment, _chromeVisible, createState, dispose, _EdgeHint, _fontSize, _go (+21 more)

### Community 18 - "Rosco Game UI"
Cohesion: 0.07
Nodes (29): ConsumerState, ConsumerStatefulWidget, BibleSearchPage, _BibleSearchPageState, build, verseSearchIndexProvider, build, clue (+21 more)

### Community 19 - "Notes Section Tests"
Cohesion: 0.07
Nodes (27): AppBar, package:vivo_manantial/features/expositor/presentation/pages/expositor_detail_page.dart, package:vivo_manantial/features/lessons/presentation/pages/lesson_detail_page.dart, package:vivo_manantial/features/notes/presentation/providers/notes_providers.dart, package:vivo_manantial/features/notes/presentation/widgets/notes_section.dart, package:vivo_manantial/shared/widgets/missing_content.dart, main, prefs (+19 more)

### Community 20 - "Strong's Data Layer"
Cohesion: 0.08
Nodes (27): ../../data/datasources/strong_local_data_source.dart, ../../data/repositories/strong_repository_impl.dart, ../datasources/strong_local_data_source.dart, ../../domain/entities/strong_entry.dart, ../../domain/entities/strong_index_entry.dart, ../../domain/repositories/strong_repository.dart, _cachedBook, _cachedLines (+19 more)

### Community 21 - "App Routing"
Cohesion: 0.07
Nodes (28): ../features/bible/presentation/pages/bible_search_page.dart, ../features/bible/presentation/pages/book_reader_page.dart, ../features/bible/presentation/pages/book_selector_page.dart, ../features/expositor/domain/entities/expositor_class.dart, ../features/expositor/presentation/pages/expositor_detail_page.dart, ../features/expositor/presentation/pages/expositor_list_page.dart, ../features/favorites/presentation/pages/saved_items_page.dart, ../features/games/domain/entities/game_mode.dart (+20 more)

### Community 22 - "Service Item Model"
Cohesion: 0.07
Nodes (28): block, blocks, buffer, citationText, copyWith, id, item, key (+20 more)

### Community 23 - "Game Profile & Scoring"
Cohesion: 0.07
Nodes (27): game_mode.dart, accuracy, afterRound, answered, bestScore, copyWith, correct, dailyChallengeDay (+19 more)

### Community 24 - "Shared UI Widgets"
Cohesion: 0.07
Nodes (23): build, StrongSourceNote, archivedCount, ArchiveToggleButton, build, onChanged, showingArchive, build (+15 more)

### Community 25 - "Bible Audio Playback"
Cohesion: 0.08
Nodes (26): @immutable, ../../../../core/services/tts_service.dart, BibleAudioController, BibleAudioSpeed, BibleAudioState, BibleAudioStatus, copyWith, currentIndex (+18 more)

### Community 26 - "Expositor Class Detail"
Cohesion: 0.09
Nodes (24): ../../../bible/presentation/widgets/bible_reference_text.dart, ../../core/services/share_service.dart, ../../../favorites/presentation/widgets/save_button.dart, build, classId, expositorClass, ExpositorDetailPage, initialClass (+16 more)

### Community 27 - "Verse Learning Panel"
Cohesion: 0.08
Nodes (24): ../../../favorites/domain/saved_verse.dart, ../../../favorites/presentation/providers/saved_items_providers.dart, BibleVerse, book, chapter, number, reference, text (+16 more)

### Community 28 - "Service Editor Tests"
Cohesion: 0.08
Nodes (23): bibleReaderRoute, path, verse, package:vivo_manantial/features/service/domain/entities/service_item.dart, package:vivo_manantial/features/service/domain/entities/service_order.dart, package:vivo_manantial/features/service/domain/passage_reference.dart, package:vivo_manantial/features/service/domain/service_sheet.dart, package:vivo_manantial/features/service/presentation/pages/service_point_editor_page.dart (+15 more)

### Community 29 - "Trivia Game UI"
Cohesion: 0.08
Nodes (26): build, _category, CategoryTagChip, color, _config, controller, createState, daily (+18 more)

### Community 30 - "Order of Service State"
Cohesion: 0.08
Nodes (25): ../../data/datasources/service_order_local_data_source.dart, ../../data/repositories/service_order_repository_impl.dart, ServiceBook, add, build, byKey, clear, _commit (+17 more)

### Community 31 - "Hymn Detail View"
Cohesion: 0.08
Nodes (25): Hymn get, createState, dispose, fontSize, _goToHymn, _heading, hymn, HymnDetailPage (+17 more)

### Community 32 - "Hymn Actions Sheet"
Cohesion: 0.10
Nodes (24): _DailyVerseActions, SavedItem, build, _removeWithUndo, isSavedProvider, savedItemsProvider, build, item (+16 more)

### Community 33 - "Study Layout Shell"
Cohesion: 0.08
Nodes (24): build, child, confirmLeaveGame, enabled, fallbackLocation, false, GameBackButton, guarded (+16 more)

### Community 34 - "Libro 1 Samuel (Strong)"
Cohesion: 0.11
Nodes (25): Enoc (H2585) y Matusalen (H4968), Genealogia desde Adan (H121) hasta Noe (H5146), 1 Cronicas (texto con Strong), Abisag sunamita (H49 / H7767), 1 Reyes (texto con Strong), Vejez de David y sucesion al trono (H4428), Ana (H2584) y Penina (H6444), Elcana de Ramataim (H511 / H7413) (+17 more)

### Community 35 - "Strong's Code Model"
Cohesion: 0.08
Nodes (22): date_utils.dart, lines, matches, parseBibleVerseLines, ParsedVerseLine, _verseLinePattern, contentId, _idUnsafe (+14 more)

### Community 36 - "Archive Toggle Tests"
Cohesion: 0.08
Nodes (21): ContentRow, package:flutter_test/flutter_test.dart, package:vivo_manantial/core/utils/content_id.dart, package:vivo_manantial/core/utils/date_utils.dart, package:vivo_manantial/features/expositor/presentation/pages/expositor_list_page.dart, package:vivo_manantial/features/favorites/domain/entities/saved_item.dart, package:vivo_manantial/features/favorites/domain/saved_verse.dart, package:vivo_manantial/features/lessons/presentation/pages/lesson_list_page.dart (+13 more)

### Community 37 - "Games Restart Tests"
Cohesion: 0.11
Nodes (20): package:flutter_riverpod/flutter_riverpod.dart, package:shared_preferences/shared_preferences.dart, package:vivo_manantial/features/bible/presentation/pages/book_selector_page.dart, package:vivo_manantial/features/games/presentation/providers/rosco_controller.dart, package:vivo_manantial/features/games/presentation/providers/trivia_controller.dart, package:vivo_manantial/features/games/presentation/providers/true_false_controller.dart, package:vivo_manantial/features/games/presentation/providers/verse_gap_controller.dart, package:vivo_manantial/features/settings/presentation/providers/settings_providers.dart (+12 more)

### Community 38 - "Service Order Persistence"
Cohesion: 0.09
Nodes (21): ../datasources/service_order_local_data_source.dart, ../../domain/entities/service_order.dart, ../../domain/repositories/service_order_repository.dart, ../entities/service_order.dart, _currentKey, _foldLegacyPassages, _legacyKey, _migrateOrEmpty (+13 more)

### Community 39 - "Strong's Dictionary View"
Cohesion: 0.10
Nodes (23): build, build, code, createState, _DictionaryIntro, dispose, _ExampleRow, _examples (+15 more)

### Community 40 - "Notes Section Widget"
Cohesion: 0.09
Nodes (23): noteProvider, notesProvider, build, contentKey, _controller, createState, didUpdateWidget, dispose (+15 more)

### Community 41 - "Strong's Asset Builder"
Cohesion: 0.13
Nodes (23): align(), align_block(), build_dictionary(), build_verses(), check_separators(), clean(), main(), Turns the two Strong's SQLite modules into the flat assets the app reads. The… (+15 more)

### Community 42 - "Reading Plan Card"
Cohesion: 0.10
Nodes (21): ../../../bible/presentation/widgets/reading_plan_card.dart, ../../../daily_verse/presentation/widgets/daily_verse_card.dart, ../../domain/bible_reader_route.dart, ../../../games/presentation/widgets/daily_challenge_card.dart, _recordPosition, _BookRow, readingPositionProvider, bookSummaryProvider (+13 more)

### Community 43 - "Bible Text Data Source"
Cohesion: 0.12
Nodes (18): ../../../../core/errors/app_exceptions.dart, ../../../../core/utils/bible_verse_parser.dart, ../../../../core/utils/content_id.dart, dart:convert, ../../domain/entities/lesson.dart, _assetPathOf, BibleLocalDataSource, evictBook (+10 more)

### Community 44 - "Linux Desktop Shell"
Cohesion: 0.11
Nodes (18): FlPluginRegistry, GApplication, gboolean, gchar, GObject, GtkApplication, fl_register_plugins(), main() (+10 more)

### Community 45 - "Home Quick Access Grid"
Cohesion: 0.10
Nodes (19): Color?, IconData, AppPalette, label, seedColor, badge, _Destination, icon (+11 more)

### Community 46 - "Splash Gate"
Cohesion: 0.10
Nodes (20): Animation, AnimationController, bottom, build, child, _controller, createState, dispose (+12 more)

### Community 47 - "Libro Efesios (Strong)"
Cohesion: 0.17
Nodes (21): Gracia (G5485), Codigos Strong griegos (prefijo G) del Nuevo Testamento, Jesucristo (G2424, G5547), Epistola a los Efesios (texto con Strong), Pablo apostol (G3972), Predestinacion y eleccion antes de la fundacion del mundo (G4309), Filemon, colaborador (G5371), La iglesia que esta en tu casa (G1577) (+13 more)

### Community 48 - "Hymn Picker Sheet"
Cohesion: 0.10
Nodes (19): ../../../../core/utils/text_normalizer.dart, build, _controller, createState, currentNumber, dispose, hymn, _HymnCell (+11 more)

### Community 49 - "Bible Providers"
Cohesion: 0.13
Nodes (20): ../../data/datasources/bible_local_data_source.dart, ../../data/datasources/reader_prefs_local_data_source.dart, ../../data/repositories/bible_repository_impl.dart, build, setSpeed, bibleRepositoryProvider, build, decrease (+12 more)

### Community 50 - "Date Utils"
Cohesion: 0.10
Nodes (20): archived, ArchiveSplit, current, day, dayOfYear, dayOfYearIndex, hashCode, isBefore (+12 more)

### Community 51 - "Libro 1 Corintios (Strong)"
Cohesion: 0.19
Nodes (20): Gracia y paz (G5485 / G1515), Iglesia de Dios en Corinto (G1577 / G2882), 1 Corintios (texto con Strong), Pablo (G3972), Formula de salutacion paulina (remitente, destinatario, gracia y paz), Iglesia de los tesalonicenses (G2331), 1 Tesalonicenses (texto con Strong), Macedonia (G3109) y Acaya (G882) (+12 more)

### Community 52 - "Reader Chrome"
Cohesion: 0.10
Nodes (19): actions, build, eyebrow, icon, label, nextTooltip, onDecrease, onIncrease (+11 more)

### Community 53 - "Notification Service"
Cohesion: 0.11
Nodes (18): AndroidFlutterLocalNotificationsPlugin, FlutterLocalNotificationsPlugin, IOSFlutterLocalNotificationsPlugin, _baseId, cancelDailyVerse, _channelDescription, _channelId, _channelName (+10 more)

### Community 54 - "Libro Daniel (Strong)"
Cohesion: 0.15
Nodes (19): Daniel / Beltsasar (H1840, H1095), Deportacion de Juda y servicio en la corte extranjera, Libro de Daniel (texto con Strong), Nabucodonosor rey de Babilonia (H5019), Ciro rey de Persia (H3566, H6539), Jerusalen (H3389), Libro de Esdras (texto con Strong), Ezequiel hijo de Buzi, sacerdote (H3168) (+11 more)

### Community 55 - "Service Point Editor Page"
Cohesion: 0.11
Nodes (17): ../../../bible/domain/entities/bible_verse.dart, ../../../bible/presentation/providers/bible_providers.dart, ../../domain/entities/service_item.dart, build, build, _OrderStrip, _remove, _resolveCitations (+9 more)

### Community 56 - "Service Order"
Cohesion: 0.11
Nodes (18): dart:math, copyWith, currentId, defaultOrderName, empty, id, items, _months (+10 more)

### Community 57 - "Expositor Providers"
Cohesion: 0.12
Nodes (16): ../../data/datasources/expositor_local_data_source.dart, ../../data/repositories/expositor_repository_impl.dart, ../datasources/expositor_local_data_source.dart, ../../domain/entities/expositor_class.dart, ../../domain/repositories/expositor_repository.dart, ../entities/expositor_class.dart, ExpositorLocalDataSource, _dataSource (+8 more)

### Community 58 - "Service Sheet Pdf"
Cohesion: 0.11
Nodes (18): ../../domain/service_sheet.dart, buildServiceSheetPdf, document, formatted, _header, lines, _months, _outlineLine (+10 more)

### Community 59 - "Home Greeting"
Cohesion: 0.12
Nodes (18): ../../../games/presentation/providers/game_providers.dart, _ProfileCard, _finish, gameProfileProvider, _finish, _finish, _finish, _finish (+10 more)

### Community 60 - "Answer Option Tile"
Cohesion: 0.11
Nodes (16): ../../core/theme/app_theme.dart, AnswerOptionState, AnswerOptionTile, build, gameCorrectColor, gameWrongColor, label, of (+8 more)

### Community 61 - "Lesson Providers"
Cohesion: 0.12
Nodes (15): ../../data/datasources/lesson_local_data_source.dart, ../../data/repositories/lesson_repository_impl.dart, ../datasources/lesson_local_data_source.dart, ../../domain/repositories/lesson_repository.dart, ../entities/lesson.dart, LessonLocalDataSource, _dataSource, getAll (+7 more)

### Community 62 - "Reading Progress Providers"
Cohesion: 0.13
Nodes (17): ../../data/datasources/read_chapters_local_data_source.dart, BookSummary, build, clearBook, formatPercent, isRead, prefix, read (+9 more)

### Community 63 - "Settings Local Data Source"
Cohesion: 0.11
Nodes (17): _dailyVerseEnabledKey, _dailyVerseHourKey, _dailyVerseMinuteKey, _fontScaleKey, _paletteKey, _prefs, readDailyVerseEnabled, readDailyVerseHour (+9 more)

### Community 64 - "Win32 Window"
Cohesion: 0.18
Nodes (14): Point, Size, wchar_t, Scale(), Create, Destroy, UpdateTheme, Win32Window::Win32Window() (+6 more)

### Community 65 - "Libro 1 Reyes (texto)"
Cohesion: 0.15
Nodes (17): 1 Reyes (libro, id 11), Adonías hijo de Haguit (usurpación del trono), Betsabé, madre de Salomón, David (rey viejo y avanzado en días), Natán el profeta, Salomón, 1 Samuel (libro, id 9), Ana, mujer estéril que ora en Silo (+9 more)

### Community 66 - "Book Selector Page"
Cohesion: 0.12
Nodes (16): bible_search_page.dart, book, _BookList, books, createState, dispose, _FullTextSearchRow, _isSearching (+8 more)

### Community 67 - "Notification Providers"
Cohesion: 0.15
Nodes (16): ../../../../core/services/notification_service.dart, ../../../daily_verse/domain/entities/daily_verse.dart, ../../../daily_verse/presentation/providers/daily_verse_providers.dart, NotificationService, allDailyVersesProvider, NotificationPreference, build, _notificationBody (+8 more)

### Community 68 - "Daily Verse Providers"
Cohesion: 0.13
Nodes (15): ../../core/utils/date_utils.dart, ../../data/datasources/daily_verse_local_data_source.dart, ../../data/repositories/daily_verse_repository_impl.dart, ../datasources/daily_verse_local_data_source.dart, ../../domain/entities/daily_verse.dart, ../../domain/repositories/daily_verse_repository.dart, DailyVerseLocalDataSource, DailyVerseRepositoryImpl (+7 more)

### Community 69 - "Text Normalizer"
Cohesion: 0.12
Nodes (16): dart:typed_data, _accented, _caseOffset, foldForSearch, _foldTable, fromCharCodes, haystack, matchesQuery (+8 more)

### Community 70 - "Hymn Repository Impl"
Cohesion: 0.13
Nodes (14): ../../data/datasources/hymn_local_data_source.dart, ../../data/repositories/hymn_repository_impl.dart, ../datasources/hymn_local_data_source.dart, ../../domain/entities/hymn.dart, ../../domain/repositories/hymn_repository.dart, ../entities/hymn.dart, HymnLocalDataSource, _dataSource (+6 more)

### Community 71 - "Answer Review"
Cohesion: 0.12
Nodes (16): double get, int get, accuracy, answered, correct, correctAnswer, explanation, givenAnswer (+8 more)

### Community 72 - "Lesson List Page"
Cohesion: 0.13
Nodes (16): build, createState, dispose, _emptyResultsDescription, LessonListPage, _LessonListPageState, _matches, _monthYear (+8 more)

### Community 73 - "Icon"
Cohesion: 0.19
Nodes (16): Vivo Manantial App Launcher Icon, Absent Water/Spring Motif Despite "Manantial" Name, Light Blue Sky Field, Wordmark: IGLESIA PENTECOSTAL NACIENTE, Circular Seal / Badge Composition, Dawn / Nascent Beginning Symbolism ("Naciente"), Devotional Magazine Brand (Revista) Behind the App, Divine Light Breaking Through Clouds (+8 more)

### Community 74 - "Game Providers"
Cohesion: 0.13
Nodes (15): ../../data/datasources/game_content_local_data_source.dart, ../../data/datasources/game_profile_local_data_source.dart, ../../data/repositories/game_content_repository_impl.dart, ../../data/repositories/game_profile_repository_impl.dart, GameProfile, build, gameContentRepositoryProvider, GameProfileController (+7 more)

### Community 75 - "Tts Service"
Cohesion: 0.12
Nodes (15): FlutterTts, _configured, _ensureConfigured, _fallbackLanguage, normalRate, _preferredLanguages, _resolveLanguage, setRate (+7 more)

### Community 76 - "Strong Reader Test Tests"
Cohesion: 0.12
Nodes (15): GoRoute, package:vivo_manantial/features/bible/presentation/widgets/verse_actions_sheet.dart, package:vivo_manantial/features/strong/presentation/pages/strong_dictionary_page.dart, package:vivo_manantial/features/strong/presentation/pages/strong_entry_page.dart, package:vivo_manantial/features/strong/presentation/pages/strong_verse_page.dart, package:vivo_manantial/shared/widgets/search_field.dart, main, prefs (+7 more)

### Community 77 - "Quiz Question"
Cohesion: 0.12
Nodes (15): answer, byId, category, difficulty, explanation, id, label, options (+7 more)

### Community 78 - "Rosco Round"
Cohesion: 0.12
Nodes (15): answer, byId, clue, id, items, letter, mode, name (+7 more)

### Community 79 - "Verse Anchor Test Tests"
Cohesion: 0.12
Nodes (15): Material, package:vivo_manantial/features/bible/domain/bible_reader_route.dart, RoundedRectangleBorder, container, _isOnScreen, main, _openReader, prefs (+7 more)

### Community 80 - "Flutter Window"
Cohesion: 0.13
Nodes (13): unique_ptr, DartProject, HWND, LPARAM, LRESULT, UINT, WPARAM, FlutterWindow (+5 more)

### Community 81 - "Libro 1 Corintios (texto)"
Cohesion: 0.18
Nodes (15): 1 Corintios (libro, id 46), Apolos, Corinto (iglesia de Dios en Corinto), Cristo crucificado / palabra de la cruz, Pablo (apóstol), Sabiduría de Dios frente a sabiduría humana, 2 Corintios (libro, id 47), Consolación en la tribulación (+7 more)

### Community 82 - "Libro Deuteronomio (texto)"
Cohesion: 0.17
Nodes (15): Horeb y el desierto de Cades-barnea, El Jordán y la tierra prometida, Declaración de la ley y el pacto, Libro de Deuteronomio (texto RVR, book_id 5), Moisés (discursos a Israel), Faraón y la opresión de Egipto, José en Egipto, Servidumbre de Israel en Egipto (+7 more)

### Community 83 - "Libro Esdras (texto)"
Cohesion: 0.13
Nodes (15): Ciro, rey de Persia, Libro de Esdras (texto RVR, book_id 15), Reedificación de la casa de Jehová en Jerusalén, Retorno del cautiverio de Babilonia, Zorobabel y los repatriados, Rey Asuero, Leyes irrevocables de Persia y de Media, Libro de Ester (texto RVR, book_id 17) (+7 more)

### Community 84 - "Libro Juan (texto)"
Cohesion: 0.20
Nodes (15): Gracia y verdad, Jesucristo, Juan el Bautista, Evangelio de Juan (libro 43), Moises (la ley dada por medio de Moises), El Verbo (Logos), Moises, Elisabet (+7 more)

### Community 85 - "Libro Lucas (Strong)"
Cohesion: 0.15
Nodes (15): Codificación Strong griega (palabra~G####), Variante anotada de assets/libros, Elisabet (G1665), Herodes, rey de Judea (G2264), Evangelio de Lucas (texto bíblico), Teófilo, destinatario del prólogo (G2321), Lucas anotado con numeración Strong, Zacarías el sacerdote (G2197) (+7 more)

### Community 86 - "Bible Reference Text"
Cohesion: 0.14
Nodes (14): ../../domain/bible_reference_parser.dart, BibleReferenceText, _BibleReferenceTextState, build, createState, dispose, _disposeRecognizers, _openReference (+6 more)

### Community 87 - "Service Sheet"
Cohesion: 0.13
Nodes (13): entities/service_item.dart, number, title, verses, citations, labels, _labelsIn, notes (+5 more)

### Community 88 - "Expositor List Page"
Cohesion: 0.15
Nodes (14): build, createState, dispose, _emptyResultsDescription, ExpositorListPage, _ExpositorListPageState, _matches, _monthYear (+6 more)

### Community 89 - "Libro Salmos (texto)"
Cohesion: 0.21
Nodes (14): Formato de tupla (libro, capitulo, versiculo, texto), Cautiverio de Juda, Lamentaciones (libro 25), Marcador de salto de linea poetico /n, La hija de Sion, Proverbios (libro 20), La Sabiduria personificada, El temor de Jehova, principio de la sabiduria (+6 more)

### Community 90 - "Libro Deuteronomio (Strong)"
Cohesion: 0.20
Nodes (14): Israel (H3478), Jehova (H3068), La ley declarada en Moab (H8451), Libro de Deuteronomio (texto con Strong), Moises (H4872), Formato de referencia capitulo:versiculo por linea, Habacuc el profeta (H2265), Libro de Habacuc (texto con Strong) (+6 more)

### Community 91 - "Bible Reference Parser"
Cohesion: 0.14
Nodes (13): bible_books.dart, BibleReference, BibleReferenceMatch, book, _bookAliases, chapter, end, findBibleReferences (+5 more)

### Community 92 - "Settings Providers"
Cohesion: 0.19
Nodes (13): ../../data/datasources/settings_local_data_source.dart, ../../data/repositories/settings_repository_impl.dart, ../../domain/entities/theme_preference.dart, ../../domain/repositories/settings_repository.dart, ThemePreference, _persist, build, setFontScale (+5 more)

### Community 93 - "Chapter Picker Sheet"
Cohesion: 0.15
Nodes (13): int?, bookProgressProvider, book, build, chapter, _ChapterCell, ChapterPickerSheet, currentChapter (+5 more)

### Community 94 - "Month Year Filter Button"
Cohesion: 0.15
Nodes (13): MonthYear, availableYears, build, createState, initial, MonthYearFilterButton, _MonthYearPickerDialog, _MonthYearPickerDialogState (+5 more)

### Community 95 - "Saved Items Page"
Cohesion: 0.15
Nodes (13): createState, _DismissBackground, _EmptySaved, _filter, _FilterChip, item, label, onSelected (+5 more)

### Community 96 - "Content Row"
Cohesion: 0.14
Nodes (13): build, CategoryTag, color, hintText, label, leading, onTap, SearchTrigger (+5 more)

### Community 97 - "Home Layout Test Tests"
Cohesion: 0.14
Nodes (13): package:vivo_manantial/features/expositor/domain/entities/expositor_class.dart, package:vivo_manantial/features/home/presentation/providers/home_providers.dart, package:vivo_manantial/features/home/presentation/widgets/home_greeting.dart, package:vivo_manantial/features/lessons/domain/entities/lesson.dart, _class, _lesson, main, prefs (+5 more)

### Community 98 - "Hymn Reader Test Tests"
Cohesion: 0.14
Nodes (13): package:vivo_manantial/features/hymnal/presentation/pages/hymn_detail_page.dart, package:vivo_manantial/features/hymnal/presentation/widgets/hymn_actions_sheet.dart, package:vivo_manantial/features/hymnal/presentation/widgets/hymn_picker_sheet.dart, package:vivo_manantial/shared/widgets/reader_chrome.dart, container, _lyricsFontSize, main, _openHymn (+5 more)

### Community 99 - "Win32 Window"
Cohesion: 0.20
Nodes (14): RECT, OnCreate, OnDestroy, HWND, Win32Window, child_content_, GetClientArea, OnCreate (+6 more)

### Community 100 - "Libro Efesios (texto)"
Cohesion: 0.17
Nodes (13): Éfeso (santos y fieles en Cristo Jesús), La iglesia como cuerpo bajo Cristo cabeza, Epístola a los Efesios (texto RVR, book_id 49), Pablo, apóstol de Jesucristo, Predestinación y elección en Cristo, El evangelio recibido por revelación, no de hombre, Las iglesias de Galacia, Epístola a los Gálatas (texto RVR, book_id 48) (+5 more)

### Community 101 - "Libro Jueces (texto)"
Cohesion: 0.21
Nodes (13): Caleb, Los cananeos, Jerusalen, Tribu de Juda, Libro de los Jueces (libro 7), Otoniel hijo de Cenaz, Jerusalen desolada, Jerusalen (+5 more)

### Community 102 - "Libro 1 Juan (Strong)"
Cohesion: 0.23
Nodes (13): Codigos Strong griegos (prefijo G, Nuevo Testamento), Jesucristo (G2424 / Cristo G5547), Comunion con el Padre y el Hijo (G2842), 1 Juan (texto con Strong), El Verbo de vida (G3056 / G2222), Andar en la verdad y en amor (G225 / G26), El anciano (G4245) y la senora elegida (G2959 / G1588), 2 Juan (texto con Strong) (+5 more)

### Community 103 - "Libro Eclesiastes (Strong)"
Cohesion: 0.17
Nodes (13): David, padre del Predicador (H1732), Libro de Eclesiastes (texto con Strong), El Predicador / Qohelet (H6953), Vanidad de vanidades / hebel (H1892), Asuero rey de Persia (H325), Libro de Ester (texto con Strong), Susa, capital del reino (H7800), Codigos Strong hebreos (prefijo H) del Antiguo Testamento (+5 more)

### Community 104 - "Libro Jueces (Strong)"
Cohesion: 0.15
Nodes (13): Formato cap:ver + tokens separados por tabulador, Juan anotado con numeración Strong, Ángeles que no guardaron su dignidad (G32), Jesucristo (G2424), Judas, siervo de Jesucristo (G2455), Epístola de Judas (texto bíblico), Judas anotado con numeración Strong, Cananeos y ferezeos (H3669 / H6522) (+5 more)

### Community 105 - "Section Heading"
Cohesion: 0.15
Nodes (11): AsyncValue, AsyncValueView, build, onRetry, value, actionLabel, build, onAction (+3 more)

### Community 106 - "Lesson Detail Page"
Cohesion: 0.22
Nodes (13): ConsumerWidget, readerFontSizeProvider, _ExpositorView, build, _HymnReader, build, HymnListPage, hymnListProvider (+5 more)

### Community 107 - "Main"
Cohesion: 0.17
Nodes (12): dart:async, features/settings/presentation/providers/notification_providers.dart, features/settings/presentation/providers/settings_providers.dart, features/splash/presentation/widgets/splash_gate.dart, SettingsPage, themeSettingsProvider, build, container (+4 more)

### Community 108 - "Notes Providers"
Cohesion: 0.19
Nodes (12): ../../data/datasources/notes_local_data_source.dart, ../../data/repositories/notes_repository_impl.dart, build, _commit, noteFor, NotesController, notesRepositoryProvider, remove (+4 more)

### Community 109 - "Game Profile Local Data Source"
Cohesion: 0.17
Nodes (11): ../datasources/game_profile_local_data_source.dart, ../../domain/entities/game_profile.dart, ../../domain/repositories/game_profile_repository.dart, GameProfileLocalDataSource, _prefs, _profileKey, read, write (+3 more)

### Community 110 - "Notes Local Data Source"
Cohesion: 0.17
Nodes (11): ../datasources/notes_local_data_source.dart, ../../domain/entities/note.dart, ../../domain/repositories/notes_repository.dart, _notesKey, NotesLocalDataSource, _prefs, readAll, writeAll (+3 more)

### Community 111 - "Game Summary View"
Cohesion: 0.15
Nodes (12): ../../domain/entities/answer_review.dart, game_hud.dart, AnswerReview, GameSummary, isRecord, mode, onPlayAgain, review (+4 more)

### Community 112 - "Tagged Verse Text"
Cohesion: 0.17
Nodes (12): ../../domain/entities/tagged_verse.dart, build, createState, dispose, _disposeRecognizers, fontSize, onTapWord, _recognizers (+4 more)

### Community 113 - "Home Providers"
Cohesion: 0.15
Nodes (12): ../../../expositor/domain/entities/expositor_class.dart, ../../../expositor/presentation/providers/expositor_providers.dart, ../../../lessons/domain/entities/lesson.dart, ../../../lessons/presentation/providers/lesson_providers.dart, classes, latest, latestDate, lessons (+4 more)

### Community 114 - "Bible Books"
Cohesion: 0.15
Nodes (12): bibleBooks, bibleChapterCounts, chapterCountOf, contains, label, newTestamentBooks, _newTestamentStart, oldTestamentBooks (+4 more)

### Community 115 - "Book Selector Page"
Cohesion: 0.21
Nodes (13): BookSelectorPage, _BookSelectorPageState, _SetupView, _SetupViewState, HymnPickerSheet, _HymnPickerSheetState, SplashGate, _SplashGateState (+5 more)

### Community 116 - "Saved Item"
Cohesion: 0.15
Nodes (12): body, id, key, label, route, savedAt, SavedItemType, subtitle (+4 more)

### Community 117 - "Game Hud"
Cohesion: 0.15
Nodes (12): build, color, emphasised, formatSeconds, GameHud, icon, label, leading (+4 more)

### Community 118 - "Print Service Sheet"
Cohesion: 0.15
Nodes (12): accented, buffer, date, day, downloadServiceSheet, messenger, month, plain (+4 more)

### Community 119 - "Strong Rows"
Cohesion: 0.17
Nodes (12): StrongEntryPage, strongEntryProvider, build, entry, isHebrew, lemma, LemmaTile, StrongIndexRow (+4 more)

### Community 120 - "Games Verse Link Test Tests"
Cohesion: 0.15
Nodes (12): package:vivo_manantial/features/bible/domain/repositories/bible_repository.dart, package:vivo_manantial/features/bible/presentation/providers/bible_providers.dart, package:vivo_manantial/features/games/domain/entities/answer_review.dart, package:vivo_manantial/features/games/domain/entities/game_mode.dart, package:vivo_manantial/features/games/presentation/widgets/game_summary_view.dart, package:vivo_manantial/features/games/presentation/widgets/verse_learning_panel.dart, buildSearchIndex, getVerses (+4 more)

### Community 121 - "Reveal Bar"
Cohesion: 0.17
Nodes (11): answer_option_tile.dart, actionLabel, build, explanation, gained, isCorrect, onAction, reference (+3 more)

### Community 122 - "Libro Daniel (texto)"
Cohesion: 0.20
Nodes (12): Babilonia y el cautiverio de Judá, Daniel (Beltsasar), Revelación e interpretación de sueños, Libro de Daniel (texto RVR, book_id 27), Nabucodonosor, rey de Babilonia, Ananías, Misael y Azarías (Sadrac, Mesac, Abed-nego), Búsqueda de la sabiduría debajo del sol, Deportación del rey Joaquín y los cautivos (+4 more)

### Community 123 - "Libro Rut (texto)"
Cohesion: 0.20
Nodes (12): Abraham, El rey David, Deportacion a Babilonia, Genealogia de Jesucristo, Evangelio de Mateo (libro 40), Salomon hijo de David, Belen de Juda, Elimelec (+4 more)

### Community 124 - "Libro 1 Pedro (Strong)"
Cohesion: 0.18
Nodes (12): Expatriados de la dispersion: Ponto, Galacia, Capadocia, Asia, Bitinia, Herencia incorruptible reservada en los cielos (G2817), 1 Pedro (texto con Strong), Pedro apostol (G4074), Sana doctrina frente a fabulas y genealogias (G1319 / G3454), Enganadores y el anticristo (G4108 / G500), 2 Pedro (texto con Strong), Testimonio ocular en el monte santo (G3735 / G3168) (+4 more)

### Community 125 - "Libro Malaquias (Strong)"
Cohesion: 0.18
Nodes (12): Codificación Strong hebrea (palabra~H####), Edom (H123), Jacob amado y Esaú aborrecido (H3290 / H6215), Jehová de los ejércitos (H3068 / H6635), Malaquías (texto bíblico), Malaquías, el profeta (H4401), Malaquías anotado con numeración Strong, Año segundo de Darío (H1867) (+4 more)

### Community 126 - "Libro Miqueas (Strong)"
Cohesion: 0.17
Nodes (12): Judá en cautiverio (H3063 / H7628), Jerusalén (H3389), Miqueas (texto bíblico), Miqueas de Moreset (H4320), Fórmula: palabra de Jehová vino a (H1697), Samaria (H8111), Miqueas anotado con numeración Strong, Remanente de la cautividad (H7628) (+4 more)

### Community 127 - "Libro Levitico (Strong)"
Cohesion: 0.18
Nodes (12): Aarón y los sacerdotes (H175 / H3548), Holocausto y ofrenda (H5930 / H7133), Levítico (texto bíblico), Moisés (H4872), Tabernáculo de reunión (H168 / H4150), Levítico anotado con numeración Strong, Aarón (H175), Censo de la congregación por tribus (H5712 / H4294) (+4 more)

### Community 128 - "Libro Santiago (Strong)"
Cohesion: 0.17
Nodes (12): Proverbios (texto bíblico), Sabiduría y doctrina (H2451 / H4148), Salomón hijo de David (H8010 / H1732), Proverbios anotado con numeración Strong, Obediencia a la fe (G4102), Romanos (texto bíblico), Romanos anotado con numeración Strong, Las doce tribus en la dispersión (G1427 / G5443) (+4 more)

### Community 129 - "Daily Verse Card"
Cohesion: 0.18
Nodes (11): ../../../bible/domain/bible_reference_parser.dart, ../../../favorites/domain/entities/saved_item.dart, todayVerseProvider, build, _confirm, DailyVerseCard, _savedItem, _shareText (+3 more)

### Community 130 - "Game Content Local Data Source"
Cohesion: 0.17
Nodes (11): ../../domain/entities/rosco_round.dart, ../../domain/entities/true_false_statement.dart, loadQuizQuestions, loadRoscoRounds, loadTrueFalseStatements, loadVerseGaps, _questionsAsset, _roscoAsset (+3 more)

### Community 131 - "Strong Definition Text"
Cohesion: 0.17
Nodes (11): ../../domain/strong_code.dart, build, createState, _crossReference, dispose, _disposeRecognizers, _plainSpans, _recognizer (+3 more)

### Community 132 - "Utils"
Cohesion: 0.24
Nodes (9): _In_, _In_opt_, vector, wWinMain(), string, wchar_t, CreateAndAttachConsole(), GetCommandLineArguments() (+1 more)

### Community 133 - "App Theme"
Cohesion: 0.17
Nodes (11): AppTheme, dark, light, pageBackground, panelBackground, radius, radiusSmall, scriptureFontFallback (+3 more)

### Community 134 - "Reader Prefs Local Data Source"
Cohesion: 0.17
Nodes (11): _fontSizeKey, _lastBookKey, _lastChapterKey, _prefs, ReaderPrefsLocalDataSource, readFontSize, readSpeechRate, _speechRateKey (+3 more)

### Community 135 - "Book Reader Page"
Cohesion: 0.21
Nodes (12): BookReaderPage, _BookReaderPageState, build, _buildHeader, _ChapterEndCard, _goToChapter, _NarrationBar, _toggleRead (+4 more)

### Community 136 - "Verse Gap"
Cohesion: 0.17
Nodes (11): blank, distractors, id, maskVerse, match, reference, replaceRange, start (+3 more)

### Community 137 - "Settings Page"
Cohesion: 0.20
Nodes (11): build, _DailyVerseReminder, NotificationPreferenceTime, onTap, palette, _PaletteSwatch, _pickTime, selected (+3 more)

### Community 138 - "Tagged Verse"
Cohesion: 0.17
Nodes (11): book, chapter, code, isTagged, number, reference, StrongWord, TaggedVerse (+3 more)

### Community 139 - "Libro 1 Juan (texto)"
Cohesion: 0.24
Nodes (11): 1 Juan (libro, id 62), Amor fraternal como señal de los hijos de Dios, El anticristo y los muchos anticristos, Jesucristo el justo, propiciación por los pecados, Dios es luz: andar en luz frente a tinieblas, El Verbo de vida / vida eterna manifestada, 2 Juan (libro, id 63), Andar en la verdad y en el amor (+3 more)

### Community 140 - "Libro 1 Timoteo (texto)"
Cohesion: 0.22
Nodes (11): Timoteo, 1 Timoteo (libro, id 54), Pablo, apóstol por mandato de Dios, Sana doctrina frente a fábulas y genealogías interminables, Timoteo, verdadero hijo en la fe, Uso legítimo de la ley, 2 Timoteo (libro, id 55), Guardar el buen depósito / forma de las sanas palabras (+3 more)

### Community 141 - "Bible Repository Impl"
Cohesion: 0.18
Nodes (10): ../datasources/bible_local_data_source.dart, ../../domain/bible_books.dart, ../../domain/entities/bible_verse.dart, ../../domain/repositories/bible_repository.dart, BibleRepositoryImpl, buildSearchIndex, _dataSource, getVerses (+2 more)

### Community 142 - "Game Content Repository Impl"
Cohesion: 0.18
Nodes (10): ../datasources/game_content_local_data_source.dart, ../../domain/entities/quiz_question.dart, ../../domain/entities/verse_gap.dart, ../../domain/repositories/game_content_repository.dart, GameContentLocalDataSource, _dataSource, getQuizQuestions, getRoscoRounds (+2 more)

### Community 143 - "Game Content Repository"
Cohesion: 0.18
Nodes (10): ../entities/quiz_question.dart, ../entities/rosco_round.dart, ../entities/true_false_statement.dart, ../entities/verse_gap.dart, GameContentRepositoryImpl, GameContentRepository, getQuizQuestions, getRoscoRounds (+2 more)

### Community 144 - "Searchable Number Dialog"
Cohesion: 0.20
Nodes (10): build, _controller, createState, dispose, label, SearchableNumberDialog, _SearchableNumberDialogState, show (+2 more)

### Community 145 - "Manifest"
Cohesion: 0.18
Nodes (10): background_color, description, display, icons, name, orientation, prefer_related_applications, short_name (+2 more)

### Community 146 - "Libro Abdias (texto)"
Cohesion: 0.22
Nodes (10): Abdías (libro, id 31), Edom, objeto de la visión de juicio, Monte de Esaú, Jacob / hijos de Judá y Jerusalén agraviados, Soberbia del corazón que precede a la caída, Amós (libro, id 30), Amós, pastor de Tecoa, Oráculos 'por tres pecados y por el cuarto' contra Damasco, Gaza, Tiro y Edom (+2 more)

### Community 147 - "Libro Filemon (texto)"
Cohesion: 0.27
Nodes (10): Filemón, colaborador y anfitrión de la iglesia en su casa, Epístola a Filemón (texto RVR, book_id 57), Onésimo, el esclavo recibido como hermano, Pablo, prisionero de Jesucristo, Timoteo (co-remitente), Filipos, con sus obispos y diáconos, Gozo y progreso del evangelio en las prisiones, Epístola a los Filipenses (texto RVR, book_id 50) (+2 more)

### Community 148 - "Libro Malaquias (texto)"
Cohesion: 0.29
Nodes (10): Aaron y sus hijos los sacerdotes, Holocausto y ofrendas, Levitico (libro 3), Tabernaculo de reunion, Esau y Jacob / Edom, Malaquias (libro 39), El profeta Malaquias, Pacto de Levi (+2 more)

### Community 149 - "Libro Salmos (Strong)"
Cohesion: 0.20
Nodes (10): Lamentaciones (texto bíblico), Marcador poético /n de salto de línea, Sion, la ciudad desolada (H6726), Lamentaciones anotado con numeración Strong, Marcador poético /n de salto de línea, Bienaventurado el varón (H835), Ley de Jehová (H8451 / H3068), Salmos (texto bíblico) (+2 more)

### Community 150 - "Settings Repository Impl"
Cohesion: 0.20
Nodes (9): ../datasources/settings_local_data_source.dart, ../../domain/entities/notification_preference.dart, SettingsLocalDataSource, _dataSource, load, loadNotifications, _parseThemeMode, save (+1 more)

### Community 151 - "Strong Entry"
Cohesion: 0.20
Nodes (9): code, definition, isHebrew, languageLabel, lemma, pronunciation, renderings, StrongEntry (+1 more)

### Community 152 - "Chapter End Prompt Test Tests"
Cohesion: 0.20
Nodes (9): package:vivo_manantial/features/bible/presentation/pages/book_reader_page.dart, package:vivo_manantial/features/bible/presentation/providers/reading_progress_providers.dart, container, main, _openReader, prefs, pumpWidget, runAsync (+1 more)

### Community 153 - "Win32 Window"
Cohesion: 0.36
Nodes (10): HWND, LPARAM, LRESULT, UINT, WPARAM, EnableFullDpiSupportIfAvailable(), GetHandle, GetThisFromHandle (+2 more)

### Community 154 - "Libro 2 Reyes (texto)"
Cohesion: 0.22
Nodes (9): Sufrimiento probado como el oro / padecer haciendo el bien, 2 Reyes (libro, id 12), Baal-zebub, dios de Ecrón (consulta idolátrica), Elías tisbita, Fuego del cielo como validación del varón de Dios, Ocozías rey de Samaria, Samaria, El día del Señor y su manifestación en llama de fuego (+1 more)

### Community 155 - "Libro 1 Tesalonicenses (texto)"
Cohesion: 0.28
Nodes (9): 1 Tesalonicenses (libro, id 52), Esperar de los cielos a su Hijo / esperanza en la venida, Pablo, Silvano, Iglesia de los tesalonicenses (Macedonia y Acaya), 2 Tesalonicenses (libro, id 53), Pablo, Silvano (+1 more)

### Community 156 - "Libro Colosenses (texto)"
Cohesion: 0.22
Nodes (9): Timoteo, el hermano, Conocimiento de Dios y del Señor Jesucristo, Cadena de virtudes: fe, virtud, conocimiento, dominio propio, paciencia, piedad, amor, Colosenses (libro, id 51), Colosas (santos y fieles hermanos en Cristo), Conocimiento de la voluntad de Dios en toda sabiduría espiritual, Epafras, fiel ministro de Cristo, Pablo (+1 more)

### Community 157 - "Libro Cantares (texto)"
Cohesion: 0.22
Nodes (9): Gabaón y el tabernáculo de reunión, Jerusalén y el arca de Dios, Petición de sabiduría y ciencia para gobernar, Salomón hijo de David, Cantares (libro, id 22), Marcador de salto de línea poético '/n' dentro del texto del versículo, Hijas de Jerusalén (coro), La amada morena, hermosa entre las mujeres (+1 more)

### Community 158 - "Libro Isaias (texto)"
Cohesion: 0.22
Nodes (9): Isaías hijo de Amoz, Judá y Jerusalén bajo Uzías, Jotam, Acaz y Ezequías, Libro de Isaías (texto RVR, book_id 23), Rechazo del sacrificio vacío frente a la justicia social, El Santo de Israel, El día de Jehová, Joel hijo de Petuel, Libro de Joel (texto RVR, book_id 29) (+1 more)

### Community 159 - "Libro Zacarias (texto)"
Cohesion: 0.31
Nodes (9): El angel Gabriel, Evangelio de Lucas (libro 42), Teofilo (destinatario), Zacarias el sacerdote, El angel de Jehova, Ano segundo de Dario, Zacarias (libro 38), Vision de los caballos entre los mirtos (+1 more)

### Community 160 - "Libro Sofonias (texto)"
Cohesion: 0.28
Nodes (9): Jehova celoso y vengador, Nahum (libro 34), Nahum de Elcos, Ninive, Restos de Baal y Milcom, El dia de Jehova, Josias rey de Juda, Sofonias (libro 36) (+1 more)

### Community 161 - "Libro Romanos (texto)"
Cohesion: 0.31
Nodes (9): Evangelio de Dios, Los santos en Roma, Romanos (libro 45), Obediencia a la fe en todas las naciones, Pablo, apostol, Creta, Tito (libro 56), Pablo, apostol de Jesucristo (+1 more)

### Community 162 - "Note"
Cohesion: 0.22
Nodes (8): DateTime, contentKey, copyWith, Note, text, toJson, tryFromJson, updatedAt

### Community 163 - "Settings Repository"
Cohesion: 0.22
Nodes (8): ../entities/notification_preference.dart, ../entities/theme_preference.dart, SettingsRepositoryImpl, load, loadNotifications, save, saveNotifications, SettingsRepository

### Community 164 - "Verse Actions Sheet"
Cohesion: 0.31
Nodes (9): build, VerseActionsSheet, _OrdersSheet, initState, isInServiceProvider, serviceOrderProvider, AddToServiceButton, build (+1 more)

### Community 165 - "Expositor Class"
Cohesion: 0.22
Nodes (8): centralTruth, classReading, date, ExpositorClass, goldenText, id, points, title

### Community 166 - "Missing Content"
Cohesion: 0.25
Nodes (7): app_back_button.dart, build, fallbackLocation, LoadingScaffold, message, MissingContent, title

### Community 167 - "Libro 1 Pedro (texto)"
Cohesion: 0.32
Nodes (8): 1 Pedro (libro, id 60), Expatriados de la dispersión (Ponto, Galacia, Capadocia, Asia, Bitinia), Pedro, apóstol de Jesucristo, Piedra viva y sacerdocio santo, Llamado a la santidad: sed santos porque yo soy santo, 2 Pedro (libro, id 61), Participantes de la naturaleza divina, Simón Pedro, siervo y apóstol

### Community 168 - "Libro Jeremias (texto)"
Cohesion: 0.25
Nodes (8): Los caldeos como instrumento de juicio, El profeta Habacuc, Libro de Habacuc (texto RVR, book_id 35), Jeremías hijo de Hilcías, sacerdote de Anatot, Libro de Jeremías (texto RVR, book_id 24), Llamamiento profético antes del nacimiento, El mal que se suelta desde el norte, Josías, Joacim y Sedequías, reyes de Judá

### Community 169 - "Libro Judas (texto)"
Cohesion: 0.29
Nodes (8): Arcangel Miguel, Contender por la fe una vez dada a los santos, Judas, siervo de Jesucristo y hermano de Jacobo, Epistola de Judas (libro 65), Moises (cuerpo disputado por Miguel), Sodoma y Gomorra, Santiago, siervo de Dios, Requisitos de ancianos y obispos

### Community 170 - "Libro Numeros (texto)"
Cohesion: 0.32
Nodes (8): Censo de la congregacion de Israel, Desierto de Sinai, Las doce tribus de Israel, Numeros (libro 4), Moises, Las doce tribus en la dispersion, Santiago (libro 59), La prueba de la fe produce paciencia

### Community 171 - "Libro 1 Corintios (Strong)"
Cohesion: 0.25
Nodes (8): Formato de anotacion Strong (palabra~CODIGO), Indice capitulo:versiculo al inicio de cada linea, Variante anotada con Strong de los textos planos de assets/libros, Peticion de sabiduria y ciencia en Gabaon (H2451 / H4093 / H1391), Salomon (H8010), Amores mejores que el vino (H1730 / H3196), Cantar de los Cantares (texto con Strong), Marcador /n de salto de linea poetico

### Community 172 - "Libro Mateo (Strong)"
Cohesion: 0.25
Nodes (8): Abraham (G11), David (G1138), Genealogía de Jesucristo (G1078), Jesucristo (G2424), Campos de Moab (H4124), Rut (texto bíblico), Rut la moabita (H7327), Rut anotado con numeración Strong

### Community 173 - "Bible Search Providers"
Cohesion: 0.25
Nodes (7): bible_providers.dart, ../../domain/verse_search.dart, VerseSearchIndex, _indexLifetime, link, timer, watch

### Community 174 - "Strong Index Entry"
Cohesion: 0.25
Nodes (7): bool get, code, gloss, isHebrew, lemma, StrongIndexEntry, transliteration

### Community 175 - "Theme Preference"
Cohesion: 0.25
Nodes (7): ../../../../core/theme/app_palette.dart, copyWith, defaults, fontScale, palette, themeMode, ThemeMode

### Community 176 - "App Exceptions"
Cohesion: 0.29
Nodes (7): Exception, AssetLoadException, assetPath, cause, ContentParseException, context, toString

### Community 177 - "Share Service"
Cohesion: 0.25
Nodes (7): appName, compose, copy, share, ShareService, package:share_plus/share_plus.dart, static const

### Community 178 - "Game Mode"
Cohesion: 0.25
Nodes (7): byId, description, GameMode, id, route, tagline, title

### Community 179 - "True False Statement"
Cohesion: 0.25
Nodes (7): explanation, id, isTrue, reference, statement, TrueFalseStatement, tryFromJson

### Community 180 - "Lesson"
Cohesion: 0.25
Nodes (7): centralTruth, date, id, Lesson, points, reference, title

### Community 181 - "Notification Preference"
Cohesion: 0.25
Nodes (7): copyWith, dailyVerseEnabled, defaults, formattedTime, hour, minute, String get

### Community 182 - "Libro 1 Cronicas (texto)"
Cohesion: 0.29
Nodes (7): 1 Crónicas (libro, id 13), Abraham, Edom y sus reyes, Genealogía desde Adán hasta las tribus de Israel, Israel y sus doce hijos (tribus), Judá (linaje de Fares y Zera), 2 Crónicas (libro, id 14)

### Community 183 - "Libro Job (texto)"
Cohesion: 0.29
Nodes (7): Libro de Eclesiastés (texto RVR, book_id 21), El Predicador, hijo de David, rey en Jerusalén, Vanidad de vanidades, Job, varón perfecto y recto de tierra de Uz, Libro de Job (texto RVR, book_id 18), Satanás ante los hijos de Dios, Sufrimiento del justo y prueba de la integridad

### Community 184 - "Libro Genesis (texto)"
Cohesion: 0.33
Nodes (7): Jacob y los hijos de Israel que entraron en Egipto, Libro de Éxodo (texto RVR, book_id 2), Abram, hijo de Taré, Adán, Relato de la creación en seis días, Libro de Génesis (texto RVR, book_id 1), Noé

### Community 185 - "Libro Hageo (Strong)"
Cohesion: 0.33
Nodes (7): Edificacion de la casa de Jehova en Jerusalen, Hageo el profeta (H2292), Josue hijo de Josadac, sumo sacerdote (H3091), Libro de Hageo (texto con Strong), Reedificacion de la casa de Jehova, Zorobabel hijo de Salatiel, gobernador de Juda (H2216), Josue hijo de Nun (H3091)

### Community 186 - "Libro Tito (Strong)"
Cohesion: 0.29
Nodes (7): Evangelio de Dios (G2098), Pablo, apóstol (G3972 / G652), Creta y el nombramiento de ancianos (G2914 / G4245), Tito (texto bíblico), Pablo, siervo de Dios (G3972), Tito anotado con numeración Strong, Tito (G5103)

### Community 187 - "Strong Repository"
Cohesion: 0.29
Nodes (6): ../entities/strong_entry.dart, ../entities/strong_index_entry.dart, ../entities/tagged_verse.dart, getEntry, getIndex, getVerse

### Community 188 - "Read Chapters Local Data Source"
Cohesion: 0.29
Nodes (6): _prefs, readAll, _readChaptersKey, ReadChaptersLocalDataSource, writeAll, SharedPreferences

### Community 189 - "Libro Apocalipsis (texto)"
Cohesion: 0.33
Nodes (6): Éfeso, Apocalipsis (libro, id 66), Alfa y Omega, principio y fin, Juan, siervo y testigo en Patmos, La revelación de Jesucristo y su venida con las nubes, Las siete iglesias de Asia (Éfeso, Esmirna, Pérgamo, Tiatira, Sardis, Filadelfia, Laodicea)

### Community 190 - "Libro Hechos (texto)"
Cohesion: 0.40
Nodes (6): Pedro y Jacobo en Jerusalén, Promesa del Espíritu Santo y poder para testificar, Jerusalén, Judea, Samaria y lo último de la tierra, Hechos de los Apóstoles (texto RVR, book_id 44), Pedro y los once en el aposento alto, Teófilo, destinatario del segundo tratado

### Community 191 - "Libro Juan (Strong)"
Cohesion: 0.40
Nodes (6): Juan el Bautista (G2491), Evangelio de Juan (texto bíblico), El Verbo / Logos (G3056), Luz y vida (G5457 / G2222), Río Jordán y Judea (G2446 / G2449), Juan el Bautista en el desierto (G2491)

### Community 192 - "Libro Oseas (Strong)"
Cohesion: 0.33
Nodes (6): Gomer hija de Diblaim (H1586), Jezreel (H3157), Oseas (texto bíblico), Oseas hijo de Beeri (H1954), Fórmula: palabra de Jehová vino a (H1697), Oseas anotado con numeración Strong

### Community 193 - "Libro Sofonias (Strong)"
Cohesion: 0.33
Nodes (6): Restos de Baal e idolatría (H1168), Josías, rey de Judá (H2977), Sofonías (texto bíblico), Fórmula: palabra de Jehová vino a (H1697), Sofonías hijo de Cusi (H6846), Sofonías anotado con numeración Strong

### Community 194 - "Trivia Controller"
Cohesion: 0.33
Nodes (6): AutoDisposeFamilyAsyncNotifier, quizQuestionsProvider, build, TriviaConfig, TriviaController, TriviaState

### Community 195 - "Game Profile Repository"
Cohesion: 0.33
Nodes (5): ../entities/game_profile.dart, GameProfileRepositoryImpl, GameProfileRepository, load, save

### Community 196 - "Notes Repository"
Cohesion: 0.33
Nodes (5): ../entities/note.dart, NotesRepositoryImpl, load, NotesRepository, save

### Community 197 - "Libro Jonas (texto)"
Cohesion: 0.40
Nodes (5): El gran pez y la oración desde el vientre, Jonás hijo de Amitai, Libro de Jonás (texto RVR, book_id 32), Nínive, la gran ciudad, Huida a Tarsis por Jope

### Community 198 - "Libro Oseas (texto)"
Cohesion: 0.60
Nodes (5): Gomer hija de Diblaim, Jezreel, Oseas (libro 28), Lo-ammi y Lo-ruhama (nombres simbolicos), Oseas hijo de Beeri

### Community 199 - "Libro 2 Reyes (Strong)"
Cohesion: 0.40
Nodes (5): Triada fe, amor y esperanza (G4102 / G26 / G1680), Baal-zebub dios de Ecron (H1176 / H6138), Elias tisbita (H452 / H8664), 2 Reyes (texto con Strong), Ocozias de Samaria (H274 / H8111)

### Community 200 - "Libro Jonas (Strong)"
Cohesion: 0.40
Nodes (5): Babilonia (H894), Jonas hijo de Amitai (H3124), Libro de Jonas (texto con Strong), Ninive, la gran ciudad (H5210), Tarsis, huida de la presencia de Jehova (H8659)

### Community 201 - "Libro Exodo (Strong)"
Cohesion: 0.40
Nodes (5): Egipto (H4714), Jacob (H3290), Jose (H3130), Libro de Exodo (texto con Strong), Los hijos de Israel / tribus (Ruben, Simeon, Levi, Juda...)

### Community 202 - "Libro Jeremias (Strong)"
Cohesion: 0.40
Nodes (5): Los profetas por quienes Dios hablo antes (G4396), Jeremias hijo de Hilcias (H3414), Josias rey de Juda (H2977), Libro de Jeremias (texto con Strong), Llamamiento profetico antes de nacer (H3335, H6942)

### Community 203 - "Libro Hechos (Strong)"
Cohesion: 0.40
Nodes (5): Los apostoles escogidos (G652), Espiritu Santo (G4151, G40), Libro de los Hechos (texto con Strong), El reino de Dios (G932), Teofilo, destinatario (G2321)

### Community 204 - "Libro Nahum (Strong)"
Cohesion: 0.40
Nodes (5): Dios celoso y vengador (H410 / H5358), Nahum (texto bíblico), Nahum de Elcos (H5151), Nínive (H5210), Nahum anotado con numeración Strong

### Community 205 - "Bible Repository"
Cohesion: 0.40
Nodes (4): entities/bible_verse.dart, buildSearchIndex, getVerses, ../verse_search.dart

### Community 206 - "Libro Nehemias (texto)"
Cohesion: 0.67
Nodes (4): Rey Artajerjes, Nehemias (libro 16), Nehemias hijo de Hacalias, Susa, capital del reino

### Community 207 - "Daily Verse"
Cohesion: 0.50
Nodes (3): DailyVerse, reference, text

### Community 208 - "Home Providers"
Cohesion: 0.67
Nodes (4): upcomingExpositorClassProvider, upcomingLessonProvider, build, UpcomingClasses

## Ambiguous Edges - Review These
- `vivo_manantial (Flutter project)` → `Signing key credentials note in README`  [AMBIGUOUS]
  README.md · relation: rationale_for
- `Apolos` → `Gayo, el amado`  [AMBIGUOUS]
  assets/libros/3_juan.txt · relation: references
- `Genealogía desde Adán hasta las tribus de Israel` → `Sana doctrina frente a fábulas y genealogías interminables`  [AMBIGUOUS]
  assets/libros/1_timoteo.txt · relation: semantically_similar_to
- `Judá y Jerusalén bajo Uzías, Jotam, Acaz y Ezequías` → `Nínive, la gran ciudad`  [AMBIGUOUS]
  assets/libros/jonas.txt · relation: conceptually_related_to
- `Judas, siervo de Jesucristo y hermano de Jacobo` → `Tribu de Juda`  [AMBIGUOUS]
  assets/libros/judas.txt · relation: conceptually_related_to
- `Judas, siervo de Jesucristo y hermano de Jacobo` → `Santiago, siervo de Dios`  [AMBIGUOUS]
  assets/libros/santiago.txt · relation: conceptually_related_to
- `Zacarias el sacerdote` → `Zacarias hijo de Berequias`  [AMBIGUOUS]
  assets/libros/lucas.txt · relation: conceptually_related_to
- `Triada fe, amor y esperanza (G4102 / G26 / G1680)` → `Baal-zebub dios de Ecron (H1176 / H6138)`  [AMBIGUOUS]
  assets/strong/libros/2_reyes.txt · relation: conceptually_related_to
- `Peticion de sabiduria y ciencia en Gabaon (H2451 / H4093 / H1391)` → `Amores mejores que el vino (H1730 / H3196)`  [AMBIGUOUS]
  assets/strong/libros/cantares.txt · relation: conceptually_related_to
- `El anciano (G4245) y la senora elegida (G2959 / G1588)` → `Juan el vidente (G2491)`  [AMBIGUOUS]
  assets/strong/libros/apocalipsis.txt · relation: conceptually_related_to
- `Josue hijo de Josadac, sumo sacerdote (H3091)` → `Josue hijo de Nun (H3091)`  [AMBIGUOUS]
  assets/strong/libros/hageo.txt · relation: conceptually_related_to
- `Judas, siervo de Jesucristo (G2455)` → `Judá, tribu que sube primero (H3063)`  [AMBIGUOUS]
  assets/strong/libros/judas.txt · relation: semantically_similar_to
- `Zacarías el sacerdote (G2197)` → `Zacarías hijo de Berequías (H2148)`  [AMBIGUOUS]
  assets/strong/libros/lucas.txt · relation: semantically_similar_to
- `Vivo Manantial App Launcher Icon` → `Absent Water/Spring Motif Despite "Manantial" Name`  [AMBIGUOUS]
  assets/icon.png · relation: conceptually_related_to
- `Golden Yellow Outer Ring with Arched Lettering` → `Fine Arched Text May Not Survive Launcher-Size Rendering`  [AMBIGUOUS]
  assets/icon.png · relation: conceptually_related_to
- `Wordmark: REVISTA MANANTIAL NACIENTE` → `Absent Water/Spring Motif Despite "Manantial" Name`  [AMBIGUOUS]
  assets/icon.png · relation: references

## Knowledge Gaps
- **1711 isolated node(s):** `assetPath`, `cause`, `context`, `toString`, `_plugin` (+1706 more)
  These have ≤1 connection - possible missing edges or undocumented components.
- **6 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **What is the exact relationship between `vivo_manantial (Flutter project)` and `Signing key credentials note in README`?**
  _Edge tagged AMBIGUOUS (relation: rationale_for) - confidence is low._
- **What is the exact relationship between `Apolos` and `Gayo, el amado`?**
  _Edge tagged AMBIGUOUS (relation: references) - confidence is low._
- **What is the exact relationship between `Genealogía desde Adán hasta las tribus de Israel` and `Sana doctrina frente a fábulas y genealogías interminables`?**
  _Edge tagged AMBIGUOUS (relation: semantically_similar_to) - confidence is low._
- **What is the exact relationship between `Judá y Jerusalén bajo Uzías, Jotam, Acaz y Ezequías` and `Nínive, la gran ciudad`?**
  _Edge tagged AMBIGUOUS (relation: conceptually_related_to) - confidence is low._
- **What is the exact relationship between `Judas, siervo de Jesucristo y hermano de Jacobo` and `Tribu de Juda`?**
  _Edge tagged AMBIGUOUS (relation: conceptually_related_to) - confidence is low._
- **What is the exact relationship between `Judas, siervo de Jesucristo y hermano de Jacobo` and `Santiago, siervo de Dios`?**
  _Edge tagged AMBIGUOUS (relation: conceptually_related_to) - confidence is low._
- **What is the exact relationship between `Zacarias el sacerdote` and `Zacarias hijo de Berequias`?**
  _Edge tagged AMBIGUOUS (relation: conceptually_related_to) - confidence is low._