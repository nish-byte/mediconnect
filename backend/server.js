require('dotenv').config();

const crypto = require('crypto');
const https = require('https');
const express = require('express');
const mongoose = require('mongoose');

const app = express();
const port = Number(process.env.PORT || 3000);
const mongoUri = process.env.MONGODB_URI;
const jwtSecret = process.env.JWT_SECRET;
const razorpayKeyId = process.env.RAZORPAY_KEY_ID;
const razorpayKeySecret = process.env.RAZORPAY_KEY_SECRET;
if (!mongoUri || !jwtSecret) throw new Error('MONGODB_URI and JWT_SECRET are required.');
if (!razorpayKeyId || !razorpayKeySecret || razorpayKeySecret === 'paste_your_test_key_secret_here') throw new Error('RAZORPAY_KEY_ID and RAZORPAY_KEY_SECRET are required.');

app.use((request, response, next) => {
  response.setHeader('Access-Control-Allow-Origin', '*');
  response.setHeader('Access-Control-Allow-Headers', 'Content-Type, Authorization');
  response.setHeader('Access-Control-Allow-Methods', 'GET, POST, PATCH, OPTIONS');
  if (request.method === 'OPTIONS') return response.sendStatus(204);
  next();
});
app.use(express.json());

const userSchema = new mongoose.Schema({
  name: { type: String, required: true, trim: true },
  email: { type: String, required: true, unique: true, lowercase: true, trim: true },
  passwordHash: { type: String, required: true },
  role: { type: String, required: true, enum: ['patient', 'doctor'] },
  phone: { type: String, default: '' }, age: { type: String, default: '' }, height: { type: String, default: '' }, weight: { type: String, default: '' },
  specialization: { type: String, default: 'General Physician' }, experience: { type: Number, default: 1 }, rating: { type: Number, default: 5 }, fee: { type: Number, default: 300 },
}, { timestamps: true });

const appointmentSchema = new mongoose.Schema({
  patientId: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true, index: true },
  doctorId: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true, index: true },
  doctorName: { type: String, required: true }, specialization: { type: String, required: true },
  patientName: { type: String, required: true }, patientEmail: String,
  dateTime: { type: Date, required: true }, reason: { type: String, required: true }, fee: { type: Number, required: true },
  paymentStatus: { type: String, enum: ['not_submitted', 'submitted', 'verified'], default: 'not_submitted' },
  paymentSubmittedAt: { type: Date },
  razorpayOrderId: { type: String, default: '' }, razorpayPaymentId: { type: String, default: '' },
  status: { type: String, enum: ['upcoming', 'accepted', 'rejected', 'cancelled', 'completed'], default: 'upcoming' },
  notes: { type: String, default: '' }, prescription: { type: String, default: '' },
}, { timestamps: true });
appointmentSchema.index({ patientId: 1, dateTime: -1 });
appointmentSchema.index({ doctorId: 1, dateTime: -1 });
const paymentOrderSchema = new mongoose.Schema({
  razorpayOrderId: { type: String, required: true, unique: true },
  patientId: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true, index: true },
  doctorId: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
  doctorName: { type: String, required: true }, specialization: { type: String, required: true },
  patientName: { type: String, required: true }, patientEmail: String,
  dateTime: { type: Date, required: true }, reason: { type: String, required: true }, fee: { type: Number, required: true },
  status: { type: String, enum: ['created', 'paid'], default: 'created' }, razorpayPaymentId: { type: String, default: '' },
}, { timestamps: true });
const User = mongoose.model('User', userSchema);
const Appointment = mongoose.model('Appointment', appointmentSchema);
const PaymentOrder = mongoose.model('PaymentOrder', paymentOrderSchema);

function publicUser(user) {
  const v = user.toObject ? user.toObject() : user;
  return { id: String(v._id), name: v.name, email: v.email, role: v.role, phone: v.phone || '', age: v.age || '', height: v.height || '', weight: v.weight || '', specialization: v.specialization, experience: v.experience, rating: v.rating, fee: v.fee };
}
function appointmentJson(appointment) {
  const v = appointment.toObject ? appointment.toObject() : appointment;
  return { ...v, id: String(v._id), patientId: String(v.patientId), doctorId: String(v.doctorId) };
}
function hashPassword(password, salt = crypto.randomBytes(16).toString('hex')) {
  return new Promise((resolve, reject) => crypto.scrypt(password, salt, 64, (error, key) => {
    if (error) reject(error); else resolve(`${salt}:${key.toString('hex')}`);
  }));
}
async function passwordMatches(password, storedValue) {
  const [salt, storedHash] = String(storedValue).split(':');
  if (!salt || !storedHash) return false;
  const computed = (await hashPassword(password, salt)).split(':')[1];
  return crypto.timingSafeEqual(Buffer.from(storedHash, 'hex'), Buffer.from(computed, 'hex'));
}
function issueToken(user) {
  const payload = Buffer.from(JSON.stringify({ userId: String(user._id), role: user.role, exp: Date.now() + 7 * 24 * 60 * 60 * 1000 })).toString('base64url');
  const signature = crypto.createHmac('sha256', jwtSecret).update(payload).digest('base64url');
  return `${payload}.${signature}`;
}
function verifyToken(token) {
  const [payload, signature] = String(token).split('.');
  const expected = crypto.createHmac('sha256', jwtSecret).update(payload).digest('base64url');
  if (!payload || !signature || !crypto.timingSafeEqual(Buffer.from(signature), Buffer.from(expected))) throw new Error('Invalid token');
  const data = JSON.parse(Buffer.from(payload, 'base64url').toString('utf8'));
  if (!data.exp || data.exp < Date.now()) throw new Error('Expired token');
  return data;
}
function razorpayRequest(method, path, data) {
  return new Promise((resolve, reject) => {
    const body = data ? JSON.stringify(data) : undefined;
    const request = https.request({
      hostname: 'api.razorpay.com', path, method,
      headers: {
        Authorization: `Basic ${Buffer.from(`${razorpayKeyId}:${razorpayKeySecret}`).toString('base64')}`,
        ...(body ? { 'Content-Type': 'application/json', 'Content-Length': Buffer.byteLength(body) } : {}),
      },
    }, (response) => {
      let raw = '';
      response.on('data', (chunk) => { raw += chunk; });
      response.on('end', () => {
        let parsed;
        try { parsed = JSON.parse(raw); } catch (_) { return reject(new Error('Invalid Razorpay response.')); }
        if (response.statusCode < 200 || response.statusCode >= 300) return reject(new Error(parsed?.error?.description || 'Razorpay request failed.'));
        resolve(parsed);
      });
    });
    request.on('error', reject);
    if (body) request.write(body);
    request.end();
  });
}

async function requireAuth(request, response, next) {
  const token = request.headers.authorization?.replace(/^Bearer\s+/i, '');
  if (!token) return response.status(401).json({ message: 'Sign in is required.' });
  try {
    const payload = verifyToken(token);
    const user = await User.findById(payload.userId);
    if (!user) return response.status(401).json({ message: 'Account no longer exists.' });
    request.user = user;
    next();
  } catch (_) { return response.status(401).json({ message: 'Your session has expired. Please sign in again.' }); }
}

app.get('/health', (_req, res) => res.json({ status: 'ok', database: mongoose.connection.readyState === 1 ? 'connected' : 'disconnected' }));

app.post('/auth/register', async (req, res, next) => {
  try {
    const { name, email, password, role, phone } = req.body;
    if (!name || !email || !password || !['patient', 'doctor'].includes(role)) return res.status(400).json({ message: 'Name, email, password, and a valid role are required.' });
    if (password.length < 6) return res.status(400).json({ message: 'Password must contain at least 6 characters.' });
    if (await User.exists({ email: email.toLowerCase().trim() })) return res.status(409).json({ message: 'An account with this email already exists.' });
    const user = await User.create({ name, email, passwordHash: await hashPassword(password), role, phone });
    return res.status(201).json({ token: issueToken(user), user: publicUser(user) });
  } catch (error) { next(error); }
});

app.post('/auth/login', async (req, res, next) => {
  try {
    const user = await User.findOne({ email: String(req.body.email || '').toLowerCase().trim() });
    if (!user || !(await passwordMatches(String(req.body.password || ''), user.passwordHash))) return res.status(401).json({ message: 'Incorrect email or password.' });
    return res.json({ token: issueToken(user), user: publicUser(user) });
  } catch (error) { next(error); }
});

app.get('/me', requireAuth, (req, res) => res.json({ user: publicUser(req.user) }));
app.patch('/me', requireAuth, async (req, res, next) => {
  try {
    const editable = ['name', 'phone', 'age', 'height', 'weight'];
    if (req.user.role === 'doctor') editable.push('specialization', 'experience', 'fee');
    editable.forEach((key) => { if (req.body[key] !== undefined) req.user[key] = req.body[key]; });
    await req.user.save();
    res.json({ user: publicUser(req.user) });
  } catch (error) { next(error); }
});

app.get('/doctors', requireAuth, async (_req, res, next) => {
  try { res.json({ doctors: (await User.find({ role: 'doctor' }).sort({ name: 1 })).map(publicUser) }); } catch (error) { next(error); }
});

app.get('/appointments', requireAuth, async (req, res, next) => {
  try {
    const filter = req.user.role === 'doctor' ? { doctorId: req.user._id } : { patientId: req.user._id };
    res.json({ appointments: (await Appointment.find(filter).sort({ dateTime: -1 })).map(appointmentJson) });
  } catch (error) { next(error); }
});

app.post('/payments/orders', requireAuth, async (req, res, next) => {
  try {
    if (req.user.role !== 'patient') return res.status(403).json({ message: 'Only patients can make appointment payments.' });
    const doctor = await User.findOne({ _id: req.body.doctorId, role: 'doctor' });
    const dateTime = new Date(req.body.dateTime);
    if (!doctor || Number.isNaN(dateTime.getTime())) return res.status(400).json({ message: 'A valid doctor and appointment time are required.' });
    const receipt = `mc_${Date.now()}_${String(req.user._id).slice(-6)}`.slice(0, 40);
    const order = await razorpayRequest('POST', '/v1/orders', { amount: Math.round(Number(doctor.fee) * 100), currency: 'INR', receipt, notes: { doctorId: String(doctor._id), patientId: String(req.user._id) } });
    await PaymentOrder.create({ razorpayOrderId: order.id, patientId: req.user._id, doctorId: doctor._id, doctorName: doctor.name, specialization: doctor.specialization, patientName: req.user.name, patientEmail: req.user.email, dateTime, reason: req.body.reason || 'General consultation', fee: doctor.fee });
    res.status(201).json({ keyId: razorpayKeyId, orderId: order.id, amount: order.amount, currency: order.currency });
  } catch (error) { next(error); }
});

app.post('/payments/verify', requireAuth, async (req, res, next) => {
  try {
    if (req.user.role !== 'patient') return res.status(403).json({ message: 'Only patients can verify appointment payments.' });
    const { orderId, paymentId, signature } = req.body;
    const paymentOrder = await PaymentOrder.findOne({ razorpayOrderId: orderId, patientId: req.user._id });
    if (!paymentOrder) return res.status(404).json({ message: 'Payment order not found.' });
    if (paymentOrder.status === 'paid') return res.status(409).json({ message: 'This payment was already used.' });
    const expected = crypto.createHmac('sha256', razorpayKeySecret).update(`${orderId}|${paymentId}`).digest('hex');
    if (!signature || signature.length !== expected.length || !crypto.timingSafeEqual(Buffer.from(signature), Buffer.from(expected))) return res.status(400).json({ message: 'Payment verification failed.' });
    const payment = await razorpayRequest('GET', `/v1/payments/${encodeURIComponent(paymentId)}`);
    if (payment.order_id !== orderId || payment.status !== 'captured') return res.status(400).json({ message: 'Payment is not captured yet.' });
    const appointment = await Appointment.create({ patientId: paymentOrder.patientId, doctorId: paymentOrder.doctorId, doctorName: paymentOrder.doctorName, specialization: paymentOrder.specialization, patientName: paymentOrder.patientName, patientEmail: paymentOrder.patientEmail, dateTime: paymentOrder.dateTime, reason: paymentOrder.reason, fee: paymentOrder.fee, paymentStatus: 'verified', paymentSubmittedAt: new Date(), razorpayOrderId: orderId, razorpayPaymentId: paymentId });
    paymentOrder.status = 'paid'; paymentOrder.razorpayPaymentId = paymentId; await paymentOrder.save();
    res.json({ appointment: appointmentJson(appointment) });
  } catch (error) { next(error); }
});

app.post('/appointments', requireAuth, async (req, res, next) => {
  try {
    if (req.user.role !== 'patient') return res.status(403).json({ message: 'Only patients can book appointments.' });
    const doctor = await User.findOne({ _id: req.body.doctorId, role: 'doctor' });
    if (!doctor || !req.body.dateTime) return res.status(400).json({ message: 'A doctor and appointment time are required.' });
    return res.status(410).json({ message: 'Use Razorpay payment verification before creating an appointment.' });
  } catch (error) { next(error); }
});

app.patch('/appointments/:id', requireAuth, async (req, res, next) => {
  try {
    const appointment = await Appointment.findById(req.params.id);
    if (!appointment) return res.status(404).json({ message: 'Appointment not found.' });
    const { status, notes, prescription } = req.body;
    if (req.user.role === 'patient') {
      if (String(appointment.patientId) !== String(req.user._id) || status !== 'cancelled' || appointment.status !== 'upcoming') return res.status(403).json({ message: 'This appointment cannot be cancelled.' });
      appointment.status = 'cancelled';
    } else {
      if (String(appointment.doctorId) !== String(req.user._id)) return res.status(403).json({ message: 'Not your appointment.' });
      if (['accepted', 'rejected'].includes(status) && appointment.status === 'upcoming') appointment.status = status;
      if (status === 'completed' && appointment.status === 'accepted') appointment.status = 'completed';
      if (notes !== undefined) appointment.notes = notes;
      if (prescription !== undefined) appointment.prescription = prescription;
    }
    await appointment.save();
    res.json({ appointment: appointmentJson(appointment) });
  } catch (error) { next(error); }
});

app.use((error, _req, res, _next) => { console.error(error); res.status(500).json({ message: 'The server could not complete this request.' }); });
async function start() {
  try {
    await mongoose.connect(mongoUri);

    console.log(
      `Connected to MongoDB database: ${mongoose.connection.name}`
    );

    const server = app.listen(port, '0.0.0.0', () => {
      console.log(`MediConnect API listening on port ${port}`);
    });

    server.on('error', (error) => {
      console.error('API server error:', error);
    });
  } catch (error) {
    console.error('Unable to start MediConnect API:', error);
    process.exit(1);
  }
}

start();