import { NextFunction, Request, Response } from 'express';
import jwt from 'jsonwebtoken';

export function authJwt(req: Request, res: Response, next: NextFunction) {
  const header = req.headers.authorization;
  if (!header?.startsWith('Bearer ')) {
    return res.status(401).json({ message: 'Missing token' });
  }

  const token = header.substring('Bearer '.length);
  try {
    const payload = jwt.verify(token, process.env.JWT_ACCESS_SECRET!) as any;
    (req as any).user = {
      id: Number(payload.sub),
      role: payload.role,
    };
    return next();
  } catch {
    return res.status(401).json({ message: 'Invalid token' });
  }
}
