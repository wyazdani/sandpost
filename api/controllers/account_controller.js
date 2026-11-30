import httpStatus from 'http-status';
import { catchSend } from '../error_handling/catch_send.js';
import { matchedData } from 'express-validator';
import { credentialsMatch } from '../utils/credentials.js';

export const validateAccountCredentials = async (req, res) => {
	try {
		let data = matchedData(req);
		let success = credentialsMatch(data.username, data.password);
		res.status(httpStatus.OK).json({ success });
	} catch (e) {
		catchSend(res, e);
	}
};
