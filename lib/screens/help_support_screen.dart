
import 'package:flutter/material.dart';

const Color _background = Color(0xFF101014);
const Color _surface = Color(0xFF1B1B23);
const Color _accent = Color(0xFFB69CFF);
const Color _secondary = Color(0xFFAAA7B5);

class HelpSupportScreen extends StatelessWidget {
  const HelpSupportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        title: const Text('Help and Support'),
        backgroundColor: _background,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'How can we help?',
            style: TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Find answers to common questions about using Eventra.',
            style: TextStyle(color: _secondary),
          ),
          const SizedBox(height: 25),
          const _HelpSection(
            icon: Icons.event_available_outlined,
            title: 'Events and discovery',
            questions: [
              _HelpQuestion(
                question: 'How can I discover events?',
                answer:
                    'Open the Home or Explore tab to browse published '
                    'events. You can search by event name, category, '
                    'or location and use category filters.',
              ),
              _HelpQuestion(
                question: 'How can I save an event?',
                answer:
                    'Tap the heart icon on an event card or event '
                    'details page. Your saved events will appear '
                    'in the Saved tab.',
              ),
            ],
          ),
          const SizedBox(height: 15),
          const _HelpSection(
            icon: Icons.confirmation_number_outlined,
            title: 'Bookings',
            questions: [
              _HelpQuestion(
                question: 'How do I book an event?',
                answer:
                    'Open an event, select Book tickets, choose the '
                    'ticket type and quantity, and complete the '
                    'booking process.',
              ),
              _HelpQuestion(
                question: 'Where can I see my bookings?',
                answer:
                    'Open your Profile and select My bookings to '
                    'view your booking records.',
              ),
              _HelpQuestion(
                question: 'What if my booking fails?',
                answer:
                    'Check your internet connection, event availability, '
                    'and remaining ticket quantity. If the problem '
                    'continues, contact your Eventra administrator.',
              ),
            ],
          ),
          const SizedBox(height: 15),
          const _HelpSection(
            icon: Icons.business_center_outlined,
            title: 'Organizer applications',
            questions: [
              _HelpQuestion(
                question: 'How can I become an organizer?',
                answer:
                    'Open your Profile and select Organizer application. '
                    'Submit the required information and documents. '
                    'Your application will be reviewed by an administrator.',
              ),
              _HelpQuestion(
                question: 'When can I publish events?',
                answer:
                    'After your organizer application is approved, '
                    'the required contract is signed, and an active '
                    'organizer license is issued, you can access '
                    'organizer functionality.',
              ),
            ],
          ),
          const SizedBox(height: 15),
          const _HelpSection(
            icon: Icons.account_circle_outlined,
            title: 'Account',
            questions: [
              _HelpQuestion(
                question: 'How can I view my account information?',
                answer:
                    'Open your Profile and select Personal information '
                    'to see your registered name, email address, '
                    'and account role.',
              ),
              _HelpQuestion(
                question: 'How do I sign out?',
                answer:
                    'Open your Profile or Settings and select Sign out.',
              ),
            ],
          ),
          const SizedBox(height: 25),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: _surface,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.support_agent, color: _accent, size: 30),
                SizedBox(height: 12),
                Text(
                  'Still need help?',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'For account, booking, or application issues, '
                  'contact your Eventra administrator.',
                  style: TextStyle(
                    color: _secondary,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HelpSection extends StatelessWidget {
  final IconData icon;
  final String title;
  final List<_HelpQuestion> questions;

  const _HelpSection({
    required this.icon,
    required this.title,
    required this.questions,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: _surface,
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        leading: Icon(icon, color: _accent),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        children: questions.map((item) {
          return ExpansionTile(
            title: Text(
              item.question,
              style: const TextStyle(fontSize: 14),
            ),
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            expandedCrossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.answer,
                style: const TextStyle(
                  color: _secondary,
                  height: 1.5,
                ),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }
}

class _HelpQuestion {
  final String question;
  final String answer;

  const _HelpQuestion({
    required this.question,
    required this.answer,
  });
}
