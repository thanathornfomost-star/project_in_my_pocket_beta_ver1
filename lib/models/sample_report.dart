enum ReportKind { pdf, web }

enum ReportRights { own, permitted, publicLink }

class ReportHighlight {
  final String title;
  final int page;

  const ReportHighlight({required this.title, required this.page});
}

class SampleReport {
  final String id;
  final String title;
  final int year;
  final String contest;
  final String category;
  final String summary;
  final List<String> tags;
  final String url;
  final ReportKind kind;
  final String source;
  final ReportRights rights;
  final List<ReportHighlight> highlights;

  const SampleReport({
    required this.id,
    required this.title,
    required this.year,
    required this.contest,
    required this.category,
    required this.summary,
    required this.tags,
    required this.url,
    required this.kind,
    required this.source,
    required this.rights,
    required this.highlights,
  });

  String get rightsLabel => switch (rights) {
    ReportRights.own => 'เจ้าของผลงาน',
    ReportRights.permitted => 'ได้รับอนุญาต',
    ReportRights.publicLink => 'ลิงก์สาธารณะ',
  };

  bool matches(String q) {
    final query = q.trim().toLowerCase();
    if (query.isEmpty) return true;

    final content = [
      title,
      year.toString(),
      contest,
      category,
      summary,
      ...tags,
      source,
      rightsLabel,
    ].join(' ').toLowerCase();
    return content.contains(query);
  }
}
