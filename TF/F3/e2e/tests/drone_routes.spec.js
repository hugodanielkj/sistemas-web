const { test, expect } = require("@playwright/test");

function uniqueUsername(prefix) {
  return `${prefix}_${Date.now()}_${Math.floor(Math.random() * 10000)}`;
}

test.describe("Drone Routes — Fluxos End-to-End (F3)", () => {
  test("bloqueia rota protegida sem autenticação e valida erros de login/cadastro", async ({
    page,
  }) => {
    await page.goto("/drones");
    await expect(page).toHaveURL(/\/$/);
    await expect(page.locator("#form-login")).toBeVisible();

    await page.fill("#login-nome", "usuario_inexistente_e2e");
    await page.fill("#login-senha", "senhaerrada");
    await page.click('#login-form button[type="submit"]');
    await expect(page.locator("#erro-login")).toContainText("inválidos");

    await page.click("#mostrar-cadastro");
    await expect(page.locator("#form-cadastro")).toBeVisible();

    await page.fill("#cad-nome", "teste_senhas");
    await page.fill("#cad-senha", "123456");
    await page.fill("#cad-confirmar", "654321");
    await page.click('#cadastro-form button[type="submit"]');
    await expect(page.locator("#erro-cadastro")).toContainText("não são iguais");
  });

  test("executa jornada completa: cadastro, drones, mapas com SVG, missão multi-perna, reuso, recálculo e persistência", async ({
    page,
  }) => {
    const username = uniqueUsername("operador_e2e");

    // 1. Cadastro pela interface
    await page.goto("/");
    await page.click("#mostrar-cadastro");
    await page.fill("#cad-nome", username);
    await page.fill("#cad-senha", "senha123");
    await page.fill("#cad-confirmar", "senha123");
    await page.click('#cadastro-form button[type="submit"]');

    await expect(page).toHaveURL(/\/drones$/);
    await expect(page.locator("#usuario-logado")).toContainText(`Operador: ${username}`);
    await expect(page.locator("#corpo-drones")).toContainText("Nenhum drone cadastrado");

    // 2. Cadastro de drone com unidades (mAh e m/s)
    await page.fill("#drone-nome", "Drone E2E");
    await page.fill("#drone-consumo", "5");
    await page.fill("#drone-velocidade", "10");
    await page.fill("#drone-bateria", "80");
    await page.click('#form-drone button[type="submit"]');

    await expect(page.locator("#sucesso-drone")).toContainText("cadastrado com sucesso");
    await expect(page.locator("#corpo-drones")).toContainText("Drone E2E");
    await expect(page.locator("#corpo-drones")).toContainText("5 mAh");
    await expect(page.locator("#corpo-drones")).toContainText("10 m/s");
    await expect(page.locator("#corpo-drones")).toContainText("80 mAh");

    // 3. Cadastro de mapa com pontos (incluindo atalho Enter) e bloqueio de duplicata
    await page.click('nav a[href="/mapas"]');
    await expect(page).toHaveURL(/\/mapas$/);

    await page.fill("#mapa-nome", "Fazenda E2E");
    await page.fill("#mapa-carga-x", "0");
    await page.fill("#mapa-carga-y", "0");

    // Tenta duplicar ponto de carregamento
    await page.fill("#ponto-x", "0");
    await page.fill("#ponto-y", "0");
    await page.click("#botao-ponto");
    await expect(page.locator("#erro-mapa")).toContainText("já existe");

    // Adiciona 4 pontos (testando clique e tecla Enter)
    const pontos = [
      ["10", "20"],
      ["30", "15"],
      ["40", "40"],
      ["15", "45"],
    ];

    for (let i = 0; i < pontos.length; i++) {
      await page.fill("#ponto-x", pontos[i][0]);
      await page.fill("#ponto-y", pontos[i][1]);
      if (i % 2 === 0) {
        await page.click("#botao-ponto");
      } else {
        await page.press("#ponto-y", "Enter");
      }
    }

    await expect(page.locator("#lista-pontos li")).toHaveCount(4);
    await expect(page.locator("#grafico-mapa rect")).toHaveCount(1);
    await expect(page.locator("#grafico-mapa circle")).toHaveCount(4);

    await page.click('#form-mapa button[type="submit"]');
    await expect(page.locator("#sucesso-mapa")).toContainText("Mapa cadastrado com sucesso");
    await expect(page.locator("#corpo-mapas")).toContainText("Fazenda E2E");

    // 4. Cálculo de missão multi-perna e visualização de detalhe
    await page.click('nav a[href="/missoes"]');
    await expect(page).toHaveURL(/\/missoes$/);

    await page.click("#btn-calcular-missao");
    await expect(page.locator("#aviso-missao")).toContainText("Rota calculada com sucesso");
    await expect(page.locator("#corpo-missoes")).toContainText("Drone E2E");
    await expect(page.locator("#corpo-missoes")).toContainText("Fazenda E2E");
    await expect(page.locator("#corpo-missoes")).toContainText("mAh");

    // Reaproveitamento ao solicitar novamente o mesmo par
    await page.click("#btn-calcular-missao");
    await expect(page.locator("#aviso-missao")).toContainText("resultado reaproveitado");

    // Abre detalhe da missão e verifica múltiplas pernas + SVG
    await page.click("#aviso-missao a");
    await expect(page).toHaveURL(/\/missoes\/\d+$/);
    await expect(page.locator("#resumo-missao")).toContainText("Drone E2E");
    await expect(page.locator("#resumo-missao")).toContainText("Fazenda E2E");
    await expect(page.locator("#resumo-missao")).toContainText("mAh");
    await expect(page.locator("#resumo-missao")).toContainText("m");
    await expect(page.locator("#resumo-missao")).toContainText("s");

    const legCount = await page.locator("#lista-pernas li").count();
    expect(legCount).toBeGreaterThanOrEqual(2);
    const svgLineCount = await page.locator("#grafico-missao line").count();
    expect(svgLineCount).toBeGreaterThanOrEqual(6);

    // 5. Editar drone desativa a missão e próxima solicitação recalcula
    await page.click('nav a[href="/drones"]');
    await expect(page).toHaveURL(/\/drones$/);
    await page.click('#corpo-drones button[data-editar]');
    await page.fill("#drone-bateria", "200");
    await page.click('#form-drone button[type="submit"]');
    await expect(page.locator("#sucesso-drone")).toContainText("Missões associadas foram desativadas");

    await page.click('nav a[href="/missoes"]');
    await expect(page.locator("#corpo-missoes")).toContainText("Nenhuma missão ativa");

    await page.click("#btn-calcular-missao");
    await expect(page.locator("#aviso-missao")).toContainText("Missão recalculada e reativada");

    // 6. Logout e login novamente confirmando persistência no PostgreSQL
    await page.click("#link-sair");
    await expect(page).toHaveURL(/\/$/);

    await page.fill("#login-nome", username);
    await page.fill("#login-senha", "senha123");
    await page.click('#login-form button[type="submit"]');

    await expect(page).toHaveURL(/\/drones$/);
    await expect(page.locator("#corpo-drones")).toContainText("Drone E2E");
    await expect(page.locator("#corpo-drones")).toContainText("200 mAh");
  });

  test("exibe erro claro na interface quando a rota excede a bateria do drone", async ({ page }) => {
    const username = uniqueUsername("inviavel_e2e");

    await page.goto("/");
    await page.click("#mostrar-cadastro");
    await page.fill("#cad-nome", username);
    await page.fill("#cad-senha", "senha123");
    await page.fill("#cad-confirmar", "senha123");
    await page.click('#cadastro-form button[type="submit"]');
    await expect(page).toHaveURL(/\/drones$/);

    await page.fill("#drone-nome", "Mini Drone");
    await page.fill("#drone-consumo", "5");
    await page.fill("#drone-velocidade", "10");
    await page.fill("#drone-bateria", "15");
    await page.click('#form-drone button[type="submit"]');
    await expect(page.locator("#corpo-drones")).toContainText("Mini Drone");

    await page.click('nav a[href="/mapas"]');
    await page.fill("#mapa-nome", "Área Distante");
    await page.fill("#ponto-x", "100");
    await page.fill("#ponto-y", "100");
    await page.click("#botao-ponto");
    await page.click('#form-mapa button[type="submit"]');
    await expect(page.locator("#corpo-mapas")).toContainText("Área Distante");

    await page.click('nav a[href="/missoes"]');
    await page.click("#btn-calcular-missao");
    await expect(page.locator("#erro-missao")).toContainText("Rota inviável");
    await expect(page.locator("#erro-missao")).toContainText("mAh");
  });
});
