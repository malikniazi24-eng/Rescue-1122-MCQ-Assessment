import 'package:flutter/material.dart';
import 'exam_screen.dart';
import 'signature_footer.dart';

class DesignationScreen extends StatelessWidget {
  final String candidateEmail;
  final String candidateName;
  final String? registeredDesignation;

  const DesignationScreen({
    super.key,
    required this.candidateEmail,
    required this.candidateName,
    this.registeredDesignation,
  });

  static const List designations = [
    {'code': 'RSO', 'title': 'Rescue Safety Officer'},
    {'code': 'SC', 'title': 'Station Coordinator'},
    {'code': 'SI', 'title': 'Station Incharge'},
    {'code': 'LFR', 'title': 'Lead Fire Rescuer'},
    {'code': 'JCO', 'title': 'Junior Control Officer'},
    {'code': 'FDR', 'title': 'Fire & Drowning Rescuer'},
    {'code': 'EMT', 'title': 'Emergency Medical Technician'},
    {'code': 'HTV', 'title': 'Heavy Transport Vehicle Driver'},
    {'code': 'LTV', 'title': 'Light Transport Vehicle Driver'},
  ];

  static const Map cadreDesignation = {
    'code': 'CADRE',
    'title': 'CADRE MCQ Assessment',
  };

  void _selectDesignation(BuildContext context, String designationCode) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => ExamScreen(
          candidateEmail: candidateEmail,
          designation: designationCode,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isCommunityMember =
        registeredDesignation?.trim().toLowerCase() == 'community member';

    final visibleDesignations =
        isCommunityMember ? [cadreDesignation] : designations;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isCommunityMember
              ? 'CADRE MCQ Assessment'
              : 'Select Your Designation',
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                isCommunityMember
                    ? 'Community Member Assessment'
                    : 'Select Your Designation',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 6),
              Text(
                'Candidate: $candidateName',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey.shade700),
              ),
              if (isCommunityMember) ...[
                const SizedBox(height: 6),
                Text(
                  'Registered as Community Member • Access restricted to CADRE MCQ Assessment',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.indigo.shade700,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Expanded(
                child: GridView.builder(
                  itemCount: visibleDesignations.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: isCommunityMember ? 1 : 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: isCommunityMember ? 3.2 : 2.1,
                  ),
                  itemBuilder: (context, index) {
                    final item = visibleDesignations[index] as Map;
                    final code = (item['code'] ?? '').toString();
                    final title = (item['title'] ?? '').toString();

                    return Card(
                      elevation: 2,
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => _selectDesignation(context, code),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12.0,
                            vertical: 8.0,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                code,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleLarge
                                    ?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                title,
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const AppSignatureFooter(),
            ],
          ),
        ),
      ),
    );
  }
}