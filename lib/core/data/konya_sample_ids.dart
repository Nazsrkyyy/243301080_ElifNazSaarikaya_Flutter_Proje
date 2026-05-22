/// Konya örnek veri seti — ERD/SQL U-01, E-01 ile hizalı sabit UUID.
abstract final class KonyaSampleIds {
  static const seedMarkerElevator = '00000000-0000-4000-b002-000000000001';

  static String user(int n) =>
      '00000000-0000-4000-b001-${n.toString().padLeft(12, '0')}';

  static String elevator(int n) =>
      '00000000-0000-4000-b002-${n.toString().padLeft(12, '0')}';

  static String workOrder(int n) =>
      '00000000-0000-4000-b003-${n.toString().padLeft(12, '0')}';

  static String report(int n) =>
      '00000000-0000-4000-b004-${n.toString().padLeft(12, '0')}';

  static String alert(int n) =>
      '00000000-0000-4000-b005-${n.toString().padLeft(12, '0')}';

  static String telemetry(int n) =>
      '00000000-0000-4000-b006-${n.toString().padLeft(12, '0')}';

  static String demoEmail(int userIndex) =>
      'u${userIndex.toString().padLeft(2, '0')}@konya-asansor.demo';

  static const demoPassword = 'Demo123!';
}
