final class SseEvent {
  const SseEvent({required this.name, required this.data});

  final String name;
  final Map<String, dynamic> data;
}
