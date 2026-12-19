const fs = require('fs');
const path = require('path');

const registro = path.resolve(__dirname, '../.github/bonus-verificados.json');
const repo = { owner: 'edwinbermudez91', repo: 'Fundamentos-Kubernetes' };
const campos = {
  video_demo_url: ['Video Demo', 100],
  social_post_url: ['Publicación en redes', 50],
  peer_review_url: ['Peer Review', 50],
  contribucion_pr_url: ['Contribución PR', 50]
};

function githubLink(field, raw) {
  if (typeof raw !== 'string') return null;
  const match = /^https:\/\/github\.com\/edwinbermudez91\/Fundamentos-Kubernetes\/(pull|issues)\/([1-9]\d*)\/?(?:#(?:issuecomment-|pullrequestreview-|discussion_r)\d+)?$/i.exec(raw);
  if (!match || !Number.isSafeInteger(Number(match[2]))) return null;
  const type = match[1].toLowerCase();
  if (field === 'contribucion_pr_url' && type !== 'pull') return null;
  return { type, number: Number(match[2]), url: `https://github.com/${repo.owner}/${repo.repo}/${type}/${match[2]}` };
}

function normalizar(field, raw) {
  if (typeof raw !== 'string' || /[\s\\]/.test(raw)) return '';
  if (['peer_review_url', 'contribucion_pr_url'].includes(field)) return githubLink(field, raw)?.url || '';
  let url;
  try { url = new URL(raw); } catch { return ''; }
  if (url.protocol !== 'https:' || url.username || url.password || url.port) return '';
  const host = url.hostname.replace(/^www\./, '');
  const post = host === 'linkedin.com' && /^\/(posts|feed\/update)\/[^/]+/.test(url.pathname);
  const video = (host === 'youtube.com' && ((url.pathname === '/watch' && url.searchParams.get('v')) ||
      /^\/(shorts|live)\/[\w-]+/.test(url.pathname))) ||
    (host === 'youtu.be' && /^\/[\w-]+\/?$/.test(url.pathname)) ||
    (host === 'loom.com' && /^\/share\/[\w-]+/.test(url.pathname)) ||
    (host === 'vimeo.com' && /^\/\d+/.test(url.pathname));
  const social = (['x.com', 'twitter.com'].includes(host) && /^\/\w+\/status\/\d+/.test(url.pathname)) ||
    (host === 'instagram.com' && /^\/(p|reel)\/[\w-]+/.test(url.pathname));
  url.hash = '';
  return post || (field === 'video_demo_url' ? video : social) ? url.href : '';
}

function leerBonus(dir) {
  const solicitudes = {};
  for (const folder of [dir, path.join(dir, 'proyecto-final')]) {
    const file = path.join(folder, 'comunidad-bonus.json');
    if (!fs.existsSync(file)) continue;
    let data;
    try { data = JSON.parse(fs.readFileSync(file, 'utf8')); } catch { continue; }
    for (const key of Object.keys(campos)) {
      if (data?.[key]) solicitudes[key] = data[key];
    }
  }
  return solicitudes;
}

function evaluar(solicitudes, aprobaciones = {}) {
  const usados = new Set();
  const resultado = [];
  for (const [key, [nombre, xp]] of Object.entries(campos)) {
    if (!solicitudes[key]) continue;
    const url = normalizar(key, solicitudes[key]);
    const decision = aprobaciones[key];
    let estado = 'pendiente';
    if (!url || usados.has(url)) estado = 'corregir';
    else if (decision?.url === url && ['verificado', 'corregir'].includes(decision.estado)) estado = decision.estado;
    if (estado === 'verificado') usados.add(url);
    resultado.push({ nombre, estado, xp: estado === 'verificado' ? xp : 0 });
  }
  return resultado;
}

function puntuar(dir, user, file = registro) {
  const solicitudes = leerBonus(dir);
  if (!Object.keys(solicitudes).length) return [];
  const datos = JSON.parse(fs.readFileSync(file, 'utf8'));
  return evaluar(solicitudes, datos[user.toLowerCase()]);
}

async function verificarGithub(github, user, field, link) {
  const { number, type } = link;
  const propio = item => item.user?.login?.toLowerCase() === user.toLowerCase();
  const params = { ...repo, pull_number: number };
  if (field === 'contribucion_pr_url') {
    const { data } = await github.rest.pulls.get(params);
    if (!propio(data)) return false;
    const files = await github.paginate(github.rest.pulls.listFiles, { ...params, per_page: 100 });
    return files.some(f => !f.filename.startsWith('aportes-comunidad/soluciones-retos/'));
  }
  const issue = { ...repo, issue_number: number };
  const { data } = await github.rest.issues.get(issue);
  if (propio(data) || Boolean(data.pull_request) !== (type === 'pull')) return false;
  const participo = item => propio(item) && Boolean(item.body?.trim());
  if (type === 'pull') {
    const reviews = await github.paginate(github.rest.pulls.listReviews, { ...params, per_page: 100 });
    if (reviews.some(r => propio(r) && (['APPROVED', 'CHANGES_REQUESTED'].includes(r.state) ||
        (r.state === 'COMMENTED' && participo(r))))) return true;
    const inline = await github.paginate(github.rest.pulls.listReviewComments, { ...params, per_page: 100 });
    if (inline.some(participo)) return true;
  }
  const comments = await github.paginate(github.rest.issues.listComments, { ...issue, per_page: 100 });
  return comments.some(participo);
}

// Solo se ejecuta desde los workflows de la rama principal. Los estudiantes
// presentan enlaces, nunca decisiones. Cada decisión corresponde a una URL.
async function actualizar(github, root, onlyUser, file = registro) {
  const data = JSON.parse(fs.readFileSync(file, 'utf8'));
  for (const entry of fs.readdirSync(root, { withFileTypes: true })) {
    const user = entry.name.toLowerCase();
    if (!entry.isDirectory() || !/^[a-z0-9-]+$/.test(user) || (onlyUser && user !== onlyUser.toLowerCase())) continue;
    const solicitudes = leerBonus(path.join(root, entry.name));
    for (const field of ['peer_review_url', 'contribucion_pr_url']) {
      const link = githubLink(field, solicitudes[field]);
      if (!link) continue;
      let ok;
      try {
        ok = await verificarGithub(github, user, field, link);
      } catch (err) {
        if (err.status !== 404) {
          console.warn(`No se pudo verificar ${field} de @${user}. Se conserva la decisión anterior.`);
          continue;
        }
        ok = false;
      }
      if (!Object.hasOwn(data, user)) data[user] = {};
      data[user][field] = { url: link.url, estado: ok ? 'verificado' : 'corregir' };
    }
  }
  fs.writeFileSync(file, JSON.stringify(data, null, 2) + '\n');
}

module.exports = { actualizar, evaluar, githubLink, normalizar, puntuar, verificarGithub };
