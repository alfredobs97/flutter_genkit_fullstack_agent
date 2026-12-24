import 'dart:ui';

import '../../data/conference_store.dart';
import '../design/colors.dart';

/// Rooms keep their colour in every view of the same conference.
Color Function(String? room) roomColorsOf(ConferenceStore store) {
  final names = roomsOf(store);
  return (room) => room == null
      ? Pastel.grey
      : Pastel.rooms[names.indexOf(room) % Pastel.rooms.length];
}

List<String> roomsOf(ConferenceStore store) =>
    {for (final talk in store.talks) ?talk.room}.toList()..sort();
