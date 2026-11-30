import fs from 'fs';
import csv from 'csv-parser';

export const readCsv = async (filePath) => {
	const data = [];
	return new Promise((resolve, reject) => {
		fs.createReadStream(filePath)
			.pipe(csv())
			.on('data', (row) => {
				if (Object.keys(row).length > 0) {
					data.push(row);
				}
			})
			.on('end', () => resolve(data))
			.on('error', (err) => reject(err));
	});
};

export const escapeCsvValue = (value, separator) => {
	if (value === null || value === undefined) {
		return '';
	}
	const text = String(value);
	if (
		text.includes(separator) ||
		text.includes('"') ||
		text.includes('\n') ||
		text.includes('\r')
	) {
		return `"${text.replace(/"/g, '""')}"`;
	}
	return text;
};

export const writeCsv = (filePath, dataList, separator = ',') => {
	if (!Array.isArray(dataList)) {
		throw new Error('Data should be an array of objects.');
	}
	if (dataList.length === 0) {
		if (fs.existsSync(filePath)) {
			fs.unlinkSync(filePath);
		}
		return;
	}

	const header = Object.keys(dataList[0]);
	const lines = [header.map((key) => escapeCsvValue(key, separator)).join(separator)];
	for (const data of dataList) {
		lines.push(
			header.map((key) => escapeCsvValue(data[key], separator)).join(separator)
		);
	}

	// Build the whole file in memory, write it to a temp file and rename it over
	// the original: one write instead of one append per row, and a crash can no
	// longer leave a half-written (corrupt) CSV behind.
	const tempPath = `${filePath}.tmp`;
	fs.writeFileSync(tempPath, lines.join('\n') + '\n');
	fs.renameSync(tempPath, filePath);
};
