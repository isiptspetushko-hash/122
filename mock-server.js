'use strict';

const http = require('http');
const crypto = require('crypto');

const arg = (name, fallback) => {
  const index = process.argv.indexOf(name);
  return index >= 0 ? process.argv[index + 1] : fallback;
};
const port = Number(arg('--port', '8080'));
const allowedOrigin = arg('--origin', 'http://localhost:5555');
const accessTtlSec = Number(arg('--ttl', '900')); // по умолчанию 15 мин; для теста: --ttl 60
const refreshTtlSec = 7 * 24 * 3600;

const now = () => new Date().toISOString();
const hashPassword = (raw) => crypto.createHash('sha256').update(String(raw)).digest('hex');

const users = [
  {
    id: 1,
    login: 'fan',
    name: 'Фанат конгрегации',
    email: 'fan@ghost.band',
    passwordHash: hashPassword('fan123'),
    role: 'fan',
  },
  {
    id: 2,
    login: 'manager',
    name: 'Менеджер тура',
    email: 'manager@ghost.band',
    passwordHash: hashPassword('manager123'),
    role: 'manager',
  },
  {
    id: 3,
    login: 'admin',
    name: 'Кардинал Копиа',
    email: 'admin@ghost.band',
    passwordHash: hashPassword('admin123'),
    role: 'admin',
  },
];

// Взятые билеты фанатов: { id, userId, concertId, bookedAt }
const tickets = [
  { id: 1, userId: 1, concertId: 1, bookedAt: '2026-12-01T12:00:00.000Z' },
];

const accessTokens = new Map();
const refreshTokens = new Map();

function sanitizeUser(u) {
  return { id: u.id, login: u.login, name: u.name, email: u.email, role: u.role };
}

function issueTokens(user) {
  const accessToken = 'acc_' + crypto.randomBytes(24).toString('hex');
  const refreshToken = 'ref_' + crypto.randomBytes(24).toString('hex');
  accessTokens.set(accessToken, {
    userId: user.id,
    expiresAt: Date.now() + accessTtlSec * 1000,
  });
  refreshTokens.set(refreshToken, {
    userId: user.id,
    expiresAt: Date.now() + refreshTtlSec * 1000,
  });
  return {
    accessToken,
    refreshToken,
    expiresIn: accessTtlSec,
    user: sanitizeUser(user),
  };
}

function getAuthUser(req) {
  const header = req.headers['authorization'] || '';
  if (!header.startsWith('Bearer ')) return { error: 401, message: 'Требуется аутентификация' };
  const token = header.slice(7).trim();
  const session = accessTokens.get(token);
  if (!session) return { error: 401, message: 'Недействительный токен доступа' };
  if (Date.now() > session.expiresAt) {
    accessTokens.delete(token);
    return { error: 401, message: 'Срок действия токена истёк' };
  }
  const user = users.find((u) => u.id === session.userId);
  if (!user) return { error: 401, message: 'Пользователь не найден' };
  return { user, token };
}

const albums = [
  {id: 1, title: 'Impera', catalogCode: 'GHOST-IMP', albumType: 'studio', year: 2022, label: 'Loma Vista', coverUrl: '', deletedAt: null},
  {id: 2, title: 'Prequelle', catalogCode: 'GHOST-PREQ', albumType: 'studio', year: 2018, label: 'Loma Vista', coverUrl: '', deletedAt: null},
  {id: 3, title: 'Meliora', catalogCode: 'GHOST-MEL', albumType: 'studio', year: 2015, label: 'Loma Vista', coverUrl: '', deletedAt: null},
];
const memberNames = [
  ['Chris', 'Catalyst', 'Гитара'], ['Per', 'Eriksson', 'Гитара'],
  ['Henrik', 'Palm', 'Бас'], ['Martin', 'Persner', 'Гитара'],
  ['Simon', 'Söderberg', 'Гитара'], ['Mia', 'Karlsson', 'Вокал'],
  ['Lars', 'Nilsson', 'Ударные'], ['Elin', 'Berg', 'Клавиши'],
  ['Jonas', 'Lind', 'Бас'], ['Anna', 'Holm', 'Вокал'],
  ['Erik', 'Storm', 'Ударные'], ['Nora', 'West', 'Клавиши'],
];
const members = memberNames.map(([firstName, lastName, role], index) => ({
  id: index + 1, firstName, lastName, role,
  email: `member${index + 1}@example.com`, joinedYear: 2016 + (index % 8),
  yearsInBand: 1 + (index % 9), fee: 70000 + index * 5000,
  photoUrl: '', bio: '', albumIds: [1 + (index % 3)],
  stageName: `Ghoul ${index + 1}`, maskCode: `MASK-${index + 1}`,
  appointedOn: '2024-01-01', deletedAt: null,
}));
const merchNames = [
  ['Футболка Meliora', 'Одежда'], ['Худи Impera', 'Одежда'],
  ['Винил Prequelle', 'Винил'], ['Винил Impera', 'Винил'],
  ['Винил Meliora', 'Винил'], ['CD Meliora', 'CD'],
  ['CD Impera', 'CD'], ['Постер Imperatour', 'Постеры'],
  ['Постер Papa Emeritus', 'Постеры'], ['Бейсболка Ghost', 'Аксессуары'],
  ['Значок Nameless Ghoul', 'Аксессуары'], ['Шоппер Grucifix', 'Аксессуары'],
  ['Лонгслив Seven Inches', 'Одежда'],
];
const merch = merchNames.map(([name, category], index) => ({
  id: index + 1, name, sku: `GH-${String(index + 1).padStart(3, '0')}`,
  category, albumId: 1 + (index % 3), stock: 5 + index * 3,
  price: 700 + index * 250, deletedAt: null,
}));
const tracks = [
  {id: 1, title: 'Kaisarion', albumId: 1, trackNumber: 2, durationSeconds: 302, genre: 'Рок', deletedAt: null},
  {id: 2, title: 'Rats', albumId: 2, trackNumber: 2, durationSeconds: 261, genre: 'Хард-рок', deletedAt: null},
  {id: 3, title: 'Cirice', albumId: 3, trackNumber: 4, durationSeconds: 362, genre: 'Хеви-метал', deletedAt: null},
];
const concerts = [
  {id: 1, city: 'Стокгольм', venue: 'Зал «Арена»', date: '2027-03-20', albumId: 1, memberIds: [1, 4], ticketCode: 'IMP-270320', ticketPrice: 3500, contactEmail: 'concert@example.com', status: 'plan', deletedAt: null},
  {id: 2, city: 'Линчёпинг', venue: 'Saab Arena', date: '2027-04-12', albumId: 2, memberIds: [2, 5], ticketCode: 'PRE-270412', ticketPrice: 4200, contactEmail: 'tour@ghost.band', status: 'plan', deletedAt: null},
];

const db = {merch, members, albums, tracks, concerts};
const uniqueKeys = {
  merch: ['sku'], members: ['email', 'maskCode'], albums: ['catalogCode'],
  tracks: ['trackNumber'], concerts: ['ticketCode'],
};
const required = {
  merch: ['name', 'sku', 'category', 'albumId', 'stock', 'price'],
  members: ['firstName', 'lastName', 'role', 'email', 'joinedYear', 'yearsInBand', 'fee', 'albumIds', 'stageName', 'maskCode', 'appointedOn'],
  albums: ['title', 'catalogCode', 'albumType', 'year', 'label'],
  tracks: ['title', 'albumId', 'trackNumber', 'durationSeconds', 'genre'],
  concerts: ['city', 'venue', 'date', 'albumId', 'memberIds', 'ticketCode', 'ticketPrice', 'contactEmail', 'status'],
};

function send(res, status, body) {
  res.writeHead(status, {'Content-Type': 'application/json; charset=utf-8'});
  res.end(body === undefined ? '' : JSON.stringify(body));
}

function readBody(req) {
  return new Promise((resolve, reject) => {
    let raw = '';
    req.on('data', chunk => {
      raw += chunk;
      if (raw.length > 1_000_000) req.destroy();
    });
    req.on('end', () => {
      try { resolve(raw ? JSON.parse(raw) : {}); } catch (error) { reject(error); }
    });
    req.on('error', reject);
  });
}

function validate(kind, input, currentId) {
  const errors = {};
  for (const key of required[kind]) {
    const value = input[key];
    if (value === undefined || value === null || value === '' ||
        (Array.isArray(value) && value.length === 0)) errors[key] = 'Заполните поле';
  }
  for (const key of uniqueKeys[kind]) {
    const duplicate = db[kind].find(row => row.id !== currentId && !row.deletedAt &&
      String(row[key]).toLowerCase() === String(input[key]).toLowerCase() &&
      (kind !== 'tracks' || row.albumId === input.albumId));
    if (duplicate) errors[key] = 'Это значение уже используется';
  }
  if ('albumId' in input && !albums.some(row => row.id === Number(input.albumId) && !row.deletedAt)) {
    errors.albumId = 'Альбом не найден';
  }
  if (Array.isArray(input.albumIds) && input.albumIds.some(id => !albums.some(row => row.id === Number(id) && !row.deletedAt))) {
    errors.albumIds = 'Один из альбомов не найден';
  }
  if (kind === 'concerts' && Array.isArray(input.memberIds)) {
    const allowed = members.filter(row => !row.deletedAt && row.albumIds.includes(Number(input.albumId))).map(row => row.id);
    if (input.memberIds.some(id => !allowed.includes(Number(id)))) errors.memberIds = 'Участник не связан с выбранным альбомом';
  }
  return errors;
}

function conflictCount(kind, id, hard) {
  if (kind === 'albums') {
    return tracks.concat(concerts, merch).filter(row => row.albumId === id && (hard || !row.deletedAt)).length +
      members.filter(row => row.albumIds.includes(id) && (hard || !row.deletedAt)).length;
  }
  if (kind === 'members') {
    return concerts.filter(row => row.memberIds.includes(id) && (hard || !row.deletedAt)).length;
  }
  if (kind === 'concerts') {
    return tickets.filter(t => t.concertId === id).length;
  }
  return 0;
}

function list(kind, params) {
  let rows = db[kind].filter(row => params.get('includeDeleted') === 'true' || !row.deletedAt);
  const search = (params.get('search') || '').trim().toLowerCase();
  if (search) rows = rows.filter(row => Object.values(row).some(value =>
    !Array.isArray(value) && String(value ?? '').toLowerCase().includes(search)));
  const aliases = {
    years: 'yearsInBand', duration: 'durationSeconds',
    price: kind === 'concerts' ? 'ticketPrice' : 'price', year: 'year', stock: 'stock',
  };
  const ignored = new Set(['search', 'sort', 'page', 'size', 'includeDeleted', '__delay', '__fail']);
  for (const [key, value] of params) {
    if (ignored.has(key) || value === '') continue;
    const range = key.match(/^(.*)(From|To)$/);
    if (range) {
      const field = aliases[range[1]] || range[1];
      const number = Number(value);
      rows = rows.filter(row => range[2] === 'From' ? Number(row[field]) >= number : Number(row[field]) <= number);
    } else {
      rows = rows.filter(row => String(row[key]) === value);
    }
  }
  const [sortField, direction = 'asc'] = (params.get('sort') || 'id,asc').split(',');
  rows.sort((a, b) => {
    const x = a[sortField]; const y = b[sortField];
    const result = typeof x === 'number' && typeof y === 'number'
      ? x - y : String(x ?? '').localeCompare(String(y ?? ''), 'ru');
    return direction === 'desc' ? -result : result;
  });
  const total = rows.length;
  const size = Math.min(50, Math.max(1, Number(params.get('size')) || 10));
  const page = Math.max(1, Number(params.get('page')) || 1);
  return {items: rows.slice((page - 1) * size, page * size), page, size, total, totalPages: Math.max(1, Math.ceil(total / size))};
}

const server = http.createServer(async (req, res) => {
  res.setHeader('Access-Control-Allow-Origin', allowedOrigin);
  res.setHeader('Vary', 'Origin');
  res.setHeader('Access-Control-Allow-Methods', 'GET,POST,PUT,DELETE,OPTIONS');
  res.setHeader('Access-Control-Allow-Headers', 'Content-Type,Authorization');
  if (req.method === 'OPTIONS') return send(res, 204);

  const url = new URL(req.url, `http://${req.headers.host}`);
  if (!url.pathname.startsWith('/api/')) return send(res, 404, {message: 'Маршрут не найден'});
  if (url.searchParams.get('__delay')) await new Promise(resolve => setTimeout(resolve, Number(url.searchParams.get('__delay')) || 0));
  if (url.searchParams.get('__fail')) return send(res, Number(url.searchParams.get('__fail')) || 500, {message: 'Тестовая ошибка сервера'});
  if (url.pathname === '/api/__health') return send(res, 200, {status: 'ok', ttl: accessTtlSec});

  try {
    // --- АУТЕНТИФИКАЦИЯ ---
    if (req.method === 'POST' && url.pathname === '/api/auth/login') {
      const body = await readBody(req);
      const loginInput = String(body.login || body.email || '').trim().toLowerCase();
      const password = String(body.password || '');
      const user = users.find((u) => u.login.toLowerCase() === loginInput || u.email.toLowerCase() === loginInput);
      if (!user || user.passwordHash !== hashPassword(password)) {
        return send(res, 401, {message: 'Неверный логин или пароль'});
      }
      return send(res, 200, issueTokens(user));
    }

    if (req.method === 'POST' && url.pathname === '/api/auth/register') {
      const body = await readBody(req);
      const name = String(body.name || '').trim();
      const email = String(body.email || '').trim().toLowerCase();
      const login = String(body.login || '').trim().toLowerCase();
      const password = String(body.password || '');
      const errors = {};
      if (!name) errors.name = 'Укажите имя и фамилию';
      if (!email || !email.includes('@')) errors.email = 'Укажите корректный email';
      if (users.some((u) => u.email === email)) errors.email = 'Этот email уже зарегистрирован';
      if (!login || login.length < 3) errors.login = 'Укажите логин (минимум 3 символа)';
      if (users.some((u) => u.login === login)) errors.login = 'Этот логин уже занят';
      if (password.length < 8 || !/\d/.test(password) || !/[^A-Za-z0-9]/.test(password)) {
        errors.password = 'Минимум 8 символов, цифра и специальный символ';
      }
      if (Object.keys(errors).length) {
        return send(res, 422, {message: 'Проверьте поля регистрации', errors});
      }
      const newUser = {
        id: Math.max(0, ...users.map((u) => u.id)) + 1,
        login,
        name,
        email,
        passwordHash: hashPassword(password),
        role: 'fan',
      };
      users.push(newUser);
      return send(res, 201, issueTokens(newUser));
    }

    if (req.method === 'POST' && url.pathname === '/api/auth/refresh') {
      const body = await readBody(req);
      const token = String(body.refreshToken || '').trim();
      const session = refreshTokens.get(token);
      if (!session || Date.now() > session.expiresAt) {
        refreshTokens.delete(token);
        return send(res, 401, {message: 'Сессия истекла. Войдите снова.'});
      }
      const user = users.find((u) => u.id === session.userId);
      if (!user) return send(res, 401, {message: 'Пользователь не найден'});
      refreshTokens.delete(token);
      return send(res, 200, issueTokens(user));
    }

    if (req.method === 'GET' && url.pathname === '/api/auth/me') {
      const auth = getAuthUser(req);
      if (auth.error) return send(res, auth.error, {message: auth.message});
      return send(res, 200, sanitizeUser(auth.user));
    }

    if (req.method === 'POST' && url.pathname === '/api/auth/logout') {
      const header = req.headers['authorization'] || '';
      if (header.startsWith('Bearer ')) accessTokens.delete(header.slice(7).trim());
      const body = await readBody(req);
      if (body.refreshToken) refreshTokens.delete(String(body.refreshToken).trim());
      return send(res, 200, {status: 'logged_out'});
    }

    // --- ПРОВЕРКА АВТОРИЗАЦИИ ---
    const auth = getAuthUser(req);
    if (auth.error) return send(res, auth.error, {message: auth.message});
    const currentUser = auth.user;

    // --- БИЛЕТЫ ФАНАТА (/api/tickets) ---
    if (url.pathname === '/api/tickets' && req.method === 'GET') {
      if (currentUser.role !== 'fan') {
        return send(res, 403, {message: 'Раздел билетов доступен только фанатам'});
      }
      const my = tickets
        .filter((t) => t.userId === currentUser.id)
        .map((t) => ({
          ...t,
          concert: concerts.find((c) => c.id === t.concertId) || null,
        }));
      return send(res, 200, my);
    }

    if (url.pathname === '/api/tickets' && req.method === 'POST') {
      if (currentUser.role !== 'fan') {
        return send(res, 403, {message: 'Взять билет может только пользователь с ролью «Фанат»'});
      }
      const body = await readBody(req);
      const concertId = Number(body.concertId);
      const concert = concerts.find((c) => c.id === concertId && !c.deletedAt);
      if (!concert) return send(res, 404, {message: 'Концерт не найден'});
      if (concert.status !== 'plan') {
        return send(res, 409, {message: 'Билеты доступны только на концерты в статусе «план»'});
      }
      if (tickets.some((t) => t.userId === currentUser.id && t.concertId === concertId)) {
        return send(res, 409, {message: 'Вы уже взяли билет на этот концерт'});
      }
      const ticket = {
        id: Math.max(0, ...tickets.map((t) => t.id)) + 1,
        userId: currentUser.id,
        concertId,
        bookedAt: now(),
      };
      tickets.push(ticket);
      return send(res, 201, {...ticket, concert});
    }

    const ticketDeleteMatch = url.pathname.match(/^\/api\/tickets\/(\d+)$/);
    if (ticketDeleteMatch && req.method === 'DELETE') {
      if (currentUser.role !== 'fan') {
        return send(res, 403, {message: 'Возврат билета доступен только фанату'});
      }
      const ticketId = Number(ticketDeleteMatch[1]);
      const idx = tickets.findIndex((t) => t.id === ticketId && t.userId === currentUser.id);
      if (idx < 0) return send(res, 404, {message: 'Билет не найден'});
      tickets.splice(idx, 1);
      return send(res, 204);
    }

    // --- АДМИНИСТРАТИВНЫЕ РАЗДЕЛЫ: ПОЛЬЗОВАТЕЛИ И СТАТИСТИКА ---
    if (url.pathname === '/api/admin/stats' && req.method === 'GET') {
      if (currentUser.role !== 'admin') {
        return send(res, 403, {message: 'Статистика группы доступна только администратору'});
      }
      return send(res, 200, {
        albumsActive: albums.filter((a) => !a.deletedAt).length,
        tracksActive: tracks.filter((t) => !t.deletedAt).length,
        membersActive: members.filter((m) => !m.deletedAt).length,
        merchActive: merch.filter((m) => !m.deletedAt).length,
        merchStockTotal: merch.filter((m) => !m.deletedAt).reduce((s, m) => s + Number(m.stock || 0), 0),
        concertsPlanned: concerts.filter((c) => !c.deletedAt && c.status === 'plan').length,
        ticketsBooked: tickets.length,
        usersTotal: users.length,
        deletedTotal: [...albums, ...tracks, ...members, ...merch, ...concerts].filter((r) => r.deletedAt).length,
      });
    }

    if (url.pathname === '/api/users' && req.method === 'GET') {
      if (currentUser.role !== 'admin') {
        return send(res, 403, {message: 'Доступ запрещён: требуется роль администратора'});
      }
      return send(res, 200, users.map(sanitizeUser));
    }

    const userRoleMatch = url.pathname.match(/^\/api\/users\/(\d+)\/role$/);
    if (userRoleMatch && req.method === 'PUT') {
      if (currentUser.role !== 'admin') {
        return send(res, 403, {message: 'Изменение ролей доступно только администратору'});
      }
      const targetId = Number(userRoleMatch[1]);
      const target = users.find((u) => u.id === targetId);
      if (!target) return send(res, 404, {message: 'Пользователь не найден'});
      const body = await readBody(req);
      if (!['fan', 'manager', 'admin'].includes(body.role)) {
        return send(res, 422, {message: 'Некорректная роль', errors: {role: 'Допустимы fan, manager, admin'}});
      }
      target.role = body.role;
      return send(res, 200, sanitizeUser(target));
    }

    // --- КАТАЛОГИ ПРЕДМЕТНОЙ ОБЛАСТИ (Таблица 1 разграничения прав) ---
    const parts = url.pathname.slice(5).split('/').filter(Boolean);
    const kind = parts[0];
    if (!db[kind]) return send(res, 404, {message: 'Каталог не найден'});
    const id = Number(parts[1]);

    // Проверка прав по Таблице 1:
    // - Фанат: только GET (чтение)
    // - Менеджер: создание/изменение/логическое удаление ТОЛЬКО концертов
    // - Администратор: всё + восстановление и физическое удаление
    const isWrite = req.method === 'POST' || req.method === 'PUT' || req.method === 'DELETE';
    if (isWrite) {
      if (currentUser.role === 'fan') {
        return send(res, 403, {message: 'Недостаточно прав: фанат может только просматривать каталоги'});
      }
      if (currentUser.role === 'manager' && kind !== 'concerts') {
        return send(res, 403, {message: 'Менеджер тура может изменять только афишу концертов'});
      }
    }

    if (req.method === 'GET' && parts[1] === 'lookup') {
      return send(res, 200, db[kind].filter(row => !row.deletedAt));
    }
    if (req.method === 'GET' && parts.length === 1) return send(res, 200, list(kind, url.searchParams));
    if (req.method === 'GET' && Number.isInteger(id)) {
      const row = db[kind].find(item => item.id === id);
      return row ? send(res, 200, row) : send(res, 404, {message: 'Запись не найдена'});
    }
    if (req.method === 'POST' && parts[1] === 'bulk-delete') {
      const body = await readBody(req); const ids = new Set((body.ids || []).map(Number));
      let deleted = 0;
      for (const row of db[kind]) if (ids.has(row.id) && !row.deletedAt) { row.deletedAt = now(); deleted++; }
      return send(res, 200, {deleted});
    }
    if (req.method === 'POST' && parts[2] === 'restore' && Number.isInteger(id)) {
      if (currentUser.role !== 'admin') {
        return send(res, 403, {message: 'Восстановление записей доступно только администратору'});
      }
      const row = db[kind].find(item => item.id === id);
      if (!row) return send(res, 404, {message: 'Запись не найдена'});
      row.deletedAt = null; return send(res, 200, row);
    }
    if (req.method === 'POST' && parts.length === 1) {
      const body = await readBody(req); const errors = validate(kind, body, null);
      if (Object.keys(errors).length) return send(res, 422, {message: 'Проверьте поля формы', errors});
      const row = {...body, id: Math.max(0, ...db[kind].map(item => item.id)) + 1, deletedAt: null};
      db[kind].push(row); return send(res, 201, row);
    }
    if (req.method === 'PUT' && Number.isInteger(id)) {
      const index = db[kind].findIndex(item => item.id === id);
      if (index < 0) return send(res, 404, {message: 'Запись не найдена'});
      const body = await readBody(req); const errors = validate(kind, body, id);
      if (Object.keys(errors).length) return send(res, 422, {message: 'Проверьте поля формы', errors});
      db[kind][index] = {...body, id, deletedAt: db[kind][index].deletedAt};
      return send(res, 200, db[kind][index]);
    }
    if (req.method === 'DELETE' && Number.isInteger(id)) {
      const hard = url.searchParams.get('hard') === 'true';
      if (hard && currentUser.role !== 'admin') {
        return send(res, 403, {message: 'Физическое удаление доступно только администратору'});
      }
      const index = db[kind].findIndex(item => item.id === id);
      if (index < 0) return send(res, 404, {message: 'Запись не найдена'});
      const count = conflictCount(kind, id, hard);
      if (count) return send(res, 409, {message: `Удаление невозможно. Связанных записей: ${count}`});
      if (hard) db[kind].splice(index, 1); else db[kind][index].deletedAt = now();
      return send(res, 204);
    }
    return send(res, 404, {message: 'Маршрут не найден'});
  } catch (error) {
    console.error(error);
    return send(res, 500, {message: 'Внутренняя ошибка сервера'});
  }
});

server.listen(port, () => {
  console.log(`Ghost Band API: http://localhost:${port}/api`);
  console.log(`CORS origin: ${allowedOrigin}`);
  console.log(`Access token TTL: ${accessTtlSec}s`);
});