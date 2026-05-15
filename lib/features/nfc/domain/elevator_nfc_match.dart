/// NFC etiketi ile eşleşen asansör (Supabase `elevators` satırının özeti).
final class ElevatorNfcMatch {
  const ElevatorNfcMatch({
    required this.id,
    required this.buildingName,
    required this.status,
    this.nfcUid,
    this.uavtCode,
  });

  final String id;
  final String buildingName;
  final String status;
  final String? nfcUid;
  final String? uavtCode;
}
