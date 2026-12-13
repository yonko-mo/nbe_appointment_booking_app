// PROVISIONAL dataset for a technical assessment.
//
// These branches come from two official lists that are about other services.
// Neither list says that a branch accepts appointment bookings.
//
// [A] Branches offering Western Union (source of the Arabic names):
//     https://www.nbe.com.eg/AssetsManager/0c77114f-0e08-4d82-a445-36e5f85ce447.pdf
// [B] Branches supporting accessibility (source of the English names and
//     addresses in the comments below; file metadata dated 2025-11-13):
//     https://www.nbe.com.eg/AssetsManager/99eef9a2-d128-477e-892b-a3c57561bda3.pdf
//
// The Arabic and English entries were matched by hand. Retrieved 2026-12-13.
//
// Names may be edited. IDs must not change once bookings exist.

import '../domain/models/branch.dart';

const List<Branch> staticBranches = [
  // Cairo

  // El Sabeen, Fifth Settlement: Banks Area, Fifth Settlement, New Cairo
  Branch(id: 'cairo_el_sabeen', name: 'السبعين'),
  // Sarayat El Maadi: 39 Street 10, Maadi
  Branch(id: 'cairo_sarayat_el_maadi', name: 'سرايات المعادى'),
  // Merghany: 36 El Thawra Street, Corner of Merghany Street, Heliopolis, Cairo
  Branch(id: 'cairo_merghany', name: 'الميرغنى'),
  // Abo Dawood El Zahery: 81 Abo Dawood El Zahery Street, Nasr City
  Branch(id: 'cairo_abo_dawood_el_zahery', name: 'ابوداود الظاهرى'),
  // Ahmed Fakhry: Nasr City
  Branch(id: 'cairo_ahmed_fakhry', name: 'احمد فخرى'),
  // Ain Shams: 68 Ain Shams Street, Ghoneim Towers
  Branch(id: 'cairo_ain_shams', name: 'عين شمس'),
  // Moqattam: 112 El Nafora Square, Moqattam
  Branch(id: 'cairo_moqattam', name: 'المقطم'),
  // El Khamsin, Zahraa El Maadi: 78/11, Section 13, El-Khamsin Street,
  // Zahraa El-Maadi, Cairo
  Branch(id: 'cairo_el_khamsin', name: 'الخمسين – زهراء المعادي'),

  // Giza

  // Dokki: 98 El-Tahrir Street, Dokki
  Branch(id: 'giza_dokki', name: 'الدقى'),
  // Sudan Street: 73 Sudan Street, Mohandessin, Giza
  Branch(id: 'giza_sudan_street', name: 'شارع السودان'),
  // Citymark Mall, Sheikh Zayed: Citymark Commercial and Administrative
  // Building, Sheikh Zayed city, Giza
  Branch(id: 'giza_citymark_mall', name: 'مول سيتي مارك – الشيخ زايد'),
  // Mostafa Kamel, King Faisal Street: 224, Intersection of Mostafa Kamel
  // Street with King Faisal Street - El-Taawon Station
  Branch(id: 'giza_mostafa_kamel_faisal', name: 'مصطفى كامل بفيصل'),

  // Alexandria

  // Moharram Bek: 25 El Rasafa Street, Moharram Bek
  Branch(id: 'alex_moharram_bek', name: 'محرم بك'),
  // Raml Second, El Seyouf: Gamila Bouhrid Street, Raml Second Police Station,
  // El Seyouf
  Branch(id: 'alex_raml_second', name: 'رمل ثان السيوف'),
];
