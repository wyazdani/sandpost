import express from 'express';
import bodyParser from 'body-parser';
import httpStatus from 'http-status';
import morgan from 'morgan';
import winston from 'winston';
import router from './routes/routes.js';
import { validateBasicAuth } from './middleware/auth_middleware.js';
import path from 'path';
import { fileURLToPath } from 'url';

export const app = express();
export const port = process.env.ADMIN_PORT || 3000;

const logger = winston.createLogger({
	level: 'info',
	format: winston.format.combine(
		winston.format.timestamp(),
		winston.format.json()
	),
	transports: [
		new winston.transports.Console(),
		new winston.transports.File({ filename: 'logs/server.log' }),
	],
});

app.enable('trust proxy');
if (process.env.ENABLE_LOGGING) {
	app.use(
		morgan('combined', {
			stream: {
				write: (message) => logger.info(message.trim()),
			},
		})
	);
}
app.use(bodyParser.json());
app.use((req, res, next) => {
	res.setHeader('Access-Control-Allow-Origin', '*');
	res.setHeader(
		'Access-Control-Allow-Methods',
		'GET, POST, OPTIONS, PUT, PATCH, DELETE'
	);
	// A bare "*" does not cover the Authorization header in preflights, so
	// list it explicitly (needed when the UI runs on another origin, e.g.
	// `flutter run` against this API).
	res.setHeader(
		'Access-Control-Allow-Headers',
		'Authorization, Content-Type, Cache-Control, Pragma, Expires'
	);
	// No Allow-Credentials: it is invalid together with a wildcard origin, and
	// auth is sent via the Authorization header, not cookies.
	if (req.method === 'OPTIONS') {
		return res.sendStatus(httpStatus.NO_CONTENT);
	}
	next();
});

app.use('/api', router);
// Unknown API paths must be a JSON 404, not the SPA's index.html with a 200.
app.use('/api', (req, res) => {
	res.status(httpStatus.NOT_FOUND).json({ message: 'Not found' });
});
app.use(
	'/data',
	validateBasicAuth,
	express.static(path.join(path.resolve(), 'data'))
);
const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const buildPath = path.resolve(__dirname, '..', 'frontend', 'build', 'web');
app.use(express.static(buildPath));
app.get('*', (req, res) => {
	// Only app routes (no file extension) fall back to the SPA shell; a missing
	// .js/.png/etc. is a real 404, otherwise the browser tries to parse HTML.
	if (path.extname(req.path)) {
		return res.status(httpStatus.NOT_FOUND).end();
	}
	res.sendFile(path.join(buildPath, 'index.html'));
});
app.use((err, req, res, next) => {
	if (process.env.ENABLE_LOGGING) {
		logger.error(err.stack);
	}
	if (err.type === 'entity.parse.failed') {
		return res
			.status(httpStatus.BAD_REQUEST)
			.json({ message: 'Malformed JSON body' });
	}
	res.status(httpStatus.INTERNAL_SERVER_ERROR).json({
		message: 'An unexpected error occurred',
	});
});
