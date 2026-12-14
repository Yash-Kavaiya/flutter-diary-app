/// Gentle writing prompts. One is shown each day on the home screen.
const writingPrompts = [
  'What made you smile today?',
  'What is one thing you want to remember about today?',
  'What drained your energy, and what gave it back?',
  'Who are you grateful for right now, and why?',
  'What did you learn today, big or small?',
  'What would make tomorrow a little better?',
  'Describe a moment today you want to keep.',
  'What is on your mind that you have not said out loud?',
  'What went better than you expected?',
  'What are you looking forward to this week?',
  'Where did you feel most like yourself today?',
  'What is one kind thing you did, or someone did for you?',
  'What is something you are proud of lately?',
  'If today had a title, what would it be?',
];

/// The prompt for a day. Stable through the day, changes at midnight.
String promptFor(DateTime day) {
  final dayNumber = DateTime.utc(
    day.year,
    day.month,
    day.day,
  ).difference(DateTime.utc(2026)).inDays;
  return writingPrompts[dayNumber % writingPrompts.length];
}
