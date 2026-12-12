// ===== Cliente Web Integrado à API REST Autenticada do Phoenix =====

const TOKEN_KEY = "drone_routes_token";
const USER_KEY = "drone_routes_user";

function obterToken() {
  return localStorage.getItem(TOKEN_KEY);
}

function obterUsuario() {
  try {
    const raw = localStorage.getItem(USER_KEY);
    return raw ? JSON.parse(raw) : null;
  } catch {
    return null;
  }
}

function salvarSessao(token, user) {
  localStorage.setItem(TOKEN_KEY, token);
  localStorage.setItem(USER_KEY, JSON.stringify(user));
}

function limparSessao() {
  localStorage.removeItem(TOKEN_KEY);
  localStorage.removeItem(USER_KEY);
}

function escaparHtml(texto) {
  return String(texto)
    .replaceAll("&", "&amp;")
    .replaceAll("<", "&lt;")
    .replaceAll(">", "&gt;")
    .replaceAll('"', "&quot;")
    .replaceAll("'", "&#39;");
}

async function apiRequest(path, options = {}) {
  const token = obterToken();
  const headers = {
    Accept: "application/json",
    ...(options.body ? { "Content-Type": "application/json" } : {}),
    ...(token ? { Authorization: `Bearer ${token}` } : {}),
    ...(options.headers || {}),
  };

  const response = await fetch(path, {
    ...options,
    headers,
    body: options.body ? JSON.stringify(options.body) : undefined,
  });

  if (response.status === 204) {
    return null;
  }

  const data = await response.json().catch(() => ({}));

  if (response.status === 401 && !options.skipAuthRedirect) {
    limparSessao();
    window.location.href = "/";
    throw new Error(data.error || "Sessão expirada. Faça login novamente.");
  }

  if (!response.ok) {
    throw new Error(data.error || "Erro ao processar a requisição.");
  }

  return data;
}

async function garantirAutenticado() {
  const token = obterToken();
  if (!token) {
    window.location.href = "/";
    return null;
  }

  try {
    const data = await apiRequest("/api/auth/me");
    salvarSessao(token, data.user);
    const badge = document.getElementById("usuario-logado");
    if (badge) {
      badge.textContent = `Operador: ${data.user.name}`;
    }
    return data.user;
  } catch {
    return null;
  }
}

function configurarLogout() {
  const linkSair = document.getElementById("link-sair");
  if (!linkSair) return;

  linkSair.addEventListener("click", (evento) => {
    evento.preventDefault();
    limparSessao();
    window.location.href = "/";
  });
}

// ----- Desenho do plano cartesiano em SVG (compatível com coordenadas positivas e negativas) -----
function desenharMapa(svgId, mapa, pernas) {
  const svg = document.getElementById(svgId);
  if (!svg) return;

  const tamanho = 300;
  const margem = 28;
  const pontos = mapa.pontos || [];
  const carga = mapa.carga || { x: 0, y: 0 };

  const xs = [Number(carga.x) || 0, ...pontos.map((p) => Number(p.x) || 0)];
  const ys = [Number(carga.y) || 0, ...pontos.map((p) => Number(p.y) || 0)];

  let minX = Math.min(0, ...xs);
  let maxX = Math.max(1, ...xs);
  let minY = Math.min(0, ...ys);
  let maxY = Math.max(1, ...ys);

  const amplitude = Math.max(maxX - minX, maxY - minY, 1);
  const escala = (tamanho - 2 * margem) / amplitude;

  function posX(x) {
    return margem + (x - minX) * escala;
  }

  function posY(y) {
    return tamanho - margem - (y - minY) * escala;
  }

  const eixoYPos = posX(0);
  const eixoXPos = posY(0);

  let desenho = "";

  // Eixos cartesianos (metros)
  desenho += `<line x1="${margem}" y1="${eixoXPos}" x2="${tamanho - 5}" y2="${eixoXPos}" stroke="#555" />`;
  desenho += `<line x1="${eixoYPos}" y1="${tamanho - margem}" x2="${eixoYPos}" y2="5" stroke="#555" />`;
  desenho += `<text x="${tamanho - 34}" y="${Math.min(eixoXPos + 14, tamanho - 4)}" font-size="11">x (m)</text>`;
  desenho += `<text x="${Math.max(eixoYPos - 24, 2)}" y="14" font-size="11">y (m)</text>`;

  // Pernas da rota (cada perna: carga -> pontos -> carga)
  const cores = ["#d81b60", "#1e88e5", "#fb8c00", "#6d4c41", "#00897b", "#8e24aa"];
  if (pernas && pernas.length > 0) {
    for (let p = 0; p < pernas.length; p++) {
      const cor = cores[p % cores.length];
      let anterior = carga;
      const sequencia = pernas[p].slice();
      sequencia.push(-1);

      for (let s = 0; s < sequencia.length; s++) {
        const destino = sequencia[s] >= 0 ? pontos[sequencia[s]] : carga;
        if (!destino) continue;
        desenho += `<line x1="${posX(anterior.x)}" y1="${posY(anterior.y)}" x2="${posX(destino.x)}" y2="${posY(destino.y)}" stroke="${cor}" stroke-width="2" />`;
        anterior = destino;
      }
    }
  }

  // Pontos de irrigação (círculos azuis numerados a partir de 1)
  for (let j = 0; j < pontos.length; j++) {
    const px = posX(pontos[j].x);
    const py = posY(pontos[j].y);
    desenho += `<circle cx="${px}" cy="${py}" r="5" fill="#0277bd" />`;
    if (pontos.length <= 60) {
      desenho += `<text x="${px + 7}" y="${py - 5}" font-size="11">${j + 1}</text>`;
    }
  }

  // Ponto de carregamento (quadrado vermelho)
  desenho += `<rect x="${posX(carga.x) - 6}" y="${posY(carga.y) - 6}" width="12" height="12" fill="#c62828" />`;

  svg.innerHTML = desenho;
}

// ===== Página de login / cadastro =====
async function iniciarLogin() {
  const secaoLogin = document.getElementById("form-login");
  const secaoCadastro = document.getElementById("form-cadastro");
  if (!secaoLogin || !secaoCadastro) return;

  if (obterToken()) {
    try {
      await apiRequest("/api/auth/me", { skipAuthRedirect: true });
      window.location.href = "/drones";
      return;
    } catch {
      limparSessao();
    }
  }

  const loginForm = document.getElementById("login-form");
  const cadastroForm = document.getElementById("cadastro-form");
  const erroLogin = document.getElementById("erro-login");
  const erroCadastro = document.getElementById("erro-cadastro");

  document.getElementById("mostrar-cadastro").addEventListener("click", () => {
    erroLogin.textContent = "";
    secaoLogin.style.display = "none";
    secaoCadastro.style.display = "block";
  });

  document.getElementById("mostrar-login").addEventListener("click", () => {
    erroCadastro.textContent = "";
    secaoCadastro.style.display = "none";
    secaoLogin.style.display = "block";
  });

  loginForm.addEventListener("submit", async (evento) => {
    evento.preventDefault();
    erroLogin.textContent = "";

    const submitBtn = loginForm.querySelector('button[type="submit"]');
    const name = document.getElementById("login-nome").value.trim();
    const password = document.getElementById("login-senha").value;

    if (submitBtn) submitBtn.disabled = true;
    try {
      const data = await apiRequest("/api/auth/login", {
        method: "POST",
        body: { name, password },
        skipAuthRedirect: true,
      });
      salvarSessao(data.token, data.user);
      window.location.href = "/drones";
    } catch (err) {
      erroLogin.textContent = err.message;
    } finally {
      if (submitBtn) submitBtn.disabled = false;
    }
  });

  cadastroForm.addEventListener("submit", async (evento) => {
    evento.preventDefault();
    erroCadastro.textContent = "";

    const submitBtn = cadastroForm.querySelector('button[type="submit"]');
    const name = document.getElementById("cad-nome").value.trim();
    const password = document.getElementById("cad-senha").value;
    const confirmar = document.getElementById("cad-confirmar").value;

    if (password !== confirmar) {
      erroCadastro.textContent = "As senhas não são iguais.";
      return;
    }

    if (submitBtn) submitBtn.disabled = true;
    try {
      const data = await apiRequest("/api/auth/register", {
        method: "POST",
        body: { name, password },
        skipAuthRedirect: true,
      });
      salvarSessao(data.token, data.user);
      window.location.href = "/drones";
    } catch (err) {
      erroCadastro.textContent = err.message;
    } finally {
      if (submitBtn) submitBtn.disabled = false;
    }
  });
}

// ===== Página de drones =====
async function iniciarDrones() {
  const corpo = document.getElementById("corpo-drones");
  if (!corpo) return;

  const user = await garantirAutenticado();
  if (!user) return;

  const form = document.getElementById("form-drone");
  const erro = document.getElementById("erro-drone");
  const sucesso = document.getElementById("sucesso-drone");
  const tituloForm = document.getElementById("titulo-form-drone");
  const btnCancelar = document.getElementById("cancelar-drone");

  let drones = [];
  let editandoId = null;

  function cancelarEdicao() {
    editandoId = null;
    form.reset();
    tituloForm.textContent = "Novo drone";
    btnCancelar.style.display = "none";
    erro.textContent = "";
  }

  function renderizarLista() {
    if (drones.length === 0) {
      corpo.innerHTML = '<tr><td colspan="5" class="vazio">Nenhum drone cadastrado ainda.</td></tr>';
      return;
    }

    corpo.innerHTML = drones
      .map(
        (d) => `
      <tr>
        <td>${escaparHtml(d.nome)}</td>
        <td>${d.consumo} mAh</td>
        <td>${d.velocidade} m/s</td>
        <td>${d.bateria} mAh</td>
        <td>
          <button type="button" data-editar="${d.id}">Editar</button>
          <button type="button" class="perigo" data-remover="${d.id}">Remover</button>
        </td>
      </tr>
    `
      )
      .join("");
  }

  async function carregarDrones() {
    try {
      const data = await apiRequest("/api/drones");
      drones = data.drones || [];
      renderizarLista();
    } catch (err) {
      erro.textContent = err.message;
    }
  }

  corpo.addEventListener("click", async (evento) => {
    const editarId = evento.target.dataset.editar;
    const removerId = evento.target.dataset.remover;

    if (editarId) {
      const drone = drones.find((d) => String(d.id) === editarId);
      if (!drone) return;
      document.getElementById("drone-nome").value = drone.nome;
      document.getElementById("drone-consumo").value = drone.consumo;
      document.getElementById("drone-velocidade").value = drone.velocidade;
      document.getElementById("drone-bateria").value = drone.bateria;
      tituloForm.textContent = "Editar drone";
      btnCancelar.style.display = "inline-block";
      editandoId = drone.id;
      erro.textContent = "";
      sucesso.textContent = "";
    }

    if (removerId) {
      if (!window.confirm("Remover este drone? Missões associadas também serão removidas.")) {
        return;
      }
      try {
        await apiRequest(`/api/drones/${removerId}`, { method: "DELETE" });
        if (String(editandoId) === removerId) cancelarEdicao();
        sucesso.textContent = "Drone removido com sucesso.";
        await carregarDrones();
      } catch (err) {
        erro.textContent = err.message;
      }
    }
  });

  btnCancelar.addEventListener("click", cancelarEdicao);

  form.addEventListener("submit", async (evento) => {
    evento.preventDefault();
    erro.textContent = "";
    sucesso.textContent = "";

    const payload = {
      nome: document.getElementById("drone-nome").value.trim(),
      consumo: Number(document.getElementById("drone-consumo").value),
      velocidade: Number(document.getElementById("drone-velocidade").value),
      bateria: Number(document.getElementById("drone-bateria").value),
    };

    if (payload.consumo <= 0 || payload.velocidade <= 0 || payload.bateria <= 0) {
      erro.textContent = "Consumo, velocidade e bateria devem ser maiores que zero.";
      return;
    }

    try {
      if (editandoId === null) {
        await apiRequest("/api/drones", { method: "POST", body: payload });
        sucesso.textContent = "Drone cadastrado com sucesso.";
      } else {
        await apiRequest(`/api/drones/${editandoId}`, { method: "PUT", body: payload });
        sucesso.textContent =
          "Drone atualizado. Missões associadas foram desativadas e serão recalculadas na próxima solicitação.";
      }
      cancelarEdicao();
      await carregarDrones();
    } catch (err) {
      erro.textContent = err.message;
    }
  });

  await carregarDrones();
}

// ===== Página de mapas =====
async function iniciarMapas() {
  const corpo = document.getElementById("corpo-mapas");
  if (!corpo) return;

  const user = await garantirAutenticado();
  if (!user) return;

  const form = document.getElementById("form-mapa");
  const erro = document.getElementById("erro-mapa");
  const sucesso = document.getElementById("sucesso-mapa");
  const tituloForm = document.getElementById("titulo-form-mapa");
  const btnCancelar = document.getElementById("cancelar-mapa");
  const listaPontos = document.getElementById("lista-pontos");

  let mapas = [];
  let editandoId = null;
  let pontosAtuais = [];

  function obterCargaAtual() {
    return {
      x: Number(document.getElementById("mapa-carga-x").value) || 0,
      y: Number(document.getElementById("mapa-carga-y").value) || 0,
    };
  }

  function renderizarPontos() {
    listaPontos.innerHTML = pontosAtuais
      .map(
        (p, idx) => `
      <li>
        Ponto ${idx + 1}: (${p.x} m, ${p.y} m)
        <button type="button" class="perigo" data-remover-ponto="${idx}">Remover</button>
      </li>
    `
      )
      .join("");

    desenharMapa("grafico-mapa", { carga: obterCargaAtual(), pontos: pontosAtuais });
  }

  function cancelarEdicao() {
    editandoId = null;
    pontosAtuais = [];
    form.reset();
    document.getElementById("mapa-carga-x").value = "0";
    document.getElementById("mapa-carga-y").value = "0";
    tituloForm.textContent = "Novo mapa";
    btnCancelar.style.display = "none";
    erro.textContent = "";
    renderizarPontos();
  }

  function renderizarLista() {
    if (mapas.length === 0) {
      corpo.innerHTML = '<tr><td colspan="4" class="vazio">Nenhum mapa cadastrado ainda.</td></tr>';
      return;
    }

    corpo.innerHTML = mapas
      .map(
        (m) => `
      <tr>
        <td>${escaparHtml(m.nome)}</td>
        <td>(${m.carga.x} m, ${m.carga.y} m)</td>
        <td>${m.pontos.length}</td>
        <td>
          <button type="button" data-editar-mapa="${m.id}">Editar</button>
          <button type="button" class="perigo" data-remover-mapa="${m.id}">Remover</button>
        </td>
      </tr>
    `
      )
      .join("");
  }

  async function carregarMapas() {
    try {
      const data = await apiRequest("/api/maps");
      mapas = data.maps || [];
      renderizarLista();
    } catch (err) {
      erro.textContent = err.message;
    }
  }

  function coordenadaExiste(x, y) {
    const carga = obterCargaAtual();
    if (x === carga.x && y === carga.y) return true;
    return pontosAtuais.some((p) => p.x === x && p.y === y);
  }

  const botaoPonto = document.getElementById("botao-ponto");
  const inputPontoX = document.getElementById("ponto-x");
  const inputPontoY = document.getElementById("ponto-y");

  function adicionarPontoAtual() {
    const rawX = inputPontoX.value.trim();
    const rawY = inputPontoY.value.trim();

    if (rawX === "" || rawY === "") {
      erro.textContent = "Informe x e y do ponto.";
      return;
    }

    const x = Number(rawX);
    const y = Number(rawY);

    if (!Number.isFinite(x) || !Number.isFinite(y)) {
      erro.textContent = "Informe coordenadas numéricas válidas.";
      return;
    }

    if (pontosAtuais.length >= 1000) {
      erro.textContent = "Um mapa pode ter no máximo 1000 pontos.";
      return;
    }

    if (coordenadaExiste(x, y)) {
      erro.textContent = "Essa coordenada já existe neste mapa.";
      return;
    }

    erro.textContent = "";
    pontosAtuais.push({ x, y });
    inputPontoX.value = "";
    inputPontoY.value = "";
    inputPontoX.focus();
    renderizarPontos();
  }

  botaoPonto.addEventListener("click", adicionarPontoAtual);

  [inputPontoX, inputPontoY].forEach((campo) => {
    campo.addEventListener("keydown", (evento) => {
      if (evento.key === "Enter") {
        evento.preventDefault();
        adicionarPontoAtual();
      }
    });
  });

  listaPontos.addEventListener("click", (evento) => {
    const idx = evento.target.dataset.removerPonto;
    if (idx === undefined) return;
    pontosAtuais.splice(Number(idx), 1);
    renderizarPontos();
  });

  document.getElementById("mapa-carga-x").addEventListener("input", renderizarPontos);
  document.getElementById("mapa-carga-y").addEventListener("input", renderizarPontos);

  corpo.addEventListener("click", async (evento) => {
    const editarId = evento.target.dataset.editarMapa;
    const removerId = evento.target.dataset.removerMapa;

    if (editarId) {
      const mapa = mapas.find((m) => String(m.id) === editarId);
      if (!mapa) return;
      document.getElementById("mapa-nome").value = mapa.nome;
      document.getElementById("mapa-carga-x").value = mapa.carga.x;
      document.getElementById("mapa-carga-y").value = mapa.carga.y;
      pontosAtuais = mapa.pontos.map((p) => ({ x: p.x, y: p.y }));
      tituloForm.textContent = "Editar mapa";
      btnCancelar.style.display = "inline-block";
      editandoId = mapa.id;
      erro.textContent = "";
      sucesso.textContent = "";
      renderizarPontos();
    }

    if (removerId) {
      if (!window.confirm("Remover este mapa? Missões associadas também serão removidas.")) {
        return;
      }
      try {
        await apiRequest(`/api/maps/${removerId}`, { method: "DELETE" });
        if (String(editandoId) === removerId) cancelarEdicao();
        sucesso.textContent = "Mapa removido com sucesso.";
        await carregarMapas();
      } catch (err) {
        erro.textContent = err.message;
      }
    }
  });

  btnCancelar.addEventListener("click", cancelarEdicao);

  form.addEventListener("submit", async (evento) => {
    evento.preventDefault();
    erro.textContent = "";
    sucesso.textContent = "";

    if (pontosAtuais.length < 1) {
      erro.textContent = "Adicione pelo menos 1 ponto de irrigação.";
      return;
    }

    const carga = obterCargaAtual();
    if (pontosAtuais.some((p) => p.x === carga.x && p.y === carga.y)) {
      erro.textContent = "Nenhum ponto de irrigação pode coincidir com o ponto de carregamento.";
      return;
    }

    const submitBtn = form.querySelector('button[type="submit"]');
    const payload = {
      nome: document.getElementById("mapa-nome").value.trim(),
      carga,
      pontos: pontosAtuais,
    };

    if (submitBtn) submitBtn.disabled = true;
    try {
      if (editandoId === null) {
        await apiRequest("/api/maps", { method: "POST", body: payload });
        sucesso.textContent = "Mapa cadastrado com sucesso.";
      } else {
        await apiRequest(`/api/maps/${editandoId}`, { method: "PUT", body: payload });
        sucesso.textContent =
          "Mapa atualizado. Missões associadas foram desativadas e serão recalculadas na próxima solicitação.";
      }
      cancelarEdicao();
      await carregarMapas();
    } catch (err) {
      erro.textContent = err.message;
    } finally {
      if (submitBtn) submitBtn.disabled = false;
    }
  });

  renderizarPontos();
  await carregarMapas();
}

// ===== Página de missões =====
async function iniciarMissoes() {
  const corpo = document.getElementById("corpo-missoes");
  if (!corpo) return;

  const user = await garantirAutenticado();
  if (!user) return;

  const selectDrone = document.getElementById("select-drone");
  const selectMapa = document.getElementById("select-mapa");
  const form = document.getElementById("form-missao");
  const btnCalcular = document.getElementById("btn-calcular-missao");
  const erro = document.getElementById("erro-missao");
  const aviso = document.getElementById("aviso-missao");

  function renderizarMissoes(missoes) {
    if (missoes.length === 0) {
      corpo.innerHTML =
        '<tr><td colspan="7" class="vazio">Nenhuma missão ativa calculada ainda. Selecione um drone e um mapa abaixo.</td></tr>';
      return;
    }

    corpo.innerHTML = missoes
      .map(
        (ms) => `
      <tr>
        <td>${escaparHtml(ms.drone_nome)}</td>
        <td>${escaparHtml(ms.mapa_nome)}</td>
        <td>${ms.total_pernas}</td>
        <td>${ms.consumo_total} mAh</td>
        <td>${ms.distancia_total} m</td>
        <td>${ms.tempo_total} s</td>
        <td><a class="botao" href="/missoes/${ms.id}">Ver detalhe</a></td>
      </tr>
    `
      )
      .join("");
  }

  async function carregarDados() {
    try {
      const [dronesRes, mapsRes, missionsRes] = await Promise.all([
        apiRequest("/api/drones"),
        apiRequest("/api/maps"),
        apiRequest("/api/missions"),
      ]);

      const drones = dronesRes.drones || [];
      const mapas = mapsRes.maps || [];
      const missoes = missionsRes.missions || [];

      selectDrone.innerHTML =
        drones.length > 0
          ? drones.map((d) => `<option value="${d.id}">${escaparHtml(d.nome)}</option>`).join("")
          : '<option value="">Cadastre um drone primeiro</option>';

      selectMapa.innerHTML =
        mapas.length > 0
          ? mapas.map((m) => `<option value="${m.id}">${escaparHtml(m.nome)}</option>`).join("")
          : '<option value="">Cadastre um mapa primeiro</option>';

      btnCalcular.disabled = drones.length === 0 || mapas.length === 0;
      renderizarMissoes(missoes);
    } catch (err) {
      erro.textContent = err.message;
    }
  }

  form.addEventListener("submit", async (evento) => {
    evento.preventDefault();
    erro.textContent = "";
    aviso.textContent = "";

    const droneId = selectDrone.value;
    const mapId = selectMapa.value;
    if (!droneId || !mapId) {
      erro.textContent = "Cadastre ao menos um drone e um mapa para calcular a rota.";
      return;
    }

    btnCalcular.disabled = true;
    try {
      const data = await apiRequest("/api/missions", {
        method: "POST",
        body: { drone_id: Number(droneId), map_id: Number(mapId) },
      });

      const ms = data.mission;
      let rotulo = "Rota calculada com sucesso.";
      if (data.status === "reused") {
        rotulo = "Este par já foi calculado — resultado reaproveitado.";
      } else if (data.status === "recalculated") {
        rotulo = "Missão recalculada e reativada após edição do drone ou do mapa.";
      }

      aviso.innerHTML = `${rotulo} <a href="/missoes/${ms.id}">Abrir detalhe da missão</a>.`;
      await carregarDados();
    } catch (err) {
      erro.textContent = err.message;
    } finally {
      btnCalcular.disabled = false;
    }
  });

  await carregarDados();
}

// ===== Página de detalhe da missão =====
async function iniciarDetalhe() {
  const area = document.getElementById("resumo-missao");
  if (!area) return;

  const user = await garantirAutenticado();
  if (!user) return;

  const missionId = area.dataset.missionId;
  const erro = document.getElementById("erro-detalhe");
  const listaPernas = document.getElementById("lista-pernas");

  try {
    const data = await apiRequest(`/api/missions/${missionId}`);
    const missao = data.mission;

    area.innerHTML = `
      <p>Drone: <strong>${escaparHtml(missao.drone.nome)}</strong>
        (Consumo/irrigação: ${missao.drone.consumo} mAh, Velocidade: ${missao.drone.velocidade} m/s, Bateria: ${missao.drone.bateria} mAh)</p>
      <p>Mapa: <strong>${escaparHtml(missao.mapa.nome)}</strong>
        (Carga: (${missao.mapa.carga.x} m, ${missao.mapa.carga.y} m), ${missao.mapa.pontos.length} pontos)</p>
      <p>Consumo energético total: <strong>${missao.consumo_total} mAh</strong> |
        Distância total: <strong>${missao.distancia_total} m</strong> |
        Tempo estimado: <strong>${missao.tempo_total} s</strong></p>
    `;

    listaPernas.innerHTML = missao.pernas_detalhes
      .map((perna) => {
        const trajeto = ["Carga", ...perna.pontos.map((idx) => `Ponto ${idx + 1}`), "Carga"].join(
          " → "
        );
        return `
          <li>
            <strong>Perna ${perna.ordem}:</strong> ${trajeto}
            <span class="perna-meta">Consumo: ${perna.consumo} mAh / ${missao.drone.bateria} mAh | Distância: ${perna.distancia} m | Tempo: ${perna.tempo} s</span>
          </li>
        `;
      })
      .join("");

    desenharMapa("grafico-missao", missao.mapa, missao.pernas);
  } catch (err) {
    area.textContent = "";
    erro.textContent = err.message;
  }
}

document.addEventListener("DOMContentLoaded", () => {
  configurarLogout();
  iniciarLogin();
  iniciarDrones();
  iniciarMapas();
  iniciarMissoes();
  iniciarDetalhe();
});
