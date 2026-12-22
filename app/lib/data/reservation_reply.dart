enum ReservationReply { confirmed, conflict, expired, cancelled }

typedef ReservationRequest = ({
  String id,
  String site,
  String slot,
  bool cancel,
});

ReservationReply decodeReservationReply(
  ReservationRequest request,
  int status,
  Map<String, dynamic> json,
) {
  if (json.length != 4 ||
      json['id'] != request.id ||
      json['site'] != request.site ||
      json['slot'] != request.slot) {
    throw const FormatException('Mismatched reservation');
  }
  return switch ((status, json['state'], request.cancel)) {
    (200, 'confirmed', false) => ReservationReply.confirmed,
    (200, 'cancelled', _) => ReservationReply.cancelled,
    (409, 'conflict', false) => ReservationReply.conflict,
    (409, 'expired', false) => ReservationReply.expired,
    _ => throw const FormatException('Invalid reservation response'),
  };
}
