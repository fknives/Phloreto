import '../../domain/failures.dart';
import 'en.dart';

/// Hungarian user-facing copy.
class Hu implements En {
  const Hu();

  @override
  final String appName = 'Phloreto';
  @override
  final String photosTab = 'Fotók';
  @override
  final String peopleTab = 'Személyek';
  @override
  final String syncTab = 'Szinkron';
  @override
  final String badgeOverflow = '99+';
  @override
  final String back = 'Vissza';
  @override
  final String loading = 'Betöltés';
  @override
  final String cancel = 'Mégse';
  @override
  final String deleteAction = 'Törlés';
  @override
  final String unknown = 'Ismeretlen';
  @override
  final String unnamed = 'Névtelen';
  @override
  final String emptyValue = '—';
  @override
  final String welcomeTitle = 'Phloreto';
  @override
  final String welcomeBody =
      'Válassz egy mappát a kezdéshez. Böngészd a fotóidat, szűrj a rajtuk szereplő személyek szerint, és tarts mindent ezen a gépen.';
  @override
  final String localOnlyFooter = 'Csak helyi · nincs feltöltés, nincs felhő';
  @override
  final String selectFolder = 'Mappa kiválasztása';
  @override
  final String selectFolderCta = 'Mappa kiválasztása…';
  @override
  final String waitingForFolder = 'Várakozás a mappára…';
  @override
  final String openingLibrary = 'Könyvtár megnyitása…';
  @override
  final String scanningFolder = 'Mappa beolvasása…';
  @override
  final String readingImageSizes = 'Képméretek beolvasása…';
  @override
  final String chooseAnotherFolder = 'Másik mappa választása…';
  @override
  final String couldNotOpenFolderTitle = 'Nem sikerült megnyitni ezt a mappát';
  @override
  final String couldNotOpenFolderMessage = 'Nem sikerült megnyitni ezt a mappát.';
  @override
  final String folderPickerFailed = 'A mappaválasztót nem sikerült megnyitni. Próbáld újra.';
  @override
  final String tryAgain = 'Újrapróbálás';
  @override
  final String screenNotFoundTitle = 'A képernyő nem található';
  @override
  final String routeMissingMessage = 'Ez az útvonal nem létezik.';
  @override
  final String goToPhotos = 'Ugrás a Fotókhoz';
  @override
  final String noLibraryOpen = 'Nincs megnyitott könyvtár.';
  @override
  final String couldNotOpenLibraryDatabase = 'Nem sikerült megnyitni a könyvtár adatbázisát.';
  @override
  final String couldNotPrepareLibrary = 'Nem sikerült előkészíteni ezt a könyvtárat.';
  @override
  final String couldNotCloseLibrary = 'Nem sikerült bezárni a könyvtárat.';
  @override
  final String couldNotReadFolder = 'Nem sikerült beolvasni ezt a mappát.';
  @override
  final String folderDoesNotExist = 'A mappa nem létezik.';
  @override
  final String themeSystem = 'Téma: rendszer';
  @override
  final String themeLight = 'Téma: világos';
  @override
  final String themeDark = 'Téma: sötét';
  @override
  final String languageSystem = 'Nyelv: rendszer';
  @override
  final String languageEnglish = 'Nyelv: angol';
  @override
  final String languageHungarian = 'Nyelv: magyar';
  @override
  final String screenPlaceholderMessage =
      'Ez a képernyő be van kötve az útválasztóba, és a következő körben készül el.';
  @override
  final String routePlaceholderMessage = 'Ez az útvonal be van kötve. A képernyő a következő körben készül el.';
  @override
  final String mergePersonsTitle = 'Személyek egyesítése';
  @override
  final String merge = 'Egyesítés';
  @override
  final String targetKeepsCaption = 'cél · megtartja a nevet, az avatart és a rögzítést';
  @override
  final String mergeExplanation =
      'A kiválasztott személyek egyesülnek a célba. A cél megtartja a nevét és az avatarját; a forrás csak a hiányzó nevet vagy avatart tölti ki. Minden arc áthelyeződik, a források törlődnek.';
  @override
  final String personNoLongerExists = 'Ez a személy már nem létezik.';
  @override
  final String couldNotOpenPersonTitle = 'Nem sikerült megnyitni ezt a személyt';
  @override
  final String personTitle = 'Személy';
  @override
  final String mergeEllipsis = 'Egyesítés…';
  @override
  final String imagesUnavailable = 'A képek nem érhetők el';
  @override
  final String loadingImages = 'Képek betöltése…';
  @override
  final String noImages = 'Nincsenek képek';
  @override
  final String pinned = 'rögzítve';
  @override
  final String unpinPersonTooltip =
      'Személy rögzítésének feloldása — engedélyezi az újracsoportosítást és az automatikus újraépítést.';
  @override
  final String pinPersonTooltip =
      'Személy rögzítése — megőrzi a nevét, az avatarját és az arcait, amikor a személyeket újracsoportosítják.';
  @override
  final String updatingPin = 'Rögzítés frissítése';
  @override
  final String nameLabel = 'Név';
  @override
  final String unnamedHint = 'Névtelen';
  @override
  final String savingName = 'Név mentése';
  @override
  final String noImagesYetTitle = 'Még nincsenek képek';
  @override
  final String noImagesYetBody =
      'Az ehhez a személyhez tartozó képek itt jelennek meg, miután egy beolvasás arcokat rendel hozzá.';
  @override
  final String couldNotPreview = 'Nem sikerült az előnézet';
  @override
  final String searchPeopleHint = 'Személyek keresése';
  @override
  final String clearSearchTooltip = 'Keresés törlése';
  @override
  final String noPeopleMatchSearch = 'Nincs a keresésnek megfelelő személy.';
  @override
  final String previousImageTooltip = 'Előző kép';
  @override
  final String nextImageTooltip = 'Következő kép';
  @override
  final String zoomOutTooltip = 'Kicsinyítés';
  @override
  final String zoomInTooltip = 'Nagyítás';
  @override
  final String hideDetailsTooltip = 'Részletek elrejtése';
  @override
  final String showDetailsTooltip = 'Részletek megjelenítése';
  @override
  final String couldNotOpenImageTitle = 'Nem sikerült megnyitni ezt a képet';
  @override
  final String imageNoLongerInLibrary = 'Ez a kép már nem szerepel a könyvtárban.';
  @override
  final String revealInFileManager = 'Megjelenítés a fájlkezelőben';
  @override
  final String loadingFaces = 'Arcok betöltése';
  @override
  final String loadingFacesMessage = 'Arcok betöltése…';
  @override
  final String noFacesInImage = 'Nincsenek arcok ezen a képen.';
  @override
  final String modifiedLabel = 'Módosítva';
  @override
  final String sizeLabel = 'Méret';
  @override
  final String resolutionLabel = 'Felbontás';
  @override
  final String pathLabel = 'Útvonal';
  @override
  final String facesTitle = 'Arcok';
  @override
  final String unassigned = 'Nincs hozzárendelve';
  @override
  final String assignFaceToPersonTooltip = 'Arc hozzárendelése egy személyhez';
  @override
  final String faceActionsTooltip = 'Arcműveletek';
  @override
  final String setAsAvatar = 'Beállítás avatarként';
  @override
  final String reassignFace = 'Arc újrahozzárendelése…';
  @override
  final String seePersonImages = 'Személy képeinek megtekintése';
  @override
  final String couldNotLoadImage = 'Nem sikerült betölteni ezt a képet';
  @override
  final String noPeopleYetTitle = 'Még nincsenek személyek';
  @override
  final String noPeopleYetBody = 'Indíts szinkronizálást az arcok felismeréséhez és személyekbe csoportosításához.';
  @override
  final String goToSync = 'Ugrás a szinkronizáláshoz';
  @override
  final String peopleTitle = 'Személyek';
  @override
  final String couldNotReadPeople = 'Nem sikerült beolvasni a személyeket.';
  @override
  final String couldNotReadPeopleTitle = 'Nem sikerült beolvasni a személyeket';
  @override
  final String photosTitle = 'Fotók';
  @override
  final String sync = 'Szinkron';
  @override
  final String scanError = 'beolvasási hiba';
  @override
  final String scanErrors = 'beolvasási hiba';
  @override
  final String notProcessed = 'nincs feldolgozva';
  @override
  final String allProcessed = 'minden feldolgozva';
  @override
  final String missing = 'hiányzik';
  @override
  final String noPhotosTitle = 'Nincsenek fotók';
  @override
  final String noPhotosBody = 'Ebben a mappában nincsenek támogatott képfájlok.';
  @override
  final String newestSort = 'Legújabb';
  @override
  final String oldestSort = 'Legrégebbi';
  @override
  final String nameSort = 'Név';
  @override
  final String syncTitle = 'Szinkronizálás';
  @override
  final String syncDescription = 'Feldolgozatlan képek feldolgozása és a sikertelenek újrapróbálása.';
  @override
  final String stopping = 'Leállítás…';
  @override
  final String stop = 'Leállítás';
  @override
  final String syncing = 'Szinkronizálás';
  @override
  final String startSync = 'Szinkronizálás indítása';
  @override
  final String stopped = 'Leállítva';
  @override
  final String libraryTitle = 'Könyvtár';
  @override
  final String libraryDescription = 'A mappában lévő fájlok és a hozzájuk tárolt adatok.';
  @override
  final String statImages = 'kép';
  @override
  final String statProcessed = 'feldolgozva';
  @override
  final String statFailed = 'sikertelen';
  @override
  final String statMissing = 'hiányzó';
  @override
  final String statFaces = 'arc';
  @override
  final String statPeople = 'személy';
  @override
  final String retryOnNextSync = 'újrapróbálás a következő szinkronizáláskor';
  @override
  final String noLongerInFolder = 'már nincs a mappában';
  @override
  final String configurationTitle = 'Beállítások';
  @override
  final String configurationDescription = 'Az arcfelismerés és a csoportosítás paramétereinek módosítása.';
  @override
  final String resetToRecommended = 'Visszaállítás ajánlottra';
  @override
  final String minScoreLabel = 'min. pontszám';
  @override
  final String minScoreDescription =
      'Bizalmi szint szerint szűri a felismeréseket. A magasabb érték kevesebb téves pozitívot ad, de kihagyhat arcokat.';
  @override
  final String minScoreTooltip =
      'A YuNet detektor minimális bizalmi küszöbe. Az ennél alacsonyabb pontszámú felismeréseket a rendszer az NMS és a beágyazás előtt elveti.';
  @override
  final String nmsLabel = 'NMS';
  @override
  final String nmsDescription =
      'Az átfedő arcfelismerések tisztítását szabályozza. Az alacsonyabb érték több duplikátumot távolít el, de valódi közeli arcokat is eltávolíthat; a magasabb érték több átfedést tart meg, és duplikált felismeréseket hagyhat.';
  @override
  final String nmsTooltip =
      'A YuNet detektor által használt nem-maximális elnyomás átfedési küszöbe. Ha két arcfelismerés átfed, az alacsonyabb bizalmú akkor számít duplikátumnak, ha az átfedés meghaladja ezt a küszöböt. A 0 érték szinte minden átfedő párt eltávolítana, beleértve a valódi szomszédos arcokat is. Módosítása érvényteleníti az arcadatokat.';
  @override
  final String maxDistanceLabel = 'max. távolság';
  @override
  final String maxDistanceDescription =
      'Mennyire hasonlónak kell kinéznie két arcnak ahhoz, hogy egy személybe csoportosuljon. Az alacsonyabb érték erősebb hasonlóságot követel; a magasabb érték lazábban csoportosít.';
  @override
  final String maxDistanceTooltip =
      'Az arcbeágyazások közötti maximális koszinusztávolság (1 − hasonlóság). Azt hasonlítja össze, mennyire hasonlít két arc, nem a képen mért grafikai távolságukat. A beszúráskori csoportosítás és az újracsoportosítás használja.';
  @override
  final String minFacesLabel = 'min. arc';
  @override
  final String minFacesDescription =
      'Személy létrehozásához szükséges hasonló arcok száma. Alacsonyabb érték több személyt hoz létre.';
  @override
  final String minFacesTooltip =
      'A csoportosítási menet automatikus személylétrehozásának magpont-küszöbe. A rögzített személyeket és a manuális hozzárendeléseket nem érinti. A csúszka 1–15-ig terjed; 15 feletti begépelt értékek is engedélyezettek.';
  @override
  final String detectionSettingsWarning =
      'Az észlelési beállítások megváltoztak — az alkalmazás minden arcot és személyt töröl, majd újra beolvassa a mappát.';
  @override
  final String groupingSettingsWarning =
      'A csoportosítási beállítások megváltoztak — az alkalmazás a tárolt arcokból újraépíti a személyeket.';
  @override
  final String discard = 'Elvetés';
  @override
  final String applyAndRebuild = 'Alkalmazás és újraépítés';
  @override
  final String apply = 'Alkalmazás';
  @override
  final String storageTitle = 'Tároló';
  @override
  final String storageDescription = 'Adatbázis, WAL és az újraépíthető arcindex a lemezen.';
  @override
  final String databaseLabel = 'adatbázis';
  @override
  final String walLabel = 'WAL';
  @override
  final String vectorIndexLabel = 'vektorindex';
  @override
  final String databaseTooltip =
      'SQLite adatbázisfájl. Képek útvonalait és méreteit, felismert arcokat, beágyazásokat és személyeket tárol.';
  @override
  final String walTooltip =
      'Write-ahead log és megosztott memóriafájl. A legutóbbi írásokat tárolja, amíg azokat be nem írják az adatbázisba; a beolvasás alatti átmenetes növekedés normális.';
  @override
  final String vectorIndexTooltip =
      'Újraépíthető HNSW index, amely gyorsan megtalálja a hasonló arcbeágyazásokat. Biztonságosan érvényteleníthető; szükség esetén újraépül az adatbázisból.';
  @override
  final String invalidateIndex = 'Index érvénytelenítése';
  @override
  final String deleteDatabase = 'Adatbázis törlése';
  @override
  final String deletingStopsSync = 'A törlés először leállítja a futó szinkronizálást.';
  @override
  final String deleteDatabaseConfirmation =
      'Törli az adatbázist és az indexet? A mappa kiválasztva marad; minden visszaáll „feldolgozatlan” állapotba.';
  @override
  final String settingsAppliedDetection = 'Az észlelési beállítások alkalmazva. A mappa újrabeolvasása folyamatban.';
  @override
  final String settingsAppliedCluster = 'A csoportosítási beállítások alkalmazva. A személyek újraépítve.';
  @override
  final String settingsUnchanged = 'A beállítások nem változtak.';
  @override
  final String vectorIndexCleared = 'A vektorindex törölve. A következő egyeztetésnél újraépül.';
  @override
  final String databaseDeleted = 'Az adatbázis törölve. Minden feldolgozatlan.';
  @override
  final String couldNotReadLibraryTitle = 'Nem sikerült beolvasni a könyvtárat';
  @override
  final String scanServiceClosed = 'A beolvasási szolgáltatás le van zárva.';
  @override
  final String scanAlreadyRunning = 'Már fut egy beolvasás.';
  @override
  final String couldNotStartScan = 'Nem sikerült elindítani a beolvasást.';
  @override
  final String scanStoppedUnexpectedly = 'A beolvasás váratlanul leállt.';
  @override
  final String couldNotStopSyncBeforeDelete = 'Nem sikerült leállítani a szinkronizálást a törlés előtt.';
  @override
  final String couldNotStopSyncBeforeClose = 'Nem sikerült leállítani a szinkronizálást a mappa bezárása előtt.';
  @override
  final String folderTitle = 'Mappa';
  @override
  final String folderDescription = 'A jelenlegi mappa bezárása és visszatérés a mappaválasztóhoz.';
  @override
  final String closeFolder = 'Mappa bezárása';
  @override
  final String assignFaceToPersonTitle = 'Arc hozzárendelése személyhez';
  @override
  final String assignFace = 'Arc hozzárendelése';
  @override
  final String reassignExplanation =
      'Rendeld ezt a felismert arcot a kiválasztott személyhez az automatikus felismerés felülírásához.';
  @override
  final String createNewPerson = 'Új személy létrehozása…';
  @override
  final String newPersonAvatarPlaceholder = '+';
  @override
  final String reassignPinsExplanation =
      'A személy kiválasztása hozzárendeli ezt az arcot, és rögzíti az illetőt, így egy későbbi újracsoportosítás megőrzi az áthelyezést.';
  @override
  final String movingFace = 'Arc áthelyezése';
  @override
  final String couldNotOpenFaceTitle = 'Nem sikerült megnyitni ezt az arcot';
  @override
  final String faceNoLongerExists = 'Ez az arc már nem létezik.';
  @override
  final String newPersonTitle = 'Új személy';
  @override
  final String createPerson = 'Személy létrehozása';
  @override
  final String exactlyOneFaceAssigned =
      'Pontosan egy arc van hozzárendelve. A hasonlóság és a „min. arc” beállítás figyelmen kívül marad.';
  @override
  final String unassignedFace = 'Hozzá nem rendelt arc';
  @override
  final String facePlaceholder = '?';
  @override
  final String couldNotReadStorageStats = 'Nem sikerült beolvasni a tárolási statisztikákat.';
  @override
  final String couldNotUpdateSettings = 'Nem sikerült frissíteni a beállításokat.';
  @override
  final String couldNotInvalidateVectorIndex = 'Nem sikerült érvényteleníteni a vektorindexet.';
  @override
  final String couldNotDeleteDatabase = 'Nem sikerült törölni az adatbázist.';
  @override
  final String couldNotResetFaceData = 'Nem sikerült visszaállítani az arcadatokat.';
  @override
  final String couldNotRebuildPeople = 'Nem sikerült újraépíteni a személyeket.';
  @override
  final String couldNotReadPerson = 'Nem sikerült beolvasni ezt a személyt.';
  @override
  final String couldNotReadPersonImages = 'Nem sikerült beolvasni ennek a személynek a képeit.';
  @override
  final String couldNotReadPersonImagesTitle = 'Nem sikerült beolvasni ennek a személynek a képeit';
  @override
  final String couldNotRenamePerson = 'Nem sikerült átnevezni ezt a személyt.';
  @override
  final String couldNotUpdatePin = 'Nem sikerült frissíteni a rögzítést.';
  @override
  final String couldNotSetAvatar = 'Nem sikerült beállítani az avatart.';
  @override
  final String couldNotMoveFace = 'Nem sikerült áthelyezni ezt az arcot.';
  @override
  final String couldNotMergePeople = 'Nem sikerült egyesíteni ezeket a személyeket.';
  @override
  final String couldNotCreatePerson = 'Nem sikerült létrehozni ezt a személyt.';
  @override
  final String couldNotReadImage = 'Nem sikerült beolvasni ezt a képet.';
  @override
  final String couldNotReadFaces = 'Nem sikerült beolvasni a képen látható arcokat.';
  @override
  final String bytesUnit = 'B';
  @override
  final String kilobytesUnit = 'KB';
  @override
  final String megabytesUnit = 'MB';
  @override
  final String gigabytesUnit = 'GB';
  @override
  final String hoursUnit = 'ó';
  @override
  final String minutesUnit = 'p';
  @override
  final String secondsUnit = 'mp';

  @override
  String mergeCountInto(int count, String target) => '$count egyesítése $target személybe';

  @override
  String imageCount(int count) => '${_count(count)} kép';

  @override
  String personCount(int count) => '${_count(count)} személy';

  @override
  String faceCount(int count) => '${_count(count)} arc';

  @override
  String fileCount(int count) => '${_count(count)} fájl';

  @override
  String notProcessedCount(int count) => '${_count(count)} feldolgozatlan';

  @override
  String waitingToScan(int count) => '${_count(count)} beolvasásra vár';

  @override
  String imageSizesRead(int completed, int total) => '${_count(completed)} / ${_count(total)} méret beolvasva';

  @override
  String scanErrorCount(int count) => '${_count(count)} beolvasási hiba';

  @override
  String missingCount(int count) => '${_count(count)} hiányzó';

  @override
  String namedCount(int count) => '${_count(count)} névvel ellátott';

  @override
  String sortBy(String label) => 'Rendezés: $label';

  @override
  String openImage(String name) => '$name megnyitása';

  @override
  String fromImage(String name) => '$name fájlból';

  @override
  String faceFromImage(String name) => 'Arc innen: $name';

  @override
  String assignTo(String name) => 'Hozzárendelés: $name';

  @override
  String faceAssignedTo(String name) => 'Arc hozzárendelve: $name';

  @override
  String progress(String processed, String total, int percent) => '$processed / $total · $percent%';

  @override
  String remaining(String count) => '$count hátralévő';

  @override
  String currentFile(String current) => 'aktuális fájl: $current';

  @override
  String complete(String summary) => 'Kész · $summary';

  @override
  String finishedAt(String time) => 'Befejezve: $time';

  @override
  String scanWarning(int failures) => '$failures kép feldolgozása nem sikerült; a következő beolvasás újrapróbálja.';

  @override
  String failureMessage(AppFailureReason reason) => switch (reason) {
    AppFailureReason.noLibraryOpen => noLibraryOpen,
    AppFailureReason.readStats => couldNotReadStorageStats,
    AppFailureReason.updateSettings => couldNotUpdateSettings,
    AppFailureReason.invalidateIndex => couldNotInvalidateVectorIndex,
    AppFailureReason.deleteDatabase => couldNotDeleteDatabase,
    AppFailureReason.resetFaceData => couldNotResetFaceData,
    AppFailureReason.recluster => couldNotRebuildPeople,
    AppFailureReason.readPeople => couldNotReadPeople,
    AppFailureReason.readPerson => couldNotReadPerson,
    AppFailureReason.readPersonImages => couldNotReadPersonImages,
    AppFailureReason.renamePerson => couldNotRenamePerson,
    AppFailureReason.setPinned => couldNotUpdatePin,
    AppFailureReason.setAvatar => couldNotSetAvatar,
    AppFailureReason.assignFace => couldNotMoveFace,
    AppFailureReason.mergePeople => couldNotMergePeople,
    AppFailureReason.createPersonForFace => couldNotCreatePerson,
    AppFailureReason.readImage => couldNotReadImage,
    AppFailureReason.readFaces => couldNotReadFaces,
    AppFailureReason.folderPickerFailed => folderPickerFailed,
    AppFailureReason.couldNotOpenLibraryDatabase => couldNotOpenLibraryDatabase,
    AppFailureReason.couldNotPrepareLibrary => couldNotPrepareLibrary,
    AppFailureReason.couldNotCloseLibrary => couldNotCloseLibrary,
    AppFailureReason.couldNotReadFolder => couldNotReadFolder,
    AppFailureReason.folderDoesNotExist => folderDoesNotExist,
    AppFailureReason.couldNotStopSyncBeforeDelete => couldNotStopSyncBeforeDelete,
    AppFailureReason.couldNotStopSyncBeforeClose => couldNotStopSyncBeforeClose,
    AppFailureReason.scanServiceClosed => scanServiceClosed,
    AppFailureReason.scanAlreadyRunning => scanAlreadyRunning,
    AppFailureReason.couldNotStartScan => couldNotStartScan,
    AppFailureReason.scanStoppedUnexpectedly => scanStoppedUnexpectedly,
    AppFailureReason.personNoLongerExists => personNoLongerExists,
    AppFailureReason.imageNoLongerInLibrary => imageNoLongerInLibrary,
    AppFailureReason.faceNoLongerExists => faceNoLongerExists,
  };

  String _count(int value) {
    final text = value.toString();
    final buffer = StringBuffer();
    for (var i = 0; i < text.length; i++) {
      if (i > 0 && (text.length - i) % 3 == 0) buffer.write(' ');
      buffer.write(text[i]);
    }
    return buffer.toString();
  }
}
