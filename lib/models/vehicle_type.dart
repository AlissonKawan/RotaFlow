enum VehicleType {
  moto,
  carro;

  String get label => switch (this) {
        VehicleType.moto => 'Moto',
        VehicleType.carro => 'Carro',
      };

  bool get tracksKm => this == VehicleType.moto;

  static VehicleType fromName(String? raw) {
    if (raw == 'carro') return VehicleType.carro;
    return VehicleType.moto;
  }
}
