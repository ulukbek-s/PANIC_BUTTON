"use strict";
var __importDefault = (this && this.__importDefault) || function (mod) {
    return (mod && mod.__esModule) ? mod : { "default": mod };
};
Object.defineProperty(exports, "__esModule", { value: true });
const cors_1 = __importDefault(require("cors"));
const express_1 = __importDefault(require("express"));
const config_1 = require("./config");
const emergency_1 = require("./routes/emergency");
const location_1 = require("./routes/location");
const device_1 = require("./routes/device");
const journey_1 = require("./routes/journey");
const users_1 = require("./routes/users");
const contacts_1 = require("./routes/contacts");
const devices_1 = require("./routes/devices");
const app = (0, express_1.default)();
app.use((0, cors_1.default)());
app.use(express_1.default.json());
app.get('/health', (_req, res) => {
    res.json({ ok: true });
});
app.use('/api/emergency', emergency_1.emergencyRouter);
app.use('/api/location', location_1.locationRouter);
app.use('/api/device', device_1.deviceRouter);
app.use('/api/journey', journey_1.journeyRouter);
app.use('/api/users', users_1.usersRouter);
app.use('/api/contacts', contacts_1.contactsRouter);
app.use('/api/devices', devices_1.devicesRouter);
app.use((err, _req, res, _next) => {
    // eslint-disable-next-line no-console
    console.error('Unhandled error', err);
    res.status(500).json({ error: 'Internal server error' });
});
app.listen(config_1.config.port, () => {
    // eslint-disable-next-line no-console
    console.log(`Panic Button backend listening on port ${config_1.config.port}`);
});
