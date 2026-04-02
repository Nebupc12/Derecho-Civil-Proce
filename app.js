const data = window.STUDY_DATA;
const sectionsMap = window.STUDY_SECTIONS || {};

const areaConfig = {
  civil: {
    topics: data.syllabus.Civil,
    baseDocs: ["acto-juridico", "bienes"],
  },
  procesal: {
    topics: data.syllabus.Procesal,
    baseDocs: ["procesal-organico", "reglas-comunes", "juicio-ordinario"],
  },
};

const dedicatedPages = {
  "acto-juridico": "./acto-juridico.html",
  bienes: "./bienes.html",
  "procesal-organico": "./procesal-organico.html",
  "reglas-comunes": "./reglas-comunes.html",
  "juicio-ordinario": "./juicio-ordinario.html",
};

const docOutlines = {
  "acto-juridico": [
    "Introducción al acto jurídico.",
    "Concepto y clasificación de los actos jurídicos.",
    "Elementos del contrato.",
    "Requisitos del acto jurídico.",
    "Voluntad exenta de vicios.",
    "Capacidad, objeto, objeto ilícito y causa.",
    "Ineficacia de los actos jurídicos.",
    "Modalidades y clasificación de los contratos.",
  ],
  bienes: [
    "Cosas, bienes y sus diferencias.",
    "Clasificación de los bienes.",
    "Dominio o propiedad.",
    "Modos de adquirir la propiedad.",
    "Tradición.",
    "Prescripción adquisitiva.",
    "Posesión y teoría de la posesión inscrita.",
    "Acción reivindicatoria y acciones protectoras del dominio.",
  ],
  "procesal-organico": [
    "Generalidades del derecho procesal orgánico.",
    "Métodos de solución de conflictos.",
    "Jurisdicción.",
    "Árbitros.",
    "Competencia.",
    "Bases introductorias del sistema procesal.",
  ],
  "reglas-comunes": [
    "Normas comunes a todo procedimiento.",
    "Partes y terceros.",
    "Comparecencia en juicio.",
    "Plazos.",
    "Actuaciones judiciales.",
    "Notificaciones.",
    "Incidentes.",
    "Medidas cautelares, prejudiciales y precautorias.",
  ],
  "juicio-ordinario": [
    "Generalidades del juicio ordinario civil.",
    "Estructura del juicio ordinario.",
    "Retiro, modificación y desistimiento.",
    "Emplazamiento.",
    "Defensa del demandado.",
    "Medios de prueba en particular.",
    "Procedimientos posteriores a la prueba.",
  ],
};

function byId(id) {
  return document.getElementById(id);
}

function escapeHtml(value) {
  return String(value)
    .replaceAll("&", "&amp;")
    .replaceAll("<", "&lt;")
    .replaceAll(">", "&gt;")
    .replaceAll('"', "&quot;");
}

function getDoc(id) {
  return data.documents.find((doc) => doc.id === id);
}

function getDedicatedPage(docId) {
  return dedicatedPages[docId] || null;
}

function getSections(docId) {
  return sectionsMap[docId] || [];
}

function getOutline(doc) {
  return docOutlines[doc.id] || doc.tags || [];
}

function buildBaseDocCard(doc) {
  const outline = getOutline(doc);
  const sections = getSections(doc.id);
  const dedicatedPage = getDedicatedPage(doc.id);
  const action = dedicatedPage
    ? `<a class="base-doc-link" href="${dedicatedPage}">Ver apunte completo</a>`
    : `<span class="base-doc-pending">Página en preparación</span>`;
  const listItems = sections.length && dedicatedPage
    ? sections.map((section) => `
        <li>
          <a class="base-doc-section-link" href="${dedicatedPage}#section-${doc.id}-${section.id}">
            <span>${escapeHtml(section.title)}</span>
            <strong>pp. ${section.start}-${section.end}</strong>
          </a>
        </li>
      `).join("")
    : outline.map((item) => `<li>${escapeHtml(item)}</li>`).join("");

  return `
    <article class="base-doc-card">
      <div class="base-doc-head">
        <p class="base-doc-kicker">Apunte base</p>
        <h3>${escapeHtml(doc.title)}</h3>
      </div>
      <div class="base-doc-body">
        <p class="base-doc-label">Temario del PDF</p>
        <ul class="base-doc-list">
          ${listItems}
        </ul>
      </div>
      <div class="base-doc-footer">
        ${action}
      </div>
    </article>
  `;
}

function buildBaseDocSection(ids) {
  const docs = ids.map(getDoc).filter(Boolean);
  return `
    <section class="area-block">
      <div class="area-block-head">
        <h3>Apuntes base</h3>
      </div>
      <div class="base-doc-grid">
        ${docs.map(buildBaseDocCard).join("")}
      </div>
    </section>
  `;
}

function renderArea(areaKey) {
  const config = areaConfig[areaKey];
  const container = byId(`${areaKey}-layout`);

  container.innerHTML = `
    <section class="area-grid area-grid-single">
      <article class="syllabus-card">
        <h3>Temario</h3>
        <ul>${config.topics.map((item) => `<li>${escapeHtml(item)}</li>`).join("")}</ul>
      </article>
    </section>
    ${buildBaseDocSection(config.baseDocs)}
  `;
}

function setActiveTab(areaKey) {
  document.querySelectorAll(".tab-button").forEach((button) => {
    const isActive = button.dataset.tab === areaKey;
    button.classList.toggle("is-active", isActive);
    button.setAttribute("aria-selected", isActive ? "true" : "false");
  });

  document.querySelectorAll(".tab-panel").forEach((panel) => {
    panel.classList.toggle("is-active", panel.id === `panel-${areaKey}`);
  });
}

function bindTabs() {
  document.querySelectorAll(".tab-button").forEach((button) => {
    button.addEventListener("click", () => {
      setActiveTab(button.dataset.tab);
    });
  });
}

function boot() {
  renderArea("civil");
  renderArea("procesal");
  bindTabs();
  setActiveTab("civil");
}

boot();
