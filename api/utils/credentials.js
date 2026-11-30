import crypto from 'crypto';

// Constant-time string comparison (hashes first so lengths always match).
const safeEqual = (a = '', b = '') => {
	const ha = crypto.createHash('sha256').update(String(a)).digest();
	const hb = crypto.createHash('sha256').update(String(b)).digest();
	return crypto.timingSafeEqual(ha, hb);
};

export const credentialsMatch = (username, password) => {
	const userOk = safeEqual(username, process.env.ADMIN_USERNAME ?? '');
	const passOk = safeEqual(password, process.env.ADMIN_PASSWORD ?? '');
	return userOk && passOk;
};

// Parses a `Basic <base64>` header. Splits on the FIRST colon only, because
// passwords may legitimately contain ':' (usernames cannot, per RFC 7617).
export const parseBasicAuth = (authHeader) => {
	if (!authHeader || !authHeader.startsWith('Basic ')) {
		return null;
	}
	const decoded = Buffer.from(authHeader.slice(6).trim(), 'base64').toString(
		'utf-8'
	);
	const separator = decoded.indexOf(':');
	if (separator === -1) {
		return null;
	}
	return {
		username: decoded.slice(0, separator),
		password: decoded.slice(separator + 1),
	};
};
