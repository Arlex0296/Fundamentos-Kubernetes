const assert = require('node:assert/strict');
const { test } = require('node:test');
const fs = require('node:fs');
const path = require('node:path');
const os = require('node:os');
const { normalizar, evaluar, githubLink, verificarGithub, actualizar, puntuar } = require('./bonus-comunidad');
const base = 'https://github.com/edwinbermudez91/Fundamentos-Kubernetes';
const pr = 'contribucion_pr_url';
const peer = 'peer_review_url';
const user = 'alumna';
const participante = { user: { login: 'Alumna' } };
const link = githubLink(pr, base + '/pull/42');

function api({ files = [], reviews = [], inline = [], comments = [], issue = {}, autor = participante, error } = {}) {
  return {
    rest: {
      pulls: {
        get: async () => {
          if (error) throw error;
          return { data: autor };
        },
        listFiles: files, listReviews: reviews, listReviewComments: inline
      },
      issues: { get: async () => ({ data: issue }), listComments: comments }
    },
    paginate: async items => items
  };
}

test('rechazar enlaces sin recurso, repositorios ajenos, dominios falsos o credenciales', () => {
  for (const url of [base + '/pull/', base + '/pull/0', base + '/issues/1', base + '/pull/42/files',
    base.replace('edwinbermudez91', 'otro') + '/pull/42', base + '/pull/1?fake=2']) {
    assert.equal(normalizar(pr, url), '');
  }
  assert.equal(normalizar(peer, base + '/issues/1#issuecomment-123'), base + '/issues/1');
  assert.equal(normalizar('video_demo_url', 'https://youtube.com/'), '');
  assert.equal(normalizar('social_post_url', 'https://x.com.ejemplo.org/user/status/1'), '');
  assert.equal(normalizar('video_demo_url', 'https://user:clave@youtu.be/abc'), '');
});

test('la misma publicación no puntúa dos veces y los cambios de URL pierden la aprobación', () => {
  const url = 'https://www.linkedin.com/posts/ejemplo';
  const solicitudes = { video_demo_url: url, social_post_url: url };
  const decision = { url, estado: 'verificado' };
  const decisiones = { video_demo_url: decision, social_post_url: decision };
  assert.deepEqual(evaluar(solicitudes, decisiones).map(b => b.xp), [100, 0]);
  solicitudes.video_demo_url = 'https://youtu.be/otra';
  assert.deepEqual(evaluar(solicitudes, decisiones).map(b => b.estado), ['pendiente', 'verificado']);
});

test('el PR debe ser propio y aportar cambios fuera de las entregas', async () => {
  const files = [{ filename: 'proyecto-final/README.md' }];
  assert(await verificarGithub(api({ files }), user, pr, link));
  assert(!await verificarGithub(api({ files, autor: { user: { login: 'otra' } } }), user, pr, link));
  assert(!await verificarGithub(api({ files: [{ filename: 'aportes-comunidad/soluciones-retos/alumna/README.md' }] }), user, pr, link));
});

test('revisión o ayuda comprobada en un PR o issue ajeno', async () => {
  const issue = { pull_request: {}, user: { login: 'otro' } };
  const reviews = [{ ...participante, state: 'APPROVED' }];
  assert(await verificarGithub(api({ issue, reviews }), user, peer, link));
  assert(!await verificarGithub(api({ issue }), user, peer, link));
  assert(!await verificarGithub(api({ issue: { ...issue, ...participante }, reviews }), user, peer, link));
  const comments = [{ ...participante, body: 'Revisa el puerto del Service' }];
  assert(await verificarGithub(api({ issue, inline: comments }), user, peer, link));
  assert(await verificarGithub(api({ comments }), user, peer, githubLink(peer, base + '/issues/3')));
});

test('el registro se conserva sin conexión y un 404 no acredita una contribución', async () => {
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'bonus-test-'));
  try {
    const registry = path.join(root, 'registro.json');
    const dir = path.join(root, user);
    fs.mkdirSync(dir);
    fs.writeFileSync(registry, '{}');
    fs.writeFileSync(path.join(dir, 'comunidad-bonus.json'), JSON.stringify({ [pr]: link.url }));
    const check = async github => {
      await actualizar(github, root, user, registry);
      return puntuar(dir, user, registry)[0].estado;
    };
    assert.equal(await check(api({ files: [{ filename: 'README.md' }] })), 'verificado');
    assert.equal(await check(api({ error: { status: 503 } })), 'verificado');
    assert.equal(await check(api({ error: { status: 404 } })), 'corregir');
  } finally {
    fs.rmSync(root, { recursive: true, force: true });
  }
});
