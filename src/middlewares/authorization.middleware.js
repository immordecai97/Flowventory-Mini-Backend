export const roles = {
	SUPERADMIN: 'superadmin',
	ADMIN: 'admin',
	EMPLOYEE: 'employee'
};

export const authorizeMiddleware = (allowedRoles = []) => {
  // Si no se especifican roles, permitir acceso a cualquier usuario autenticado
  if (typeof allowedRoles === 'string') {
    allowedRoles = [allowedRoles];
  }

  return (req, res, next) => {
    // Asumimos que el middleware de autenticación ya colocó el usuario en req.user
    if (!req.user || !req.user.role) {
      return res.status(401).json({ message: 'Acceso no autorizado: usuario no autenticado' });
    }

    // Verificar si el usuario tiene uno de los roles permitidos
    if (allowedRoles.length && !allowedRoles.includes(req.user.role)) {
      return res.status(403).json({ 
        message: 'Acceso prohibido: permisos insuficientes',
        requiredRoles: allowedRoles,
        userRole: req.user.role
      });
    }

    // Si todo está bien, continuar
    next();
  };
};