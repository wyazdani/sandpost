import httpStatus from 'http-status';
import { credentialsMatch, parseBasicAuth } from '../utils/credentials.js';

export const validateBasicAuth = (req, res, next) => {
	const authHeader = req.headers.authorization;

	if (!authHeader || !authHeader.startsWith('Basic ')) {
		return res
			.status(httpStatus.UNAUTHORIZED)
			.json({ message: 'Authorization header missing or malformed' });
	}

	const credentials = parseBasicAuth(authHeader);

	if (!credentials || !credentialsMatch(credentials.username, credentials.password)) {
		return res
			.status(httpStatus.UNAUTHORIZED)
			.json({ message: 'Invalid credentials' });
	}

	next();
};
