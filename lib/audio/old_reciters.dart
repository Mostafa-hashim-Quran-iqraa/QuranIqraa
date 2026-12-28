import 'dart:io';

import 'package:path/path.dart' as p;

/// The ids up to version 1.2.0+5, when the files came from everyayah.com, and
/// those of the same recitations on our server.
const oldReciters = {
  'Husary_128kbps': 'husary/hafs-an-asim/murattal',
  'Minshawy_Murattal_128kbps': 'minshawi/hafs-an-asim/murattal',
  'Abdul_Basit_Murattal_192kbps': 'abdul-basit/hafs-an-asim/murattal',
  'Alafasy_128kbps': 'alafasy/hafs-an-asim/murattal',
  'MaherAlMuaiqly128kbps': 'maher-al-muaiqly/hafs-an-asim/murattal',
  'Abdurrahmaan_As-Sudais_192kbps': 'sudais/hafs-an-asim/murattal',
  'Saood_ash-Shuraym_128kbps': 'shuraim/hafs-an-asim/murattal',
  'Yasser_Ad-Dussary_128kbps': 'yasser-ad-dussary/hafs-an-asim/murattal',
  'Nasser_Alqatami_128kbps': 'nasser-al-qatami/hafs-an-asim/murattal',
  'Ghamadi_40kbps': 'saad-al-ghamdi/hafs-an-asim/murattal',
  'ahmed_ibn_ali_al_ajamy_128kbps': 'ahmed-al-ajmi/hafs-an-asim/murattal',
  'Abu_Bakr_Ash-Shaatree_128kbps': 'abu-bakr-ash-shatri/hafs-an-asim/murattal',
  'Hudhaify_128kbps': 'ali-al-hudhaify/hafs-an-asim/murattal',
  'Muhammad_Ayyoub_128kbps': 'muhammad-ayyub/hafs-an-asim/murattal',
  'Muhammad_Jibreel_128kbps': 'muhammad-jibreel/hafs-an-asim/murattal',
  'Abdullah_Basfar_192kbps': 'abdullah-basfar/hafs-an-asim/murattal',
  'Hani_Rifai_192kbps': 'hani-ar-rifai/hafs-an-asim/murattal',
  'Abdullaah_3awwaad_Al-Juhaynee_128kbps':
      'abdullah-al-juhani/hafs-an-asim/murattal',
  'Salah_Al_Budair_128kbps': 'salah-al-budair/hafs-an-asim/murattal',
  'Muhsin_Al_Qasim_192kbps': 'abdul-muhsin-al-qasim/hafs-an-asim/murattal',
  'Abdullah_Matroud_128kbps': 'abdullah-matroud/hafs-an-asim/murattal',
  'Salaah_AbdulRahman_Bukhatir_128kbps': 'salah-bukhatir/hafs-an-asim/murattal',
  'Fares_Abbad_64kbps': 'fares-abbad/hafs-an-asim/murattal',
  'Ali_Jaber_64kbps': 'ali-jaber/hafs-an-asim/murattal',
  'khalefa_al_tunaiji_64kbps': 'khalifa-al-tunaiji/hafs-an-asim/murattal',
  'mahmoud_ali_al_banna_32kbps': 'mahmoud-ali-al-banna/hafs-an-asim/murattal',
  'Mohammad_al_Tablaway_128kbps': 'mohammad-al-tablawi/hafs-an-asim/murattal',
  'Khaalid_Abdullaah_al-Qahtaanee_192kbps':
      'khalid-al-qahtani/hafs-an-asim/murattal',
  'Ahmed_Neana_128kbps': 'ahmed-neana/hafs-an-asim/murattal',
  'Muhammad_AbdulKareem_128kbps': 'muhammad-abdul-kareem/hafs-an-asim/murattal',
  'Ali_Hajjaj_AlSuesy_128kbps': 'ali-hajjaj-al-suwaisi/hafs-an-asim/murattal',
  'Sahl_Yassin_128kbps': 'sahl-yassin/hafs-an-asim/murattal',
  'Yaser_Salamah_128kbps': 'yasser-salamah/hafs-an-asim/murattal',
  'Akram_AlAlaqimy_128kbps': 'akram-al-alaqimi/hafs-an-asim/murattal',
  'Husary_128kbps_Mujawwad': 'husary/hafs-an-asim/mujawwad',
  'Minshawy_Mujawwad_192kbps': 'minshawi/hafs-an-asim/mujawwad',
  'Abdul_Basit_Mujawwad_128kbps': 'abdul-basit/hafs-an-asim/mujawwad',
  'Husary_Muallim_128kbps': 'husary/hafs-an-asim/muallim',
  'Ayman_Sowaid_64kbps': 'ayman-suwaid/hafs-an-asim/muallim',
  'warsh/warsh_ibrahim_aldosary_128kbps':
      'ibrahim-aldosary/warsh-an-nafi/murattal',
  'warsh/warsh_yassin_al_jazaery_64kbps':
      'yassin-al-jazaery/warsh-an-nafi/murattal',
};

/// Some of their old files were cut short, and are whole on our server.
const _cutShort = {
  'Husary_128kbps_Mujawwad',
  'warsh/warsh_ibrahim_aldosary_128kbps',
};

/// Gives the surahs downloaded by an older version their new folders, so they
/// are not downloaded again.
void moveOldDownloads(Directory root) {
  if (!root.existsSync()) return;
  for (final MapEntry(key: old, value: id) in oldReciters.entries) {
    final from = Directory(p.join(root.path, old));
    if (!from.existsSync()) continue;
    try {
      final to = Directory(p.join(root.path, id));
      if (_cutShort.contains(old) || to.existsSync()) {
        from.deleteSync(recursive: true);
      } else {
        to.parent.createSync(recursive: true);
        from.renameSync(to.path);
      }
    } on FileSystemException {
      // It is tried again at the next start.
    }
  }
}
