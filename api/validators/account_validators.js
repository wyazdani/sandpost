import { body } from 'express-validator';
import { validationBuilder } from '../middleware/validation_middleware.js';

// Deliberately no .trim(): the API's Basic-auth check compares credentials
// verbatim, so trimming here would let /account/validate succeed for a
// password that every later API call rejects.
export const validateCredentials = validationBuilder([
	body('username').isString().withMessage('Invalid username'),
	body('password').isString().withMessage('Invalid password'),
]);
