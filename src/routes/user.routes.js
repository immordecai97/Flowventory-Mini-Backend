import { Router } from 'express';
import  { 
	getUsersController,
	registerController,
	loginController,
	logoutController,
	deleteUserController
} from '../controllers/user.controller.js';
import { isAuthenticatedMiddleware } from '../middlewares/authentication.middleware.js';
import { authorizeMiddleware } from '../middlewares/authorization.middleware.js';

const USER_ROUTER = Router();

/**
 * @route   GET /v1/auth
 * @desc    Get all users
 * @access  Public
 */
// userRouter.get('/', isAuthenticatedMiddleware, authorizeMiddleware('superadmin'), getUsersController);
USER_ROUTER.get('/', getUsersController);

/**
 * @route   POST /v1/auth/register
 * @desc    Register a new user (employee role by default)
 * @access  Public
 */
USER_ROUTER.post('/register', registerController('employee'));
/**
 * @route   POST /v1/auth/register/admin
 * @desc    Register a new admin user
 * @access  Public
 */
USER_ROUTER.post('/register/admin', registerController('admin'));
/**
 * @route   POST /v1/auth/register/superadmin
 * @desc    Register a new superadmin user
 * @access  Public
 */
USER_ROUTER.post('/register/superadmin', registerController('superadmin'));

/**
 * @route   POST /v1/auth/login
 * @desc    Login a employee user (employee role by default)
 * @access  Public
 */
USER_ROUTER.post('/login', loginController('employee'));
/**
 * @route   POST /v1/auth/login/admin
 * @desc    Login an admin user
 * @access  Public
 */
USER_ROUTER.post('/login/admin', loginController('admin'));
/**
 * @route   POST /v1/auth/login/superadmin
 * @desc    Login a superadmin user
 * @access  Public
 */
USER_ROUTER.post('/login/superadmin', loginController('superadmin'));

/**
 * @route   POST /v1/auth/logout
 * @desc    Logout a user
 * @access  Public
 */
USER_ROUTER.post('/logout', logoutController);

/**
 * @route   DELETE /v1/auth/:id
 * @desc    Delete a user by ID
 * @access  Public
 */
USER_ROUTER.delete('/:id', deleteUserController);

export { USER_ROUTER };