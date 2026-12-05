import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'candidate_storage.dart';
import 'designation_screen.dart';
import 'signature_footer.dart';

class LoginScreen extends StatefulWidget {
  final String? prefilledEmail;

  const LoginScreen({super.key, this.prefilledEmail});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  Map? _loggedInCandidate;
  String? _registeredDesignation;

  @override
  void initState() {
    super.initState();
    if (widget.prefilledEmail != null) {
      _emailController.text = widget.prefilledEmail!;
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  String _formatDateTime(dynamic rawDate) {
    if (rawDate == null || rawDate.toString().isEmpty) {
      return 'Date/Time not recorded';
    }
    final dt = DateTime.tryParse(rawDate.toString());
    if (dt == null) return rawDate.toString();

    final local = dt.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    final year = local.year.toString();

    final hour24 = local.hour;
    final period = hour24 >= 12 ? 'PM' : 'AM';
    final hour12 =
        (hour24 % 12 == 0 ? 12 : hour24 % 12).toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');

    return '$day-$month-$year  •  $hour12:$minute $period';
  }

  Future<String?> _fetchRegisteredDesignation(String email) async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('candidates')
          .doc(email.trim().toLowerCase())
          .get();
      if (doc.exists) {
        return doc.data()?['designation']?.toString();
      }
    } catch (_) {}
    return null;
  }

  Future<void> _handleLogin() async {
    final candidate = await CandidateStorage.loginCandidate(
      email: _emailController.text,
      password: _passwordController.text,
    );

    if (!mounted) return;

    if (candidate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: Colors.red,
          content: Text('Invalid email/password or account not verified.'),
        ),
      );
      return;
    }

    final email = (candidate['email'] ?? _emailController.text).toString();
    final designation = await _fetchRegisteredDesignation(email);

    if (!mounted) return;
    setState(() {
      _loggedInCandidate = candidate;
      _registeredDesignation = designation;
    });
  }

  @override
  Widget build(BuildContext context) {
    final attempts = (_loggedInCandidate?['attempts'] as List?) ?? [];
    final isCommunityMember =
        _registeredDesignation?.trim().toLowerCase() == 'community member';

    return Scaffold(
      appBar: AppBar(title: const Text('Candidate Login')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _loggedInCandidate == null
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Log In to Your Account',
                        style:
                            Theme.of(context).textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                      ),
                      const SizedBox(height: 6),
                      const Text('Enter your registered email and password.'),
                      const SizedBox(height: 20),
                      TextField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                          labelText: 'Email Address',
                          prefixIcon: Icon(Icons.email_outlined),
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _passwordController,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'Password',
                          prefixIcon: Icon(Icons.lock_outline),
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 20),
                      FilledButton.icon(
                        onPressed: _handleLogin,
                        icon: const Icon(Icons.login),
                        label: const Padding(
                          padding: EdgeInsets.symmetric(vertical: 14.0),
                          child: Text('Log In'),
                        ),
                      ),
                    ],
                  )
                : Card(
                    elevation: 2,
                    child: Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Icon(Icons.verified,
                              color: Colors.green, size: 56),
                          const SizedBox(height: 12),
                          Text(
                            'Welcome, ${_loggedInCandidate!['name']}',
                            textAlign: TextAlign.center,
                            style: Theme.of(context)
                                .textTheme
                                .headlineSmall
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Email: ${_loggedInCandidate!['email']}',
                            textAlign: TextAlign.center,
                          ),
                          if (_registeredDesignation != null &&
                              _registeredDesignation!.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              'Role: $_registeredDesignation',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.indigo.shade700,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                          const SizedBox(height: 8),
                          Text(
                            'Total Attempts: ${attempts.length}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 20),
                          FilledButton.icon(
                            onPressed: () async {
                              final email = (_loggedInCandidate!['email'] ?? '')
                                  .toString();
                              final name = (_loggedInCandidate!['name'] ?? '')
                                  .toString();

                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => DesignationScreen(
                                    candidateEmail: email,
                                    candidateName: name,
                                    registeredDesignation:
                                        _registeredDesignation,
                                  ),
                                ),
                              );

                              final refreshed =
                                  await CandidateStorage.getCandidateByEmail(
                                      email);
                              if (refreshed != null && mounted) {
                                setState(() {
                                  _loggedInCandidate = refreshed;
                                });
                              }
                            },
                            icon: const Icon(Icons.badge_outlined),
                            label: Padding(
                              padding:
                                  const EdgeInsets.symmetric(vertical: 14.0),
                              child: Text(
                                isCommunityMember
                                    ? 'Start CADRE MCQ Assessment'
                                    : 'Select Designation & Start Exam',
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),
                          const Text(
                            'Exam Attempt History',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          if (attempts.isEmpty)
                            const Text(
                                'No attempts yet. Tap above to start your assessment.')
                          else
                            ...attempts.map((att) {
                              final map = att is Map ? att : {};
                              final attemptNo = map['attempt'] ?? '-';
                              final designation =
                                  (map['designation'] ?? 'General').toString();
                              final score = map['score'] ?? 0;
                              final total = map['total'] ?? 0;
                              final formattedDateTime =
                                  _formatDateTime(map['date']);

                              return Card(
                                margin: const EdgeInsets.symmetric(vertical: 4),
                                child: ListTile(
                                  leading:
                                      CircleAvatar(child: Text('#$attemptNo')),
                                  title: Text(
                                      'Attempt $attemptNo  •  $designation'),
                                  subtitle: Text(formattedDateTime),
                                  trailing: Text(
                                    '$score / $total Marks',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              );
                            }),
                        ],
                      ),
                    ),
                  ),
            const SizedBox(height: 16),
            const AppSignatureFooter(),
          ],
        ),
      ),
    );
  }
}