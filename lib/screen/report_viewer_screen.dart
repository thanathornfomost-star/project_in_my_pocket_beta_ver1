import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:project_in_my_pocket_beta_ver1/models/sample_report.dart';
import 'package:project_in_my_pocket_beta_ver1/theme/app_theme.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

class ReportViewerScreen extends StatefulWidget {
  final SampleReport report;

  const ReportViewerScreen({super.key, required this.report});

  @override
  State<ReportViewerScreen> createState() => _ReportViewerScreenState();
}

class _ReportViewerScreenState extends State<ReportViewerScreen> {
  final PdfViewerController _pdfController = PdfViewerController();
  WebViewController? _webController;
  bool _isLoading = true;
  bool _hasLoadError = false;

  Uri? get _reportUri {
    final uri = Uri.tryParse(widget.report.url);
    if (uri == null ||
        !uri.hasAuthority ||
        uri.host.isEmpty ||
        (uri.scheme != 'http' && uri.scheme != 'https')) {
      return null;
    }
    return uri;
  }

  @override
  void initState() {
    super.initState();
    if (widget.report.kind == ReportKind.web || kIsWeb) {
      final uri = _reportUri;
      if (uri == null) {
        _isLoading = false;
        _hasLoadError = true;
      } else {
        _webController = WebViewController();
        unawaited(_loadWebPage(uri));
      }
    } else if (_reportUri == null) {
      _isLoading = false;
      _hasLoadError = true;
    }
  }

  Future<void> _loadWebPage(Uri uri) async {
    final controller = _webController!;
    try {
      if (kIsWeb) {
        await controller.loadRequest(uri);
        if (!mounted) return;
        setState(() => _isLoading = false);
        return;
      }

      await controller.setJavaScriptMode(JavaScriptMode.unrestricted);
      await controller.setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (_) {
            if (!mounted) return;
            setState(() {
              _isLoading = true;
              _hasLoadError = false;
            });
          },
          onPageFinished: (_) {
            if (!mounted) return;
            setState(() => _isLoading = false);
          },
          onWebResourceError: (error) {
            if (error.isForMainFrame != false) {
              _showLoadError();
            }
          },
          onHttpError: (error) {
            if (error.request?.uri == uri &&
                (error.response?.statusCode ?? 0) >= 400) {
              _showLoadError();
            }
          },
        ),
      );
      await controller.loadRequest(uri);
    } on PlatformException {
      _showLoadError();
    }
  }

  void _showLoadError() {
    if (!mounted) return;
    setState(() {
      _isLoading = false;
      _hasLoadError = true;
    });
  }

  Future<void> _openSource() async {
    final uri = _reportUri;
    if (uri == null) {
      showAppSnackBar(
        context,
        'ลิงก์ต้นทางยังไม่ถูกระบุหรือไม่ถูกต้อง',
        isError: true,
      );
      return;
    }

    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!mounted) return;
      if (!opened) {
        showAppSnackBar(context, 'เปิดลิงก์ต้นทางไม่สำเร็จ', isError: true);
      }
    } on PlatformException {
      if (!mounted) return;
      showAppSnackBar(context, 'ไม่พบแอปสำหรับเปิดลิงก์นี้', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: buildGlassAppBar(
        title: Text(
          widget.report.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          TextButton.icon(
            onPressed: _openSource,
            icon: const Icon(Icons.open_in_new_rounded, size: 18),
            label: const Text('เปิดที่ต้นทาง'),
          ),
        ],
      ),
      body: AnimatedSkyBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                child: GlassTile(
                  borderRadius: 16,
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.info_outline_rounded,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'ไว้เรียนรู้โครงสร้างและวิธีเขียน ห้ามคัดลอก',
                              style: TextStyle(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'แหล่งที่มา: ${widget.report.source.isEmpty ? 'ยังไม่ระบุ' : widget.report.source}',
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (widget.report.kind == ReportKind.pdf &&
                  widget.report.highlights.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                  child: GlassTile(
                    borderRadius: 16,
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '💡 จุดที่ควรดู',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            for (final highlight in widget.report.highlights)
                              ActionChip(
                                label: Text(
                                  '${highlight.title} · หน้า ${highlight.page}',
                                ),
                                onPressed: _pdfController.isReady
                                    ? () => _pdfController.goToPage(
                                        pageNumber: highlight.page,
                                      )
                                    : null,
                                backgroundColor: Colors.white.withValues(
                                  alpha: 0.85,
                                ),
                                side: const BorderSide(color: AppColors.border),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: _buildPreview(),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPreview() {
    final uri = _reportUri;
    if (uri == null || _hasLoadError) {
      return _buildLoadError();
    }

    if (widget.report.kind == ReportKind.pdf && !kIsWeb) {
      return Stack(
        children: [
          PdfViewer.uri(
            uri,
            controller: _pdfController,
            params: PdfViewerParams(
              onDocumentLoadFinished: (documentRef, succeeded) {
                if (!mounted) return;
                setState(() {
                  _isLoading = false;
                  _hasLoadError = !succeeded;
                });
              },
            ),
          ),
          if (_isLoading) const Center(child: CircularProgressIndicator()),
        ],
      );
    }

    final controller = _webController;
    if (controller == null) {
      return _buildLoadError();
    }
    return Stack(
      children: [
        WebViewWidget(controller: controller),
        if (_isLoading) const Center(child: CircularProgressIndicator()),
      ],
    );
  }

  Widget _buildLoadError() {
    return Container(
      color: Colors.white.withValues(alpha: 0.92),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.link_off_rounded,
            size: 42,
            color: AppColors.textMuted,
          ),
          const SizedBox(height: 12),
          const Text(
            'โหลดตัวอย่างไม่สำเร็จ\nตรวจสอบการเชื่อมต่ออินเทอร์เน็ตหรือลิงก์ต้นทาง',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary, height: 1.5),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _openSource,
            icon: const Icon(Icons.open_in_new_rounded),
            label: const Text('เปิดที่ต้นทาง'),
          ),
        ],
      ),
    );
  }
}
