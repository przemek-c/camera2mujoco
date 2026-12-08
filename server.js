import express from 'express';
import fs from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);

const app = express();
const PORT = Number(process.env.PORT) || 3000;
const PROJECT_ROOT = path.resolve(__dirname, 'video2mujoco-bimanual');

app.use(express.static(path.join(__dirname, 'public')));

async function collectFiles(dir, base = '') {
  const entries = await fs.readdir(dir, { withFileTypes: true });
  const results = [];
  for (const entry of entries.sort((a, b) => a.name.localeCompare(b.name))) {
    if (entry.name === '.git' || entry.name === '__pycache__') continue;
    const rel = base ? `${base}/${entry.name}` : entry.name;
    const full = path.join(dir, entry.name);
    if (entry.isDirectory()) {
      results.push({ path: rel, type: 'dir' });
      const nested = await collectFiles(full, rel);
      results.push(...nested);
    } else {
      const stat = await fs.stat(full);
      results.push({ path: rel, type: 'file', size: stat.size });
    }
  }
  return results;
}

app.get('/api/tree', async (_req, res) => {
  try {
    const files = await collectFiles(PROJECT_ROOT);
    res.json({ root: 'video2mujoco-bimanual', files });
  } catch (err) {
    res.status(404).json({ error: 'Project directory not found' });
  }
});

app.get('/api/file', async (req, res) => {
  const relPath = typeof req.query.path === 'string' ? req.query.path : '';
  if (!relPath) {
    return res.status(400).json({ error: 'Missing path parameter' });
  }
  const resolved = path.resolve(PROJECT_ROOT, relPath);
  if (resolved !== PROJECT_ROOT && !resolved.startsWith(PROJECT_ROOT + path.sep)) {
    return res.status(403).json({ error: 'Invalid path' });
  }
  try {
    const stat = await fs.stat(resolved);
    if (!stat.isFile()) {
      return res.status(400).json({ error: 'Path is not a file' });
    }
    const content = await fs.readFile(resolved, 'utf-8');
    res.json({ path: relPath, content });
  } catch {
    res.status(404).json({ error: 'File not found' });
  }
});

app.get('*', (_req, res) => {
  res.sendFile(path.join(__dirname, 'public', 'index.html'));
});

app.listen(PORT, '0.0.0.0', () => {
  console.log(`video2mujoco-bimanual explorer listening on http://0.0.0.0:${PORT}`);
});
