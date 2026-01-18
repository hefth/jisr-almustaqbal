import { prisma } from '../prisma';

export async function audit(
  req: any,
  action: string,
  entityType: string,
  entityId?: number,
  details?: any
) {
  try {
    await prisma.auditLog.create({
      data: {
        actorUserId: req.user.id,
        action,
        entityType,
        entityId: entityId ?? null,
        details: details ?? null,
      },
    });
  } catch {
    // Ignore audit errors
  }
}
