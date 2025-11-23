require('dotenv').config();
const path = require('path');

const express = require('express');
const cors = require('cors');
const mysql = require('mysql2/promise');
const cloudinary = require('cloudinary').v2;
const multer = require('multer');

const app = express();

// Use env PORT in hosting, fallback to 3000 locally
const PORT = process.env.PORT || 3000;

const upload = multer({ dest: 'uploads/' });

// Cloudinary config from env (already correct)
cloudinary.config({
  cloud_name: process.env.CLOUDINARY_CLOUD_NAME,
  api_key: process.env.CLOUDINARY_API_KEY,
  api_secret: process.env.CLOUDINARY_API_SECRET,
});

// middleware
app.use(cors());
app.use(express.json());
app.use('/downloads', express.static(path.join(__dirname, 'downloads')));

// MySQL pool
let pool;

async function initDb() {
  try {
    pool = await mysql.createPool({
      host: process.env.DB_HOST,
      user: process.env.DB_USER,
      password: process.env.DB_PASS,
      database: process.env.DB_NAME,
      port: process.env.DB_PORT ? Number(process.env.DB_PORT) : 3306,
    });

    await pool.query('SELECT 1');
    console.log('✅ Connected to MySQL:', process.env.DB_NAME);
  } catch (err) {
    console.error('❌ DB connection error:', err);
    process.exit(1);
  }
}


initDb().then(() => {
  app.listen(PORT, () => {
    console.log(`🚀 Server running on port ${PORT}`);
  });
});

app.post('/offers', async (req, res) => {
  const {
    tutor_id,
    skill_id,
    title,
    description,
    price_per_session,
    session_duration_minutes,
    mode,
  } = req.body;

  if (!tutor_id || !title) {
    return res.status(400).json({ message: 'Missing tutor_id or title' });
  }

  try {
    const [result] = await pool.query(
      `INSERT INTO skill_offers
         (tutor_id, skill_id, title, description,
          price_per_session, session_duration_minutes, mode)
       VALUES (?, ?, ?, ?, ?, ?, ?)`,
      [
        tutor_id,
        skill_id || null,
        title,
        description || '',
        price_per_session || 0,
        session_duration_minutes || 60,
        mode || 'ONLINE',
      ]
    );

    // 👇 return the new offer_id so Flutter can use it
    return res.status(200).json({
      message: 'Offer created',
      offer_id: result.insertId,
    });
  } catch (err) {
    console.error('Create offer error:', err);
    return res.status(500).json({ message: 'Server error' });
  }
});




// ✅ SIGNUP route
app.post('/auth/signup', async (req, res) => {
  const { name, email, password } = req.body;

  if (!name || !email || !password) {
    return res.status(400).json({ message: 'Missing fields' });
  }

  try {
    const [existing] = await pool.query(
      'SELECT user_id FROM users WHERE email = ?',
      [email]
    );

    if (existing.length > 0) {
      return res.status(400).json({ message: 'Email already registered' });
    }

    await pool.query(
      'INSERT INTO users (name, email, password) VALUES (?, ?, ?)',
      [name, email, password]
    );

    return res.status(200).json({ message: 'Signup successful' });
  } catch (err) {
    console.error('Signup error:', err);
    // 👇 TEMPORARY: send error details to debug
    return res.status(500).json({
      message: 'Server error',
      error: err.code || err.message || 'Unknown error'
    });
  }
});

// ✅ LOGIN route
app.post('/auth/login', async (req, res) => {
  const { email, password } = req.body;

  try {
    const [rows] = await pool.query(
      'SELECT user_id, name, role, password FROM users WHERE email = ?',
      [email]
    );

    if (rows.length === 0) {
      return res.status(401).json({ message: 'Invalid credentials' });
    }

    const user = rows[0];

    if (user.password !== password) {
      return res.status(401).json({ message: 'Invalid credentials' });
    }

    return res.status(200).json({
      message: 'Login successful',
      user: {
        user_id: user.user_id,
        name: user.name,
        email,
        role: user.role
      }
    });
  } catch (err) {
    console.error('Login error:', err);
    return res.status(500).json({
      message: 'Server error',
      error: err.code || err.message || 'Unknown error'
    });
  }
});
app.post(
  '/upload/profile-photo/:userId',
  upload.single('photo'),
  async (req, res) => {
    const userId = req.params.userId;

    if (!req.file) {
      return res.status(400).json({ message: 'No file uploaded' });
    }

    try {
      const result = await cloudinary.uploader.upload(req.file.path, {
        folder: 'skillsync/profile_photos',
      });

      const photoUrl = result.secure_url;

      await pool.query(
        'UPDATE users SET photo_url = ? WHERE user_id = ?',
        [photoUrl, userId]
      );

      return res.status(200).json({
        message: 'Profile photo updated',
        photo_url: photoUrl,
      });
    } catch (err) {
      console.error('Profile photo upload error:', err);
      return res.status(500).json({ message: 'Server error' });
    }
  }
);



app.listen(PORT, () => {
  console.log(`🚀 SkillSync API running on http://localhost:${PORT}`);
});
// CREATE BOOKING
// CREATE BOOKING
app.post('/bookings', async (req, res) => {
  const { offer_id, student_id, notes } = req.body;

  if (!offer_id || !student_id) {
    return res
      .status(400)
      .json({ message: 'Missing offer_id or student_id' });
  }

  try {
    // 1) Get tutor_id for this offer
    const [offerRows] = await pool.query(
      'SELECT tutor_id FROM skill_offers WHERE offer_id = ?',
      [offer_id]
    );

    if (offerRows.length === 0) {
      return res.status(404).json({ message: 'Offer not found' });
    }

    const tutorId = offerRows[0].tutor_id;

    // 2) Block if student is the tutor
    if (tutorId === student_id) {
      return res
        .status(400)
        .json({ message: "You can't book your own offer" });
    }

    // 3) Insert booking normally
    await pool.query(
      `INSERT INTO bookings (offer_id, student_id, notes)
       VALUES (?, ?, ?)`,
      [offer_id, student_id, notes || null]
    );

    return res.status(200).json({ message: 'Booking created' });
  } catch (err) {
    console.error('Create booking error:', err);
    return res.status(500).json({ message: 'Server error' });
  }
});

// GET BOOKINGS FOR CURRENT STUDENT
app.get('/bookings/mine/:studentId', async (req, res) => {
  const studentId = req.params.studentId;

  try {
    const [rows] = await pool.query(
      `SELECT b.booking_id,
              b.status,
              b.created_at,
              b.session_link,
              so.title AS offer_title,
              u.name AS tutor_name
       FROM bookings b
       JOIN skill_offers so ON b.offer_id = so.offer_id
       JOIN users u ON so.tutor_id = u.user_id
       WHERE b.student_id = ?
       ORDER BY b.created_at DESC`,
      [studentId]
    );

    return res.json(rows);
  } catch (err) {
    console.error('Fetch my bookings error:', err);
    return res.status(500).json({ message: 'Server error' });
  }
});

// BOOKINGS RECEIVED FOR TUTOR'S OFFERS
app.get('/bookings/for-tutor/:tutorId', async (req, res) => {
  const tutorId = req.params.tutorId;

  try {
    const [rows] = await pool.query(
      `SELECT b.booking_id,
              b.status,
              b.created_at,
              so.title AS offer_title,
              u.name AS student_name
       FROM bookings b
       JOIN skill_offers so ON b.offer_id = so.offer_id
       JOIN users u ON b.student_id = u.user_id
       WHERE so.tutor_id = ?
       ORDER BY b.created_at DESC`,
      [tutorId]
    );

    return res.json(rows);
  } catch (err) {
    console.error('Fetch tutor bookings error:', err);
    return res.status(500).json({ message: 'Server error' });
  }
});
// UPDATE BOOKING STATUS (ACCEPT / REJECT / CANCEL / COMPLETED)
app.patch('/bookings/:bookingId/status', async (req, res) => {
  const bookingId = req.params.bookingId;
  const { status } = req.body;

  const allowedStatuses = [
    'PENDING',
    'ACCEPTED',
    'REJECTED',
    'CANCELLED',
    'COMPLETED',
  ];

  if (!status || !allowedStatuses.includes(status)) {
    return res.status(400).json({ message: 'Invalid status' });
  }

  try {
    const [result] = await pool.query(
      'UPDATE bookings SET status = ? WHERE booking_id = ?',
      [status, bookingId]
    );

    if (result.affectedRows === 0) {
      return res.status(404).json({ message: 'Booking not found' });
    }

    return res.status(200).json({ message: 'Status updated' });
  } catch (err) {
    console.error('Update booking status error:', err);
    return res.status(500).json({ message: 'Server error' });
  }
});

// GET USER PROFILE
app.get('/profile/:userId', async (req, res) => {
  const userId = req.params.userId;

  try {
    const [rows] = await pool.query(
      `SELECT user_id, name, email, role,
              class_year, college, bio, photo_url
       FROM users
       WHERE user_id = ?`,
      [userId]
    );

    if (rows.length === 0) {
      return res.status(404).json({ message: 'User not found' });
    }

    return res.json(rows[0]);
  } catch (err) {
    console.error('Get profile error:', err);
    return res.status(500).json({ message: 'Server error' });
  }
});
// UPDATE USER PROFILE
app.patch('/profile/:userId', async (req, res) => {
  const userId = req.params.userId;
  const { class_year, college, bio, photo_url, name } = req.body;

  try {
    await pool.query(
      `UPDATE users
       SET
         name = COALESCE(?, name),
         class_year = COALESCE(?, class_year),
         college = COALESCE(?, college),
         bio = COALESCE(?, bio),
         photo_url = COALESCE(?, photo_url)
       WHERE user_id = ?`,
      [name, class_year, college, bio, photo_url, userId]
    );

    return res.status(200).json({ message: 'Profile updated' });
  } catch (err) {
    console.error('Update profile error:', err);
    return res.status(500).json({ message: 'Server error' });
  }
});
app.post('/connect/request', async (req, res) => {
  const { from_user_id, to_user_id } = req.body;

  if (!from_user_id || !to_user_id) {
    return res.status(400).json({ message: 'Missing user ids' });
  }

  if (from_user_id === to_user_id) {
    return res.status(400).json({ message: "You can't connect with yourself" });
  }

  try {
    // Check if already exists either direction
    const [rows] = await pool.query(
      `SELECT * FROM connections
       WHERE (requester_id = ? AND receiver_id = ?)
          OR (requester_id = ? AND receiver_id = ?)`,
      [from_user_id, to_user_id, to_user_id, from_user_id]
    );

    if (rows.length > 0) {
      const existing = rows[0];
      return res.status(200).json({
        message: 'Connection already exists or pending',
        status: existing.status,
      });
    }

    await pool.query(
      `INSERT INTO connections (requester_id, receiver_id, status)
       VALUES (?, ?, 'PENDING')`,
      [from_user_id, to_user_id]
    );

    return res.status(200).json({ message: 'Connection request sent' });
  } catch (err) {
    console.error('Connect request error:', err);
    return res.status(500).json({ message: 'Server error' });
  }
});
app.post('/connect/respond', async (req, res) => {
  const { connection_id, action } = req.body;

  if (!connection_id || !action) {
    return res.status(400).json({ message: 'Missing connection_id or action' });
  }

  const normalized = action.toUpperCase();
  if (!['ACCEPTED', 'REJECTED'].includes(normalized)) {
    return res.status(400).json({ message: 'Invalid action' });
  }

  try {
    const [rows] = await pool.query(
      'SELECT * FROM connections WHERE connection_id = ?',
      [connection_id]
    );

    if (rows.length === 0) {
      return res.status(404).json({ message: 'Connection not found' });
    }

    await pool.query(
      'UPDATE connections SET status = ? WHERE connection_id = ?',
      [normalized, connection_id]
    );

    return res.status(200).json({ message: 'Connection updated', status: normalized });
  } catch (err) {
    console.error('Connect respond error:', err);
    return res.status(500).json({ message: 'Server error' });
  }
});
app.get('/connect/pending/:userId', async (req, res) => {
  const userId = req.params.userId;

  try {
    const [rows] = await pool.query(
      `SELECT c.connection_id,
              c.created_at,
              u.user_id AS from_user_id,
              u.name AS from_name,
              u.photo_url AS from_photo,
              u.class_year,
              u.college
       FROM connections c
       JOIN users u ON c.requester_id = u.user_id
       WHERE c.receiver_id = ?
         AND c.status = 'PENDING'
       ORDER BY c.created_at DESC`,
      [userId]
    );

    return res.json(rows);
  } catch (err) {
    console.error('Fetch pending connects error:', err);
    return res.status(500).json({ message: 'Server error' });
  }
});
app.get('/connect/list/:userId', async (req, res) => {
  const userId = req.params.userId;

  try {
    const [rows] = await pool.query(
      `SELECT 
          c.connection_id,
          CASE 
            WHEN c.requester_id = ? THEN c.receiver_id
            ELSE c.requester_id
          END AS other_user_id,
          u.name AS other_name,
          u.photo_url AS other_photo,
          u.class_year,
          u.college
       FROM connections c
       JOIN users u 
         ON u.user_id = CASE 
           WHEN c.requester_id = ? THEN c.receiver_id
           ELSE c.requester_id
         END
       WHERE (c.requester_id = ? OR c.receiver_id = ?)
         AND c.status = 'ACCEPTED'
       ORDER BY c.created_at DESC`,
      [userId, userId, userId, userId]
    );

    return res.json(rows);
  } catch (err) {
    console.error('Fetch connect list error:', err);
    return res.status(500).json({ message: 'Server error' });
  }
});
app.get('/users', async (req, res) => {
  try {
    const [rows] = await pool.query(
      `SELECT user_id, name, email, class_year, college, photo_url
       FROM users
       ORDER BY name ASC`
    );

    return res.json(rows);
  } catch (err) {
    console.error('Fetch users error:', err);
    return res.status(500).json({ message: 'Server error' });
  }
});
app.post('/messages/send', async (req, res) => {
  const { sender_id, receiver_id, content } = req.body;

  if (!sender_id || !receiver_id || !content) {
    return res
      .status(400)
      .json({ message: 'Missing sender_id, receiver_id, or content' });
  }

  try {
    await pool.query(
      `INSERT INTO messages (sender_id, receiver_id, content)
       VALUES (?, ?, ?)`,
      [sender_id, receiver_id, content]
    );

    return res.status(200).json({ message: 'Message sent' });
  } catch (err) {
    console.error('Send message error:', err);
    return res.status(500).json({ message: 'Server error' });
  }
});
app.get('/messages/history/:userA/:userB', async (req, res) => {
  const userA = req.params.userA;
  const userB = req.params.userB;

  try {
    const [rows] = await pool.query(
      `SELECT message_id,
              sender_id,
              receiver_id,
              content,
              created_at
       FROM messages
       WHERE (sender_id = ? AND receiver_id = ?)
          OR (sender_id = ? AND receiver_id = ?)
       ORDER BY created_at ASC`,
      [userA, userB, userB, userA]
    );

    return res.json(rows);
  } catch (err) {
    console.error('Fetch messages error:', err);
    return res.status(500).json({ message: 'Server error' });
  }
});
