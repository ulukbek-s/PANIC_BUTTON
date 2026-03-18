"use strict";
var __createBinding = (this && this.__createBinding) || (Object.create ? (function(o, m, k, k2) {
    if (k2 === undefined) k2 = k;
    var desc = Object.getOwnPropertyDescriptor(m, k);
    if (!desc || ("get" in desc ? !m.__esModule : desc.writable || desc.configurable)) {
      desc = { enumerable: true, get: function() { return m[k]; } };
    }
    Object.defineProperty(o, k2, desc);
}) : (function(o, m, k, k2) {
    if (k2 === undefined) k2 = k;
    o[k2] = m[k];
}));
var __setModuleDefault = (this && this.__setModuleDefault) || (Object.create ? (function(o, v) {
    Object.defineProperty(o, "default", { enumerable: true, value: v });
}) : function(o, v) {
    o["default"] = v;
});
var __importStar = (this && this.__importStar) || (function () {
    var ownKeys = function(o) {
        ownKeys = Object.getOwnPropertyNames || function (o) {
            var ar = [];
            for (var k in o) if (Object.prototype.hasOwnProperty.call(o, k)) ar[ar.length] = k;
            return ar;
        };
        return ownKeys(o);
    };
    return function (mod) {
        if (mod && mod.__esModule) return mod;
        var result = {};
        if (mod != null) for (var k = ownKeys(mod), i = 0; i < k.length; i++) if (k[i] !== "default") __createBinding(result, mod, k[i]);
        __setModuleDefault(result, mod);
        return result;
    };
})();
var __importDefault = (this && this.__importDefault) || function (mod) {
    return (mod && mod.__esModule) ? mod : { "default": mod };
};
Object.defineProperty(exports, "__esModule", { value: true });
exports.sendEmailAlert = sendEmailAlert;
exports.sendPushAlert = sendPushAlert;
exports.sendTelegramAlert = sendTelegramAlert;
const mail_1 = __importDefault(require("@sendgrid/mail"));
const node_fetch_1 = __importDefault(require("node-fetch"));
const db_1 = require("./db");
const firebase_1 = __importStar(require("./firebase"));
const { SENDGRID_API_KEY, SENDGRID_FROM_EMAIL, TELEGRAM_BOT_TOKEN, } = process.env;
if (SENDGRID_API_KEY) {
    mail_1.default.setApiKey(SENDGRID_API_KEY);
}
async function sendEmailAlert(to, subject, text) {
    if (!SENDGRID_API_KEY || !SENDGRID_FROM_EMAIL) {
        // eslint-disable-next-line no-console
        console.warn('[notifications] SendGrid is not configured, skipping email');
        return;
    }
    await mail_1.default.send({
        to,
        from: SENDGRID_FROM_EMAIL,
        subject,
        text,
    });
}
async function sendPushAlert(userId, title, body) {
    if (!firebase_1.initialized) {
        // eslint-disable-next-line no-console
        console.warn('[notifications] Firebase Admin not initialized, skipping push');
        return;
    }
    const tokensResult = await (0, db_1.query)('SELECT token FROM device_tokens WHERE user_id = $1', [userId]);
    const tokens = tokensResult.rows.map((r) => r.token);
    if (tokens.length === 0)
        return;
    try {
        await firebase_1.default.messaging().sendEachForMulticast({
            tokens,
            notification: {
                title,
                body,
            },
        });
    }
    catch (e) {
        // eslint-disable-next-line no-console
        console.error('[notifications] Failed to send push notifications', e);
    }
}
async function sendTelegramAlert(chatId, text) {
    if (!TELEGRAM_BOT_TOKEN) {
        // eslint-disable-next-line no-console
        console.warn('[notifications] TELEGRAM_BOT_TOKEN not set, skipping Telegram');
        return;
    }
    const url = `https://api.telegram.org/bot${TELEGRAM_BOT_TOKEN}/sendMessage`;
    await (0, node_fetch_1.default)(url, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
            chat_id: chatId,
            text,
            disable_web_page_preview: false,
        }),
    });
}
