"use strict";
var __importDefault = (this && this.__importDefault) || function (mod) {
    return (mod && mod.__esModule) ? mod : { "default": mod };
};
Object.defineProperty(exports, "__esModule", { value: true });
exports.initialized = void 0;
const firebase_admin_1 = __importDefault(require("firebase-admin"));
const fs_1 = require("fs");
const path_1 = __importDefault(require("path"));
// Path to service account JSON. You can override via FIREBASE_SERVICE_ACCOUNT env.
const serviceAccountPath = process.env.FIREBASE_SERVICE_ACCOUNT ||
    path_1.default.join(__dirname, '..', 'firebase-service-account.json');
let initialized = false;
exports.initialized = initialized;
try {
    const json = (0, fs_1.readFileSync)(serviceAccountPath, 'utf8');
    const serviceAccount = JSON.parse(json);
    if (!firebase_admin_1.default.apps.length) {
        firebase_admin_1.default.initializeApp({
            credential: firebase_admin_1.default.credential.cert(serviceAccount),
        });
    }
    exports.initialized = initialized = true;
    // eslint-disable-next-line no-console
    console.log('[firebase] Initialized Firebase Admin SDK');
}
catch (e) {
    // eslint-disable-next-line no-console
    console.warn('[firebase] Failed to initialize Firebase Admin SDK. Push notifications will be disabled.', e);
}
exports.default = firebase_admin_1.default;
