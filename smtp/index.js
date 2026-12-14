import { SMTPServer } from 'smtp-server';
import { simpleParser } from 'mailparser';
import { v4 as uuidv4 } from 'uuid';
import path from 'path';
import fs from 'fs';
import { credentialsMatch } from '../api/utils/credentials.js';
import {
	addMessageToDb,
	addAttachmentToDb,
} from '../api/services/message_service.js';

const uploadsPath = (...parts) =>
	path.join(path.resolve(), 'data', 'uploads', ...parts);

// mailparser address fields can be undefined (missing header, e.g. a BCC-only
// delivery) or an array (repeated headers); always return a plain string.
const addressText = (field) => {
	if (!field) return '';
	if (Array.isArray(field)) {
		return field
			.map((f) => f.text)
			.filter(Boolean)
			.join(', ');
	}
	return field.text ?? '';
};

async function saveAttachments(messageId, attachments, savedFiles) {
	for (const attachment of attachments) {
		const id = uuidv4();
		const saveTo = uploadsPath('attachments', id);
		fs.mkdirSync(path.dirname(saveTo), { recursive: true });
		fs.writeFileSync(saveTo, attachment.content);
		savedFiles.push(saveTo);
		await addAttachmentToDb(
			id,
			messageId,
			attachment.filename ?? '',
			attachment.contentType,
			attachment.content.length,
			// mailparser gives the Content-ID without angle brackets, or undefined
			attachment.cid ?? ''
		);
	}
}

async function processEmail(raw, session) {
	// keepCidLinks: leave <img src="cid:..."> as-is instead of inlining every
	// image as a base64 data: URI (which bloats the stored HTML and the "code"
	// view). The UI resolves cid: references against the stored attachments.
	const parsed = await simpleParser(raw, { keepCidLinks: true });

	const headersObject = {};
	for (const [key, value] of parsed.headers) {
		headersObject[key] = value;
	}

	// Fall back to the SMTP envelope when the To/From headers are missing.
	const envelopeTo = (session.envelope?.rcptTo ?? [])
		.map((r) => r.address)
		.join(', ');
	const recipients = addressText(parsed.to) || envelopeTo;
	const sender =
		addressText(parsed.from) || session.envelope?.mailFrom?.address || '';

	const id = uuidv4();
	const savedFiles = [];

	try {
		const contentPath = uploadsPath('messages', id);
		fs.mkdirSync(path.dirname(contentPath), { recursive: true });
		fs.writeFileSync(
			contentPath,
			JSON.stringify({
				headers: headersObject,
				// mailparser returns `html: false` for plain-text mails and
				// omits `text` for HTML-only ones; always store strings.
				text_body: parsed.text ?? '',
				text_html: typeof parsed.html === 'string' ? parsed.html : '',
			})
		);
		savedFiles.push(contentPath);

		await addMessageToDb(
			id,
			parsed.messageId ?? '',
			recipients,
			sender,
			parsed.subject || null,
			(parsed.text ?? '').substring(0, 200)
		);

		if (parsed.attachments.length > 0) {
			await saveAttachments(id, parsed.attachments, savedFiles);
		}
	} catch (err) {
		// Don't leave orphaned files behind when storing the message failed
		// (e.g. MAX_STORED_MESSAGES exceeded).
		for (const file of savedFiles) {
			fs.rmSync(file, { force: true });
		}
		throw err;
	}

	console.log(`Received: ${id} ${parsed.messageId}`);
}

function handleIncomingEmail(stream, session, callback) {
	// Collect raw Buffers: string concatenation corrupts multi-byte characters
	// and 8-bit content that is split across chunk boundaries.
	const chunks = [];
	let finished = false;

	const finish = (err) => {
		if (finished) return;
		finished = true;
		callback(err);
	};

	stream.on('data', (chunk) => chunks.push(chunk));

	stream.on('end', async () => {
		try {
			await processEmail(Buffer.concat(chunks), session);
			finish();
		} catch (err) {
			console.error('Error processing email:', err);
			// Tell the sending client the message was NOT stored, so test
			// suites see the failure instead of a false "250 OK".
			const rejection = new Error('Message could not be stored');
			rejection.responseCode = 451;
			finish(rejection);
		}
	});

	stream.on('error', (err) => {
		console.error('Stream error:', err);
		finish(err);
	});
}

const unsecureSmtpPort = process.env.UNSECURE_SMTP_PORT;
const smtpPort = process.env.SMTP_PORT;
const startTLSPort = process.env.STARTTLS_PORT;
// Only set what is configured: an explicit `key: undefined` would overwrite
// smtp-server's built-in certificate and break TLS on both secure ports.
const tlsFiles = {};
if (process.env.SMTP_KEY_FILE) {
	tlsFiles.key = fs.readFileSync(process.env.SMTP_KEY_FILE);
}
if (process.env.SMTP_CERT_FILE) {
	tlsFiles.cert = fs.readFileSync(process.env.SMTP_CERT_FILE);
}

const unsecureSmtpServer = new SMTPServer({
	secure: false,
	port: unsecureSmtpPort,
	disabledCommands: ['AUTH'],
	banner: 'Welcome to Sandpost SMTP server',
	onConnect(session, callback) {
		console.log('Unsecure SMTP - Client connected:', session.remoteAddress);
		callback();
	},
	onData: handleIncomingEmail,
});

const smtpServer = new SMTPServer({
	secure: true,
	port: smtpPort,
	banner: 'Welcome to Sandpost SMTP server',
	...tlsFiles,
	async onAuth(auth, session, callback) {
		if (credentialsMatch(auth.username, auth.password)) {
			return callback(null, { user: {} });
		}
		return callback(new Error('Invalid username or password'));
	},
	onConnect(session, callback) {
		console.log('Secure SMTP - Client connected:', session.remoteAddress);
		callback();
	},
	onData: handleIncomingEmail,
});

const startTLSServer = new SMTPServer({
	secure: false,
	port: startTLSPort,
	banner: 'Welcome to Sandpost SMTP Server with STARTTLS',
	...tlsFiles,
	async onAuth(auth, session, callback) {
		if (credentialsMatch(auth.username, auth.password)) {
			return callback(null, { user: {} });
		}
		return callback(new Error('Invalid username or password'));
	},
	onConnect(session, callback) {
		console.log('STARTTLS Server - Client connected:', session.remoteAddress);
		callback();
	},
	onData: handleIncomingEmail,
});

/**
 * smtp-server reports problems as 'error' events on the server, including ones
 * caused by a single client (a failed TLS handshake, a dropped connection).
 * Without a listener Node ends the whole process on the first of them.
 */
const handleServerErrors = (server, label) => {
	server.on('error', (err) => {
		// A port that cannot be opened is a setup problem: keep failing loudly.
		if (err.syscall === 'listen') {
			throw err;
		}
		const client = err.meta?.remoteAddress ?? err.remote ?? 'unknown client';
		console.error(`${label} - connection error from ${client}: ${err.code ?? ''} ${err.message}`);
	});
};

handleServerErrors(unsecureSmtpServer, 'Unsecure SMTP');
handleServerErrors(smtpServer, 'Secure SMTP');
handleServerErrors(startTLSServer, 'STARTTLS Server');

export {
	unsecureSmtpServer,
	unsecureSmtpPort,
	smtpServer,
	smtpPort,
	startTLSServer,
	startTLSPort,
};
