/// Saha için kısa bakım talimatları (TS EN 81-80 / 13015 çerçevesinde genel hatırlatmalar).
final class MaintenanceInstructionSection {
  const MaintenanceInstructionSection({
    required this.title,
    required this.items,
  });

  final String title;
  final List<String> items;
}

List<MaintenanceInstructionSection> maintenanceInstructionSections() {
  return const [
    MaintenanceInstructionSection(
      title: 'Günlük / her vardiya',
      items: [
        'Kabin aydınlatması, acil çağrı ve interkom çalışıyor mu kontrol edin.',
        'Kapı fotosel ve kenar baskı şeritleri temiz ve hasarsız olmalı.',
        'Kuyu ve makine dairesi erişimleri kilitli; yabancı malzeme bırakılmamalı.',
      ],
    ),
    MaintenanceInstructionSection(
      title: 'Halat ve süspansiyon',
      items: [
        'Halatlarda yerel incelme, düzleşme, korozyon ve anormal titreşim arayın.',
        'Bağlantı noktalarında gevşeklik veya olağandışı yağ sızıntısı olmamalı.',
        'Kompenzasyon zinciri/halatı gerginlik ve hizalama için üretici talimatına uyun.',
      ],
    ),
    MaintenanceInstructionSection(
      title: 'Fren ve güvenlik devreleri',
      items: [
        'Elektromekanik fren hava aralığı ve yüzey teması üretici değerlerine uygun olmalı.',
        'Limit switch, kabin ve karşı ağırlık tamponları fiziksel olarak kontrol edilmeli.',
        'Kuyu dibinde acil durdurma ve bakım modu etiketleri okunaklı olmalı.',
      ],
    ),
    MaintenanceInstructionSection(
      title: 'Kapı sistemi',
      items: [
        'Kapı kapanma kuvveti ve süresi regülasyonlara uygun test edilmeli.',
        'Kilitli katlarda kapı kilidi ve elektriksel emniyet zinciri doğrulanmalı.',
      ],
    ),
    MaintenanceInstructionSection(
      title: 'Kayıt ve raporlama',
      items: [
        'Bulguları bakım formunda not edin; fotoğraf ekleyerek AI risk özetini destekleyin.',
        'Kritik güvenlik bulgusunda asansörü trafikten alma prosedürünü uygulayın.',
      ],
    ),
  ];
}
