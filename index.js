const { Client, LocalAuth } = require('whatsapp-web.js');
const qrcode = require('qrcode-terminal');

// ===============================
// CONFIGURACIÓN DEL CLIENTE
// ===============================
const client = new Client({
    authStrategy: new LocalAuth(),
    puppeteer: {
        headless: false, // IMPORTANTE: ver navegador
        args: ['--no-sandbox', '--disable-setuid-sandbox']
    }
});

// ===============================
// MOSTRAR QR
// ===============================
client.on('qr', (qr) => {
    console.log('📸 Escanea el QR con tu WhatsApp');
    qrcode.generate(qr, { small: true });
});

// ===============================
// CUANDO ESTÁ LISTO
// ===============================
client.on('ready', () => {
    console.log('✅ Bot conectado y listo');
});

// ===============================
// ESCUCHAR MENSAJES (CLAVE)
// ===============================
client.on('message_create', async (message) => {

    // Ignorar mensajes enviados por el mismo bot
    if (message.fromMe) return;

    console.log('📩 MENSAJE RECIBIDO:', message.body);

    const texto = message.body.toLowerCase().trim();

    // SALUDOS
    const saludos = [
        'hola',
        'buenas',
        'buenos dias',
        'buenas tardes',
        'buenas noches',
        'hey',
        'holi'
    ];

    // RESPUESTA A SALUDOS
    if (saludos.some(s => texto.includes(s))) {
        await message.reply(
            '👋 *Hola, bienvenido*\n\n' +
            '🤖 Bots de WhatsApp\n' +
            '💻 Páginas web\n' +
            '📲 Automatización para negocios\n\n' +
            'Escribe *menu* para ver opciones'
        );
        return;
    }

    // MENÚ
    if (texto === 'menu') {
        await message.reply(
            '📋 *MENÚ*\n\n' +
            '1️⃣ Bot de WhatsApp\n' +
            '2️⃣ Página web\n' +
            '3️⃣ Automatización\n\n' +
            'Responde con el número'
        );
        return;
    }

    // OPCIÓN 1
    if (texto === '1') {
        await message.reply(
            '🤖 *Bot de WhatsApp*\n\n' +
            '✔ Respuestas automáticas\n' +
            '✔ Atención 24/7\n' +
            '✔ Ideal para negocios\n\n' +
            '¿Para qué negocio lo quieres?'
        );
        return;
    }

    // OPCIÓN 2
    if (texto === '2') {
        await message.reply(
            '💻 *Página Web*\n\n' +
            '✔ Diseño moderno\n' +
            '✔ Ideal para vender\n\n' +
            '¿Qué tipo de página necesitas?'
        );
        return;
    }

    // OPCIÓN 3
    if (texto === '3') {
        await message.reply(
            '📲 *Automatización*\n\n' +
            '✔ Ahorra tiempo\n' +
            '✔ Más clientes\n\n' +
            'Cuéntame qué deseas automatizar'
        );
        return;
    }
});

// ===============================
// INICIAR BOT
// ===============================
console.log('🔥 Iniciando bot...');
client.initialize();
