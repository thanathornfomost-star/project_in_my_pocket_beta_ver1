import 'package:material_ui/material_ui.dart';
import 'package:project_in_my_pocket_beta_ver1/data/sample_reports_data.dart';
import 'package:project_in_my_pocket_beta_ver1/screen/sample_reports_tab.dart';
import 'package:project_in_my_pocket_beta_ver1/theme/app_theme.dart';
import 'package:project_in_my_pocket_beta_ver1/util/page_transition.dart';

/// หน้าจอหลักสำหรับแสดงรายการหัวข้อการเรียนรู้
class LearnScreen extends StatelessWidget {
  const LearnScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: buildGlassAppBar(
          title: const Text('คลังความรู้'),
          automaticallyImplyLeading: false,
        ),
        body: Column(
          children: [
            Material(
              color: Colors.white.withValues(alpha: 0.84),
              child: const TabBar(
                tabs: [
                  Tab(text: 'คู่มือ'),
                  Tab(text: 'เล่มตัวอย่าง'),
                ],
              ),
            ),
            Expanded(
              child: TabBarView(
                children: [
                  const _GuidesTab(),
                  SampleReportsTab(reports: sampleReports),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GuidesTab extends StatelessWidget {
  const _GuidesTab();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: AppColors.primaryGradient,
              borderRadius: BorderRadius.circular(24),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '📚 คู่มือทำโครงงาน',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'เลือกประเภทโครงงานเพื่อดูขั้นตอนและเทคนิคแบบละเอียด',
                  style: TextStyle(color: Colors.white70, fontSize: 13.5),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const LearningTopicCard(
            icon: Icons.public_rounded,
            accentColor: Color(0xFF0EA5E9),
            title: 'โครงการด้านสังคม',
            description: 'แนวทางการเขียนโครงการเพื่อพัฒนาสังคมและชุมชน',
            details:
                'โครงการด้านสังคม (Social Project)\nขั้นตอนการทำโครงการด้านสังคมแบบละเอียด\n\nขั้นที่ 1 — สำรวจและระบุปัญหาสังคมที่แท้จริง\n\nลงพื้นที่หรือพูดคุยกับกลุ่มเป้าหมายจริง เพื่อเข้าใจปัญหาจากมุมมองของผู้ที่ได้รับผลกระทบโดยตรง ไม่ใช่คิดปัญหาขึ้นเองจากภายนอก\n\nขั้นที่ 2 — วิเคราะห์สาเหตุของปัญหา\n\nใช้เครื่องมือช่วยคิด เช่น แผนผังก้างปลา (Fishbone Diagram) หรือ 5 Whys เพื่อหาสาเหตุรากของปัญหา ไม่ใช่แค่แก้ปลายเหตุ\n\nขั้นที่ 3 — กำหนดกลุ่มเป้าหมายและวัตถุประสงค์\n\nระบุให้ชัดว่าใครคือผู้ได้รับประโยชน์ และผลลัพธ์ที่ต้องการเห็นคืออะไร (เช่น ลดขยะในชุมชนลง 30% ภายใน 3 เดือน)\n\nขั้นที่ 4 — ออกแบบแนวทางแก้ปัญหา/กิจกรรม\n\nระดมสมองหาแนวทางหลายแบบ แล้วเลือกแนวทางที่เหมาะกับทรัพยากรและบริบทของพื้นที่จริง\nวางแผนงาน (action plan) ระบุ ใครทำอะไร เมื่อไหร่ ใช้ทรัพยากรอะไรบ้าง\n\nขั้นที่ 5 — ประสานงานและหาภาคีร่วมมือ\n\nติดต่อหน่วยงานท้องถิ่น ผู้นำชุมชน หรืออาสาสมัคร เพื่อให้โครงการดำเนินไปอย่างยั่งยืนและได้รับการยอมรับ\n\nขั้นที่ 6 — ลงมือปฏิบัติจริง\n\nดำเนินกิจกรรมตามแผน พร้อมมีระบบติดตามความคืบหน้าระหว่างทาง (เช่น รายงานรายสัปดาห์)\nเตรียมแผนสำรองหากสถานการณ์หน้างานไม่เป็นไปตามคาด\n\nขั้นที่ 7 — ประเมินผลกระทบ (Impact Evaluation)\n\nเปรียบเทียบสถานการณ์ก่อน-หลังทำโครงการด้วยข้อมูลที่จับต้องได้ (เชิงปริมาณ เช่น จำนวนคนที่ได้รับประโยชน์ หรือเชิงคุณภาพ เช่น ความพึงพอใจ)\nเก็บคำบอกเล่า (testimonial) จากผู้ได้รับผลกระทบเพื่อสะท้อนคุณค่าที่แท้จริง\n\nขั้นที่ 8 — สรุปบทเรียนและวางแผนความยั่งยืน\n\nถอดบทเรียนว่าอะไรได้ผล อะไรควรปรับปรุง\nวางแผนว่าจะทำอย่างไรให้ผลลัพธ์ของโครงการอยู่ต่อได้แม้โครงการจบลง (เช่น ส่งมอบให้ชุมชนดูแลต่อเอง)',
          ),
          const SizedBox(height: 12),
          const LearningTopicCard(
            icon: Icons.code_rounded,
            accentColor: Color(0xFF2563EB),
            title: 'โครงการ NSC',
            description: 'เคล็ดลับและแนวทางสำหรับเตรียมโครงการส่งประกวด NSC',
            details:
                'โครงการ NSC (National Software Contest)\n\nความเป็นมาโดยย่อ: จัดโดย NECTEC/สวทช. เริ่มต้นในปี 2537 และเปลี่ยนชื่อเป็น NSC ในปี 2542 เป็นเวทีประกวดพัฒนาซอฟต์แวร์ระดับประเทศสำหรับนักเรียน-นักศึกษา ผู้ชนะแต่ละประเภทได้รับถ้วยพระราชทาน\n\nขั้นตอนการทำโครงการ NSC แบบละเอียด\n\nขั้นที่ 1 — เลือกประเภทการแข่งขันให้เหมาะกับทีม NSC แบ่งหมวดหมู่หลายด้าน เช่น ซอฟต์แวร์เพื่อการศึกษา, ซอฟต์แวร์เพื่อความบันเทิง/เกม, ซอฟต์แวร์สำหรับผู้พิการ/ผู้สูงอายุ, ซอฟต์แวร์ด้าน IoT/ระบบสมองกลฝังตัว, ซอฟต์แวร์เพื่อการพัฒนาชนบทและการเกษตร ฯลฯ\n\nเลือกหมวดที่ทีมมีความถนัดจริง (เขียนโค้ด, ออกแบบ UX, ฮาร์ดแวร์) มากกว่าเลือกตามกระแส\nอ่านคู่มือการแข่งขันของปีนั้นให้ครบ เพราะเกณฑ์และหมวดอาจเปลี่ยนทุกปี\n\nขั้นที่ 2 — ตั้งทีมและหาที่ปรึกษา\n\nทีมทั่วไปมี 1-3 คน ควรมีทักษะเสริมกัน เช่น คนเขียนโปรแกรม + คนออกแบบ + คนคิดฟีเจอร์/ทดสอบ\nหาอาจารย์ที่ปรึกษาที่มีประสบการณ์ด้านเทคนิคตรงกับหัวข้อ เพื่อช่วยตรวจสอบความเป็นไปได้และแนะแนวทางแก้ปัญหาทางเทคนิค\n\nขั้นที่ 3 — คิดหัวข้อ (Ideation)\n\nเริ่มจาก "ปัญหาจริง" ที่พบเจอ ไม่ใช่เริ่มจาก "อยากใช้เทคโนโลยีอะไร"\nตรวจสอบว่ามีคนทำโปรแกรมลักษณะนี้ไปแล้วหรือยัง ถ้ามี ต้องหาจุดต่างที่ชัดเจน (Unique Selling Point)\nเขียน Proposal สั้นๆ ระบุ: ปัญหา, กลุ่มเป้าหมาย, แนวทางแก้, เทคโนโลยีที่จะใช้\n\nขั้นที่ 4 — ออกแบบระบบ\n\nทำ Flowchart หรือ Use Case Diagram ก่อนลงมือเขียนโค้ด\nออกแบบฐานข้อมูล (ถ้ามี) และสถาปัตยกรรมระบบ (เช่น client-server, mobile app, IoT)\nวางแผน UI/UX คร่าวๆ (wireframe) ก่อนพัฒนาจริง เพื่อลดการแก้งานซ้ำ\n\nขั้นที่ 5 — พัฒนาโปรแกรม (Development)\n\nแบ่งงานเป็น sprint สั้นๆ (เช่น รายสัปดาห์) มี milestone ชัดเจน\nทำ Version Control (เช่น Git) เพื่อป้องกันงานหาย และย้อนดูความคืบหน้าได้\nเขียนเทสหรือทดสอบฟังก์ชันย่อยระหว่างพัฒนา อย่ารอไปทดสอบตอนใกล้ส่ง\n\nขั้นที่ 6 — ทดสอบและเก็บรายละเอียด\n\nทดสอบกับผู้ใช้จริงกลุ่มเล็กๆ (user testing) เพื่อดูปัญหาการใช้งานจริง\nแก้ bug และปรับ UX จากฟีดแบ็ก\nใช้เครื่องมือตรวจสอบการคัดลอกผลงาน (เช่น CopyCatch ที่ NSC ใช้ตรวจ) เพื่อให้แน่ใจว่างานเป็นต้นฉบับ\n\nขั้นที่ 7 — เตรียมเอกสารและการนำเสนอ\n\nเขียนรายงานโครงการตามฟอร์แมตที่ NSC กำหนด ระบุปัญหา, วัตถุประสงค์, วิธีการ, ผลลัพธ์\nทำสไลด์นำเสนอที่กระชับ เน้น Demo จริงมากกว่าทฤษฎี\nซ้อมพูดนำเสนอและตอบคำถามกรรมการ (มักถามเชิงลึกเรื่องเทคนิคและความเป็นไปได้ในการใช้งานจริง)\n\nเคล็ดลับที่กรรมการมักให้ความสำคัญ: ความคิดสร้างสรรค์ / การแก้ปัญหาที่ใช้งานได้จริง / ความสมบูรณ์ของตัวโปรแกรม (ไม่ใช่แค่ไอเดีย) / การนำเสนอที่ตอบคำถามได้ตรงประเด็น',
          ),
          const SizedBox(height: 12),
          const LearningTopicCard(
            icon: Icons.science_rounded,
            accentColor: Color(0xFF0891B2),
            title: 'โครงการวิทยาศาสตร์',
            description:
                'ขั้นตอนการทำโครงงานวิทยาศาสตร์ ตั้งแต่เริ่มต้นจนนำเสนอ',
            details:
                'โครงงานวิทยาศาสตร์ (Science Project)\nขั้นตอนการทำโครงงานวิทยาศาสตร์แบบละเอียด\n\nขั้นที่ 1 — สังเกตและตั้งคำถาม\n\nเริ่มจากสิ่งที่สังเกตเห็นในชีวิตประจำวันแล้วสงสัย เช่น "ทำไมใบไม้บางชนิดร่วงเร็วกว่า"\nตั้งคำถามให้เฉพาะเจาะจง วัดผลได้ ไม่กว้างเกินไป\n\nขั้นที่ 2 — ค้นคว้าข้อมูลพื้นฐาน\n\nอ่านทฤษฎี งานวิจัยที่เกี่ยวข้องมาก่อน เพื่อไม่ทำซ้ำสิ่งที่มีคำตอบอยู่แล้ว และช่วยตั้งสมมติฐานได้แม่นยำขึ้น\n\nขั้นที่ 3 — ตั้งสมมติฐาน (Hypothesis)\n\nเขียนในรูปแบบ "ถ้า...แล้ว...จะเกิด..." เช่น "ถ้าเพิ่มความเข้มแสง พืชจะโตเร็วขึ้น"\n\nขั้นที่ 4 — ออกแบบการทดลอง\n\nกำหนดตัวแปร 3 ชนิดให้ชัดเจน:\nตัวแปรต้น (Independent): สิ่งที่เราจงใจเปลี่ยน\nตัวแปรตาม (Dependent): สิ่งที่เราวัดผล\nตัวแปรควบคุม (Controlled): สิ่งที่ต้องคงที่ไม่ให้กระทบผลการทดลอง\nกำหนดจำนวนซ้ำ (repetition) ของการทดลองเพื่อความน่าเชื่อถือทางสถิติ\nเตรียมอุปกรณ์และวิธีเก็บข้อมูลให้เป็นระบบ (ตารางบันทึกผล)\n\nขั้นที่ 5 — ลงมือทดลองและเก็บข้อมูล\n\nบันทึกข้อมูลอย่างละเอียดทุกครั้ง รวมถึงเหตุการณ์ผิดปกติที่เกิดขึ้นระหว่างทดลอง\nถ่ายภาพ/วิดีโอประกอบเพื่อใช้ยืนยันผลตอนนำเสนอ\n\nขั้นที่ 6 — วิเคราะห์ผล\n\nนำข้อมูลมาแสดงเป็นกราฟ/ตาราง เปรียบเทียบกับสมมติฐานที่ตั้งไว้\nใช้สถิติพื้นฐาน (ค่าเฉลี่ย, ส่วนเบี่ยงเบนมาตรฐาน) ถ้าข้อมูลมีจำนวนมากพอ\n\nขั้นที่ 7 — สรุปผลและอภิปราย\n\nสรุปว่าสมมติฐานเป็นจริงหรือไม่ อธิบายเหตุผลเชิงวิทยาศาสตร์\nกล่าวถึงข้อจำกัดของการทดลองและแนวทางพัฒนาต่อ\n\nขั้นที่ 8 — เขียนรายงานและนำเสนอ\n\nโครงสร้างรายงานทั่วไป: บทคัดย่อ → ที่มาและความสำคัญ → วัตถุประสงค์ → สมมติฐาน → วิธีดำเนินการ → ผลการทดลอง → สรุปและอภิปรายผล → เอกสารอ้างอิง',
          ),
          const SizedBox(height: 12),
          const LearningTopicCard(
            icon: Icons.analytics_rounded,
            accentColor: Color(0xFF0284C7),
            title: 'โครงการวิจัย',
            description:
                'เรียนรู้โครงสร้างและวิธีการเขียนรายงานการวิจัยฉบับสมบูรณ์',
            details:
                'โครงงานวิจัย (Research Project)\nขั้นตอนการทำโครงงานวิจัยแบบละเอียด\n\nขั้นที่ 1 — กำหนดหัวข้อและขอบเขตวิจัย\n\nเลือกหัวข้อที่มีความชัดเจนว่าจะ "ตอบคำถามอะไร" ไม่กว้างจนทำไม่ทัน ไม่แคบจนไม่มีข้อมูลสนับสนุน\n\nขั้นที่ 2 — ทบทวนวรรณกรรม (Literature Review)\n\nรวบรวมงานวิจัย บทความ ทฤษฎีที่เกี่ยวข้อง เพื่อดูว่ามีใครศึกษาเรื่องนี้แล้วบ้าง ผลเป็นอย่างไร\nใช้เพื่อหาช่องว่างงานวิจัย (research gap) ที่งานของเรายังไม่มีใครตอบ\n\nขั้นที่ 3 — ตั้งคำถามวิจัย/สมมติฐาน/กรอบแนวคิด\n\nเขียนคำถามวิจัยหลักและคำถามย่อย\nสร้างกรอบแนวคิด (conceptual framework) แสดงความสัมพันธ์ของตัวแปรที่ศึกษา\n\nขั้นที่ 4 — เลือกวิธีวิจัย (Methodology)\n\nเชิงปริมาณ (Quantitative): ใช้แบบสอบถาม การทดลอง วิเคราะห์ด้วยสถิติ เหมาะกับข้อมูลที่วัดเป็นตัวเลขได้\nเชิงคุณภาพ (Qualitative): ใช้การสัมภาษณ์ สังเกตการณ์ วิเคราะห์เชิงเนื้อหา เหมาะกับการเข้าใจปรากฏการณ์เชิงลึก\nกำหนดกลุ่มตัวอย่าง วิธีการสุ่ม และขนาดตัวอย่างให้เหมาะสม\n\nขั้นที่ 5 — สร้างเครื่องมือวิจัย\n\nออกแบบแบบสอบถาม/แบบสัมภาษณ์ ทดสอบความน่าเชื่อถือ (reliability) และความตรง (validity) ก่อนนำไปใช้จริง\n\nขั้นที่ 6 — เก็บข้อมูลภาคสนาม\n\nวางแผนช่วงเวลาและพื้นที่เก็บข้อมูลให้ชัดเจน\nคำนึงถึงจริยธรรมการวิจัย เช่น การขอความยินยอมจากผู้ให้ข้อมูล การรักษาความลับ\n\nขั้นที่ 7 — วิเคราะห์ข้อมูล\n\nเชิงปริมาณ: ใช้โปรแกรมสถิติ (เช่น SPSS, Excel) วิเคราะห์ตามสมมติฐาน\nเชิงคุณภาพ: จัดหมวดหมู่เนื้อหา (coding) หาแก่นเรื่อง (theme) ที่ปรากฏซ้ำๆ\n\nขั้นที่ 8 — เขียนรายงานวิจัยฉบับสมบูรณ์\n\nโครงสร้างทั่วไป: บทนำ → ทบทวนวรรณกรรม → วิธีดำเนินการวิจัย → ผลการวิจัย → อภิปรายผล → สรุปและข้อเสนอแนะ → เอกสารอ้างอิง\nอ้างอิงแหล่งข้อมูลให้ถูกต้องตามรูปแบบที่กำหนด (APA, Chicago ฯลฯ)',
          ),
        ],
      ),
    );
  }
}

// ignore: unused_element
class _LearningHeroCard extends StatelessWidget {
  const _LearningHeroCard();

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(26),
      child: SizedBox(
        height: 258,
        width: double.infinity,
        child: Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            const Positioned.fill(child: ColoredBox(color: Color(0xFFE5091D))),
            const Positioned.fill(
              child: CustomPaint(painter: _LearningHeroPainter()),
            ),
            Positioned(
              top: 8,
              right: -48,
              child: Transform.rotate(
                angle: -0.55,
                child: Container(
                  width: 290,
                  height: 78,
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: const Color(0xFF17191D),
                    borderRadius: BorderRadius.circular(42),
                    border: Border.all(
                      color: const Color(0xFF42464D),
                      width: 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.3),
                        blurRadius: 16,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(36),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: const BoxDecoration(
                            color: Color(0xFFFFEEF0),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.grid_view_rounded,
                            color: Color(0xFFE5091D),
                            size: 23,
                          ),
                        ),
                        const SizedBox(width: 18),
                        const Icon(
                          Icons.graphic_eq_rounded,
                          color: Color(0xFFB8BBC1),
                          size: 26,
                        ),
                        const Spacer(),
                        const Icon(
                          Icons.auto_awesome_rounded,
                          color: Color(0xFFB8BBC1),
                          size: 22,
                        ),
                        const SizedBox(width: 10),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const Positioned(
              left: 20,
              right: 16,
              bottom: 17,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'LEARN  /  CREATE',
                    style: TextStyle(
                      color: Color(0xFF64748B),
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.8,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'คิดไอเดียให้เป็นจริง',
                    style: TextStyle(
                      color: Color(0xFF0B1739),
                      fontSize: 23,
                      fontWeight: FontWeight.w900,
                      height: 1.15,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'คู่มือและแนวทางเริ่มต้นทำโครงงาน',
                    style: TextStyle(
                      color: Color(0xFF64748B),
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LearningHeroPainter extends CustomPainter {
  const _LearningHeroPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, size.height * 0.59)
      ..cubicTo(
        size.width * 0.08,
        size.height * 0.78,
        size.width * 0.24,
        size.height * 0.81,
        size.width * 0.43,
        size.height * 0.86,
      )
      ..cubicTo(
        size.width * 0.64,
        size.height * 0.92,
        size.width * 0.78,
        size.height * 0.91,
        size.width,
        size.height * 0.79,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant _LearningHeroPainter oldDelegate) => false;
}

class LearningTopicCard extends StatelessWidget {
  final IconData icon;
  final Color accentColor;
  final String title;
  final String description;
  final String details;

  const LearningTopicCard({
    super.key,
    required this.icon,
    required this.accentColor,
    required this.title,
    required this.description,
    required this.details,
  });

  @override
  Widget build(BuildContext context) {
    return GlassTile(
      borderRadius: 18,
      leftAccentColor: accentColor,
      padding: const EdgeInsets.all(16),
      onTap: () {
        Navigator.push(
          context,
          smoothPageRoute(LearningDetailScreen(title: title, details: details)),
        );
      },
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: accentColor, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
        ],
      ),
    );
  }
}

class LearningDetailScreen extends StatelessWidget {
  final String title;
  final String details;

  const LearningDetailScreen({
    super.key,
    required this.title,
    required this.details,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: buildGlassAppBar(title: Text(title)),
      body: AnimatedSkyBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: GlassTile(
              padding: const EdgeInsets.all(20),
              borderRadius: 22,
              child: Text(
                details,
                style: const TextStyle(
                  fontSize: 15.5,
                  height: 1.65,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
