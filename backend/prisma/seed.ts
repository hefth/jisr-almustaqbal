import bcrypt from 'bcryptjs';
import { PrismaClient, Role } from '@prisma/client';

const prisma = new PrismaClient();

async function upsertUser(email: string, name: string, role: Role, password: string) {
  const passwordHash = await bcrypt.hash(password, 10);
  return prisma.user.upsert({
    where: { email },
    update: { name, role },
    create: { email, name, role, passwordHash },
  });
}

async function main() {
  // Users
  const admin = await upsertUser('admin@app.com', 'المشرف العام', Role.ADMIN, 'Admin@123');
  const uniUser = await upsertUser('uni@app.com', 'كلية التقنية', Role.UNIVERSITY, 'Admin@123');
  const compUser = await upsertUser('company@app.com', 'شركة المستقبل', Role.COMPANY, 'Admin@123');
  const stUser = await upsertUser('student@app.com', 'طالب تجريبي', Role.STUDENT, 'Admin@123');

  // Profiles
  const uni = await prisma.university.upsert({
    where: { userId: uniUser.id },
    update: { name: 'كلية التقنية' },
    create: { userId: uniUser.id, name: 'كلية التقنية' },
  });

  const company = await prisma.company.upsert({
    where: { userId: compUser.id },
    update: { name: 'شركة المستقبل' },
    create: { userId: compUser.id, name: 'شركة المستقبل' },
  });

  const student = await prisma.student.upsert({
    where: { userId: stUser.id },
    update: { universityId: uni.id },
    create: { userId: stUser.id, universityId: uni.id, major: 'تقنية معلومات', level: 4, bio: 'طالب تجريبي' },
  });

  // Skills
  const skillNames = ['Flutter', 'Dart', 'REST API', 'SQL', 'Git', 'UI/UX'];
  const skills = [] as { id: number; name: string }[];
  for (const name of skillNames) {
    const s = await prisma.skill.upsert({ where: { name }, update: {}, create: { name } });
    skills.push({ id: s.id, name: s.name });
  }

  // Student skills
  for (const s of skills) {
    await prisma.studentSkill.upsert({
      where: { studentId_skillId: { studentId: student.id, skillId: s.id } },
      update: { selfLevel: 3 },
      create: { studentId: student.id, skillId: s.id, selfLevel: 3 },
    });
  }

  // Course + Outcomes (simple)
  const course = await prisma.course.upsert({
    where: { id: 1 },
    update: { universityId: uni.id, title: 'مقرر تطوير تطبيقات', code: 'CS301' },
    create: { universityId: uni.id, title: 'مقرر تطوير تطبيقات', code: 'CS301' },
  });

  const o1 = await prisma.learningOutcome.upsert({
    where: { title: 'تطوير واجهات باستخدام Flutter' },
    update: {},
    create: { title: 'تطوير واجهات باستخدام Flutter' },
  });
  const o2 = await prisma.learningOutcome.upsert({
    where: { title: 'بناء REST API ودمجه مع التطبيق' },
    update: {},
    create: { title: 'بناء REST API ودمجه مع التطبيق' },
  });
  await prisma.courseOutcome.createMany({
    data: [
      { courseId: course.id, outcomeId: o1.id },
      { courseId: course.id, outcomeId: o2.id },
    ],
    skipDuplicates: true,
  });

  // Opportunity (create once)
  let opp = await prisma.opportunity.findFirst({
    where: { companyId: company.id, title: 'تدريب Flutter' },
  });
  if (!opp) {
    opp = await prisma.opportunity.create({
      data: {
        companyId: company.id,
        title: 'تدريب Flutter',
        description: 'فرصة تدريب لمطور Flutter (تجريبية)',
        city: 'صنعاء',
        type: 'تدريب',
        skills: { create: skills.slice(0, 3).map((s) => ({ skillId: s.id, weight: 1 })) },
      },
    });
  }

  // Feedback sample (create once)
  const fbExists = await prisma.feedback.findFirst({
    where: { companyId: company.id, courseId: course.id, outcomeId: o1.id },
  });
  if (!fbExists) {
    await prisma.feedback.create({
      data: { companyId: company.id, courseId: course.id, outcomeId: o1.id, rating: 4, comment: 'ممتاز لكن نحتاج مشاريع أكثر' },
    });
  }

  // Application sample
  await prisma.application.upsert({
    where: { opportunityId_studentId: { opportunityId: opp.id, studentId: student.id } },
    update: { matchScore: 75 },
    create: { opportunityId: opp.id, studentId: student.id, matchScore: 75 },
  });

  console.log('Seed completed.');
}

main()
  .catch((e) => {
    console.error(e);
    process.exit(1);
  })
  .finally(async () => {
    await prisma.$disconnect();
  });
