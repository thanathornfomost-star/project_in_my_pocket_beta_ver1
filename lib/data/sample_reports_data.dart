import 'package:project_in_my_pocket_beta_ver1/models/sample_report.dart';

const List<SampleReport> sampleReports = [
  SampleReport(
    id: 'nsc-2008-kku',
    title: 'รายงานฉบับสมบูรณ์ NSC ครั้งที่ 10',
    year: 2550,
    contest: 'NSC',
    category: 'โครงงานซอฟต์แวร์',
    summary:
        'รายงานโครงการ NSC จากมหาวิทยาลัยขอนแก่น ใช้ดูโครงสร้างและภาคผนวกได้ แต่มีบางหัวข้อที่ยังเป็นร่าง ไม่ใช่ตัวอย่างผลงานฉบับสมบูรณ์',
    tags: ['NSC', 'รายงานโครงงาน', 'คู่มือการใช้งาน'],
    url: 'https://gear.kku.ac.th/~krunapon/students/NSC2008_Report.pdf',
    kind: ReportKind.pdf,
    source: 'มหาวิทยาลัยขอนแก่น',
    rights: ReportRights.publicLink,
    highlights: [],
  ),
  SampleReport(
    id: 'application-at-siam',
    title: 'แอปพลิเคชัน ณ สยาม',
    year: 2564,
    contest: 'ปริญญานิพนธ์ ม.สยาม',
    category: 'วิทยาการคอมพิวเตอร์',
    summary:
        'ตัวอย่างปริญญานิพนธ์ที่พัฒนาแอปด้วย Flutter และ Dart และใช้ Firebase เป็นฐานข้อมูล เหมาะดูตัวอย่างขอบเขต ระบบ และการออกแบบ',
    tags: ['Flutter', 'Dart', 'Firebase', 'ปริญญานิพนธ์'],
    url:
        'https://e-research.siam.edu/wp-content/uploads/2021/12/science-computer-science-2021-project-Application-at-Siam.pdf',
    kind: ReportKind.pdf,
    source: 'คลังสารสนเทศดิจิทัล มหาวิทยาลัยสยาม',
    rights: ReportRights.publicLink,
    highlights: [],
  ),
  SampleReport(
    id: 'finding-homes-for-pets',
    title: 'แอปพลิเคชันค้นหาบ้านให้สัตว์เลี้ยง',
    year: 2564,
    contest: 'ปริญญานิพนธ์ ม.สยาม',
    category: 'วิทยาการคอมพิวเตอร์',
    summary:
        'ตัวอย่างโครงงานแอปพลิเคชันที่พัฒนาด้วย Flutter, Dart และ Firebase ควรตรวจรูปแบบตัวอักษรในเอกสารต้นฉบับก่อนอ่าน',
    tags: ['Flutter', 'Dart', 'Firebase', 'สัตว์เลี้ยง'],
    url:
        'https://e-research.siam.edu/wp-content/uploads/2022/08/%E0%B8%9A%E0%B8%B5%E0%B8%9A%E0%B8%AD%E0%B8%B1%E0%B8%94-science-computer-science-2021-project-Developing-an-Application-for-Finding-Homes-for-Pets.pdf',
    kind: ReportKind.pdf,
    source: 'คลังสารสนเทศดิจิทัล มหาวิทยาลัยสยาม',
    rights: ReportRights.publicLink,
    highlights: [],
  ),
  SampleReport(
    id: 'kmitl-flutter-mobile-app',
    title: 'รายงานแอปพลิเคชันบนมือถือด้วย Flutter',
    year: 0,
    contest: 'รายงานโครงงาน สจล.',
    category: 'แอปพลิเคชันบนมือถือ',
    summary:
        'ตัวอย่างรายงานการพัฒนาแอปมือถือด้วย Flutter โดยใช้ VS Code และทดสอบบน Android Studio ชื่อเรื่องและปีให้ตรวจจากเอกสารต้นฉบับ',
    tags: ['Flutter', 'VS Code', 'Android Studio', 'แอปมือถือ'],
    url:
        'https://opacimages.lib.kmitl.ac.th/medias/b00292923/%E0%B8%81%E0%B8%B2%E0%B8%99%E0%B8%95%E0%B9%8C%20%E0%B8%81%E0%B8%B8%E0%B8%A5%E0%B8%9A%E0%B8%B8%E0%B8%8D.pdf',
    kind: ReportKind.pdf,
    source: 'OPAC สถาบันเทคโนโลยีพระจอมเกล้าเจ้าคุณทหารลาดกระบัง',
    rights: ReportRights.publicLink,
    highlights: [],
  ),
  SampleReport(
    id: 'kmitl-student-tracking',
    title: 'ระบบติดตามนักศึกษา',
    year: 2559,
    contest: 'รายงานโครงงาน สจล.',
    category: 'ระบบสารสนเทศ',
    summary:
        'ตัวอย่างเว็บแอปพลิเคชันสำหรับจัดการข้อมูลและเช็กชื่อนักเรียน ใช้ศึกษาแนวทางทำโครงงานเกี่ยวกับข้อมูลในสถานศึกษา',
    tags: ['ระบบสารสนเทศ', 'จัดการข้อมูล', 'สถานศึกษา'],
    url: 'https://opacimages.lib.kmitl.ac.th/medias/pdf/09004089.pdf',
    kind: ReportKind.pdf,
    source: 'OPAC สถาบันเทคโนโลยีพระจอมเกล้าเจ้าคุณทหารลาดกระบัง',
    rights: ReportRights.publicLink,
    highlights: [],
  ),
  SampleReport(
    id: 'mrg5580059-research-report',
    title: 'การพัฒนาครูวิทยาศาสตร์โดยใช้โครงงานแบบงานวิจัยเป็นฐาน',
    year: 0,
    contest: 'รายงานวิจัย',
    category: 'การศึกษาและวิทยาศาสตร์',
    summary:
        'รายงานวิจัยฉบับสมบูรณ์ รหัส MRG5580059 ใช้ดูโครงสร้างและองค์ประกอบของรายงานวิจัยฉบับเต็ม',
    tags: ['รายงานวิจัย', 'วิทยาศาสตร์', 'โครงงาน'],
    url: 'https://elibrary.tsri.or.th/fullP/MRG5580059/MRG5580059_full.pdf',
    kind: ReportKind.pdf,
    source: 'คลังสารสนเทศงานวิจัย สกสว.',
    rights: ReportRights.publicLink,
    highlights: [],
  ),
  SampleReport(
    id: 'ssru-science-project-guide',
    title: 'เอกสารโครงสร้างรายงานโครงงานวิทยาศาสตร์',
    year: 0,
    contest: 'คู่มือและแม่แบบ',
    category: 'โครงงานวิทยาศาสตร์',
    summary:
        'เอกสารประกอบจากมหาวิทยาลัยราชภัฏสวนสุนันทา อธิบายส่วนประกอบของรายงานโครงงานวิทยาศาสตร์ ไม่ใช่เล่มตัวอย่างผลงานจริง',
    tags: ['โครงงานวิทยาศาสตร์', 'โครงสร้างรายงาน', 'คู่มือ'],
    url:
        'https://ssrudlp.ssru.ac.th/data-file/teacher_work/file/3f90094c9315db93c731f6d7a205493e.pdf',
    kind: ReportKind.pdf,
    source: 'มหาวิทยาลัยราชภัฏสวนสุนันทา',
    rights: ReportRights.publicLink,
    highlights: [],
  ),
  SampleReport(
    id: 'dusit-science-project-template-2569',
    title: 'แม่แบบรายงานโครงงานวิทยาศาสตร์ 2569',
    year: 2569,
    contest: 'คู่มือและแม่แบบ',
    category: 'โครงงานวิทยาศาสตร์',
    summary:
        'แม่แบบรายงานโครงงานวิทยาศาสตร์จากมหาวิทยาลัยสวนดุสิต ใช้ดูรูปแบบการจัดทำรายงาน',
    tags: ['แม่แบบ', 'โครงงานวิทยาศาสตร์', 'การอ้างอิง'],
    url:
        'https://scitech.dusit.ac.th/wp-content/uploads/2026/07/Template-%E0%B8%A3%E0%B8%B2%E0%B8%A2%E0%B8%87%E0%B8%B2%E0%B8%99%E0%B9%82%E0%B8%84%E0%B8%A3%E0%B8%87%E0%B8%87%E0%B8%B2%E0%B8%99%E0%B8%A7%E0%B8%B4%E0%B8%97%E0%B8%A2%E0%B8%B2%E0%B8%A8%E0%B8%B2%E0%B8%AA%E0%B8%95%E0%B8%A3%E0%B9%8C-2569.pdf',
    kind: ReportKind.pdf,
    source: 'มหาวิทยาลัยสวนดุสิต',
    rights: ReportRights.publicLink,
    highlights: [],
  ),
];
