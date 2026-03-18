"use strict";
var __importDefault = (this && this.__importDefault) || function (mod) {
    return (mod && mod.__esModule) ? mod : { "default": mod };
};
Object.defineProperty(exports, "__esModule", { value: true });
exports.config = void 0;
const dotenv_1 = __importDefault(require("dotenv"));
dotenv_1.default.config();
exports.config = {
    port: Number(process.env.PORT || 4000),
    databaseUrl: process.env.DATABASE_URL || '',
    // In real deployment you would configure SMS/email/push providers here.
};
if (!exports.config.databaseUrl) {
    // eslint-disable-next-line no-console
    console.warn('[config] DATABASE_URL is not set. Backend will not be able to talk to Postgres.');
}
