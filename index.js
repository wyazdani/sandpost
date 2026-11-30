import { app, port } from './api/index.js';
import {
        unsecureSmtpServer,
        unsecureSmtpPort,
        smtpServer,
        smtpPort,
        startTLSServer,
        startTLSPort,
} from './smtp/index.js';
import {
        initialize,
        messages,
        attachments,
} from './api/services/message_service.js';

try {
        await initialize();

        console.log(
                `📦 Sandpost storage loaded: ${messages.length} messages, ${attachments.length} attachments`
        );
} catch (error) {
        console.error('❌ Failed to initialize Sandpost storage:', error);
        process.exit(1);
}

console.log(`
  ___   _   _  _ ___  ___  ___  ___ _____ 
 / __| /_\\ | \\| |   \\| _ \\/ _ \\/ __|_   _|
 \\__ \\/ _ \\| .\` | |) |  _/ (_) \\__ \\ | |  
 |___/_/ \\_\\_|\\_|___/|_|  \\___/|___/ |_|  
`);

console.log(`
==================================================
✨  Welcome to Sandpost SMTP Server! ✨

Here's how to get started:

1️⃣  Connect to our SMTP servers:
    - Standard Port: 25
    - Secure Ports: 465* (SSL), 587* (STARTTLS)

2️⃣  Access the admin dashboard:
    - Open: http://localhost:${port}
    - Login with your admin credentials.

3️⃣  Use the sandbox to send and test emails in a secure environment!

*Note:
   - Admin credentials are the same as the SMTP login credentials.
   - Configure them via the .env file or Docker Compose environment variables.

📖  Check out the user guide in README.md

Happy emailing! 🚀
==================================================
`);

app.listen(port, () => {
        console.log(
                `✅  Sandpost Web & API are running on port ${port}\n`
        );
});

if (process.env.RUN_UNSECURE_SMTP_SERVER === 'true') {
        unsecureSmtpServer.listen(unsecureSmtpPort, () => {
                console.log(
                        `✅  Sandpost Unsecure SMTP server is running on port ${unsecureSmtpPort}\n`
                );
        });
}

if (process.env.RUN_SMTP_SERVER === 'true') {
        smtpServer.listen(smtpPort, () => {
                console.log(
                        `✅  Sandpost Secure SMTP server is running on port ${smtpPort}\n`
                );
        });
}

if (process.env.RUN_STARTTLS_SERVER === 'true') {
        startTLSServer.listen(startTLSPort, () => {
                console.log(
                        `✅  Sandpost SMTP server with STARTTLS is running on port ${startTLSPort}\n`
                );
        });
}
