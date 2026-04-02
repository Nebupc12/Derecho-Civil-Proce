const docId = document.body.dataset.docId;
const data = window.STUDY_DATA;
const sectionsMap = window.STUDY_SECTIONS || {};
const visualRenderConfig = {
  "acto-juridico": {
    mode: "images",
    pageCount: 64,
    basePath: "./assets/acto-juridico/pages/page-",
    extension: "jpg",
    pad: 2,
    width: 612,
    height: 792,
  },
  bienes: {
    mode: "images",
    pageCount: 75,
    basePath: "./assets/bienes/pages/page-",
    extension: "jpg",
    pad: 2,
    width: 612,
    height: 792,
  },
  "procesal-organico": {
    mode: "images",
    pageCount: 48,
    basePath: "./assets/procesal-organico/pages/page-",
    extension: "jpg",
    pad: 2,
    width: 612,
    height: 792,
  },
  "reglas-comunes": {
    mode: "images",
    pageCount: 93,
    basePath: "./assets/reglas-comunes/pages/page-",
    extension: "jpg",
    pad: 2,
    width: 612,
    height: 792,
  },
  "juicio-ordinario": {
    mode: "images",
    pageCount: 80,
    basePath: "./assets/juicio-ordinario/pages/page-",
    extension: "jpg",
    pad: 2,
    width: 596,
    height: 842,
  },
};
const sectionPalette = [
  { bg: "#faf7f6", border: "#cbcac7", badge: "#e3ded7", ink: "#285570" },
  { bg: "rgba(40, 85, 112, 0.06)", border: "rgba(40, 85, 112, 0.18)", badge: "rgba(40, 85, 112, 0.12)", ink: "#285570" },
  { bg: "#f2ede9", border: "#d4d0ca", badge: "#e5e0d9", ink: "#333333" },
  { bg: "rgba(40, 85, 112, 0.09)", border: "rgba(40, 85, 112, 0.22)", badge: "rgba(40, 85, 112, 0.15)", ink: "#285570" },
  { bg: "#ece7e2", border: "#cbcac7", badge: "#ddd8d1", ink: "#333333" },
  { bg: "rgba(40, 85, 112, 0.12)", border: "rgba(40, 85, 112, 0.26)", badge: "rgba(40, 85, 112, 0.18)", ink: "#285570" },
];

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

function renderNotFound() {
  byId("app").innerHTML = `
    <main class="not-found">
      <div class="wrap">
        <div class="content-block">
          <p class="eyebrow">Documento no encontrado</p>
          <h2>No fue posible cargar esta página.</h2>
          <p>Revisa que el identificador del documento exista dentro del dataset actual.</p>
        </div>
      </div>
    </main>
  `;
}

function getVisualSource(docIdValue) {
  return visualRenderConfig[docIdValue] || null;
}

function getSections(docIdValue) {
  return sectionsMap[docIdValue] || [];
}

function getSectionForPage(docIdValue, pageNumber) {
  return getSections(docIdValue).find((section) => pageNumber >= section.start && pageNumber <= section.end) || null;
}

function getSectionColors(sectionIndex) {
  return sectionPalette[sectionIndex % sectionPalette.length];
}

function buildToc(docIdValue) {
  const sections = getSections(docIdValue);
  if (!sections.length) {
    return "";
  }

  return `
    <section class="content-block toc-block">
      <h2>Temario</h2>
      <div class="toc-list">
        ${sections.map((section, index) => {
          const colors = getSectionColors(index);
          return `
            <a
              class="toc-link"
              href="#section-${docIdValue}-${section.id}"
              style="--toc-bg:${colors.bg}; --toc-border:${colors.border}; --toc-badge:${colors.badge}; --toc-ink:${colors.ink};"
            >
              <span>${escapeHtml(section.title)}</span>
              <strong>pp. ${section.start}-${section.end}</strong>
            </a>
          `;
        }).join("")}
      </div>
    </section>
  `;
}

function buildImagePages(config, title, docIdValue) {
  return Array.from({ length: config.pageCount }, (_, index) => {
    const pageNumber = index + 1;
    const fileNumber = String(pageNumber).padStart(config.pad, "0");
    const src = `${config.basePath}${fileNumber}.${config.extension}`;
    const section = getSectionForPage(docIdValue, pageNumber);
    const sectionIndex = section ? getSections(docIdValue).findIndex((item) => item.id === section.id) : -1;
    const colors = section ? getSectionColors(sectionIndex) : null;
    const anchorId = section && pageNumber === section.start ? `section-${docIdValue}-${section.id}` : `page-${docIdValue}-${pageNumber}`;
    const style = colors
      ? `style="--section-bg:${colors.bg}; --section-border:${colors.border}; --section-badge:${colors.badge}; --section-ink:${colors.ink};"`
      : "";
    const sectionBadge = section
      ? `<div class="section-badge">${escapeHtml(section.title)}</div>`
      : "";

    return `
      <figure id="${anchorId}" class="pdf-page-card" ${style}>
        <div class="page-topline">
          <div class="page-label">Página ${pageNumber}</div>
          ${sectionBadge}
        </div>
        <img
          class="page-image"
          src="${src}"
          alt="${escapeHtml(title)} · página ${pageNumber}"
          width="${config.width}"
          height="${config.height}"
          loading="eager"
          decoding="async"
        />
      </figure>
    `;
  }).join("");
}

function renderDocument(doc) {
  const visualSource = getVisualSource(doc.id);
  const pageBlocks = visualSource
    ? buildImagePages(visualSource, doc.title, doc.id)
    : `<div class="page-block"><pre class="article-text">${escapeHtml(doc.text)}</pre></div>`;
  const toc = buildToc(doc.id);
  const hasToc = Boolean(toc);
  const gridClass = hasToc ? "content-grid has-sidebar" : "content-grid";

  byId("app").innerHTML = `
    <header class="page-hero">
      <div class="wrap">
        <div class="hero-card">
          <h1>${escapeHtml(doc.title)}</h1>
        </div>
      </div>
    </header>

    <main class="main-content">
      <div class="wrap ${gridClass}">
        ${hasToc ? `<aside class="content-sidebar">${toc}</aside>` : ""}
        <section class="content-block content-block-pdf content-main">
          <div class="article-pages">
            ${pageBlocks}
          </div>
        </section>
      </div>
    </main>
  `;
}

function boot() {
  const doc = data.documents.find((item) => item.id === docId);
  if (!doc) {
    renderNotFound();
    return;
  }

  renderDocument(doc);
}

boot();
