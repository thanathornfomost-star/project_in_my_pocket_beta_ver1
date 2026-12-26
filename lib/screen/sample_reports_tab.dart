import 'package:material_ui/material_ui.dart';
import 'package:project_in_my_pocket_beta_ver1/models/sample_report.dart';
import 'package:project_in_my_pocket_beta_ver1/screen/report_viewer_screen.dart';
import 'package:project_in_my_pocket_beta_ver1/theme/app_theme.dart';

class SampleReportsTab extends StatefulWidget {
  final List<SampleReport> reports;

  const SampleReportsTab({super.key, required this.reports});

  @override
  State<SampleReportsTab> createState() => _SampleReportsTabState();
}

class _SampleReportsTabState extends State<SampleReportsTab> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedContest = '';

  List<String> get _contests =>
      widget.reports
          .map((report) => report.contest)
          .where((contest) => contest.trim().isNotEmpty)
          .toSet()
          .toList()
        ..sort();

  List<SampleReport> get _filteredReports {
    final query = _searchController.text.trim().toLowerCase();
    return widget.reports
        .where((report) => report.matches(query))
        .where(
          (report) =>
              _selectedContest.isEmpty || report.contest == _selectedContest,
        )
        .toList();
  }

  @override
  void didUpdateWidget(covariant SampleReportsTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_selectedContest.isNotEmpty && !_contests.contains(_selectedContest)) {
      _selectedContest = '';
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final contests = _contests;
    final filteredReports = _filteredReports;

    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              textInputAction: TextInputAction.search,
              decoration: const InputDecoration(
                hintText: 'ค้นหาชื่อ รายการแข่งขัน หรือแท็ก',
                prefixIcon: Icon(Icons.search_rounded),
                suffixIcon: Icon(Icons.manage_search_rounded),
              ),
            ),
          ),
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _contestChip('ทั้งหมด', ''),
                for (final contest in contests) _contestChip(contest, contest),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: filteredReports.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'ไม่พบเล่มตัวอย่างที่ตรงกับการค้นหา',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    itemCount: filteredReports.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final report = filteredReports[index];
                      return GlassTile(
                        borderRadius: 18,
                        padding: const EdgeInsets.all(16),
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (context) =>
                                  ReportViewerScreen(report: report),
                            ),
                          );
                        },
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${report.contest} · ${report.year > 0 ? report.year : 'ไม่ระบุปี'} · ${report.category}',
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 7),
                            Text(
                              report.title,
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              report.summary,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                height: 1.4,
                              ),
                            ),
                            if (report.tags.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                children: [
                                  for (final tag in report.tags)
                                    Chip(
                                      label: Text(tag),
                                      visualDensity: VisualDensity.compact,
                                      labelStyle: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.textSecondary,
                                      ),
                                      backgroundColor: AppColors.skyTint,
                                      side: BorderSide.none,
                                    ),
                                ],
                              ),
                            ],
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                const Icon(
                                  Icons.shield_outlined,
                                  size: 15,
                                  color: AppColors.textMuted,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  report.rightsLabel,
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 12,
                                  ),
                                ),
                                const Spacer(),
                                const Icon(
                                  Icons.chevron_right_rounded,
                                  color: AppColors.textMuted,
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _contestChip(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: _selectedContest == value,
        onSelected: (_) => setState(() => _selectedContest = value),
        selectedColor: AppColors.primary.withValues(alpha: 0.14),
        labelStyle: TextStyle(
          color: _selectedContest == value
              ? AppColors.primary
              : AppColors.textSecondary,
          fontWeight: FontWeight.w600,
        ),
        side: BorderSide(
          color: _selectedContest == value
              ? AppColors.primary.withValues(alpha: 0.35)
              : AppColors.border,
        ),
      ),
    );
  }
}
