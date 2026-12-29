/// The reader's own photo, where a picture of the app would be named.
const lockPhoto = 'photo';

/// `LockWallpaper.kt` reads the same file.
String galleryAsset(String id) => 'assets/lock/$id.webp';

/// A picture of the app's own for the lock screen. Where each is from, and its
/// licence, is in assets/lock/CREDITS.txt.
class GalleryPicture {
  const GalleryPicture(this.id, this.ar, this.en);

  final String id;
  final String ar;
  final String en;

  String get asset => galleryAsset(id);
}

/// The first is the one that a new reader sees: `LockSettings.FIRST` in
/// `LockScreen.kt`.
const lockGallery = [
  GalleryPicture('madinah-sunset', 'المدينة', 'Madinah'),
  GalleryPicture('kaaba-night', 'ركن الكعبة', 'Kaaba corner'),
  GalleryPicture('kaaba', 'الكعبة', 'The Kaaba'),
  GalleryPicture('tawaf', 'الطواف', 'Tawaf'),
  GalleryPicture('haram', 'الحرم المكي', 'The Haram'),
  GalleryPicture('haram-minaret', 'مئذنة الحرم', 'Haram minaret'),
  GalleryPicture('green-dome', 'القبة الخضراء', 'Green Dome'),
  GalleryPicture('green-dome-day', 'القبة نهارًا', 'Dome by day'),
  GalleryPicture('madinah-courtyard', 'ساحة النبوي', 'Courtyard'),
  GalleryPicture('umbrellas', 'المظلات', 'Umbrellas'),
  GalleryPicture('dome-of-the-rock', 'قبة الصخرة', 'Dome of the Rock'),
  GalleryPicture('brunei-night', 'بروناي ليلًا', 'Brunei night'),
  GalleryPicture('brunei', 'بروناي', 'Brunei'),
  GalleryPicture('putra', 'بوترا', 'Putra'),
  GalleryPicture('putra-night', 'بوترا ليلًا', 'Putra night'),
  GalleryPicture('kota-kinabalu', 'كوتا كينابالو', 'Kinabalu'),
  GalleryPicture('blue-mosque', 'السلطان أحمد', 'Blue Mosque'),
  GalleryPicture('suleymaniye', 'السليمانية', 'Süleymaniye'),
  GalleryPicture('suleymaniye-dusk', 'السليمانية ليلًا', 'Istanbul dusk'),
  GalleryPicture('new-mosque', 'الجامع الجديد', 'New Mosque'),
  GalleryPicture('minaret', 'مئذنة', 'Minaret'),
  GalleryPicture('port-said', 'بورسعيد', 'Port Said'),
  GalleryPicture('istanbul', 'إسطنبول', 'Istanbul'),
  GalleryPicture('asfi', 'مسجد آصفي', 'Asfi Mosque'),
];
