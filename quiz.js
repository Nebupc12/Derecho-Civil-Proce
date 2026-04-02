const rawQuizData = window.QUIZ_DATA || {};
const rawSectionsMap = window.STUDY_SECTIONS || {};

const pageMap = {
  "acto-juridico": "./acto-juridico.html",
  bienes: "./bienes.html",
  "procesal-organico": "./procesal-organico.html",
  "reglas-comunes": "./reglas-comunes.html",
  "juicio-ordinario": "./juicio-ordinario.html",
};

const docLabels = {
  "acto-juridico": "Acto juridico",
  bienes: "Bienes",
  "procesal-organico": "Procesal organico",
  "reglas-comunes": "Reglas comunes",
  "juicio-ordinario": "Juicio ordinario",
};

const areaLabels = {
  civil: "Civil",
  procesal: "Procesal",
  conjunto: "Conjunto",
};
const questionPayloads = new Map();

const cp1252ReverseMap = {
  8364: 128,
  8218: 130,
  402: 131,
  8222: 132,
  8230: 133,
  8224: 134,
  8225: 135,
  710: 136,
  8240: 137,
  352: 138,
  8249: 139,
  338: 140,
  381: 142,
  8216: 145,
  8217: 146,
  8220: 147,
  8221: 148,
  8226: 149,
  8211: 150,
  8212: 151,
  732: 152,
  8482: 153,
  353: 154,
  8250: 155,
  339: 156,
  382: 158,
  376: 159,
};

const suspiciousEncodingPattern = /[\u00C2\u00C3\u00E2\uFFFD]/u;

const quizData = sanitizeTree(rawQuizData);
const sectionsMap = sanitizeTree(rawSectionsMap);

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

function suspiciousScore(value) {
  const matches = String(value).match(suspiciousEncodingPattern);
  return matches ? matches.length : 0;
}

function decodeLatinMisreadUtf8(value) {
  const bytes = [];

  for (const char of value) {
    const code = char.codePointAt(0);
    if (code <= 255) {
      bytes.push(code);
      continue;
    }

    if (cp1252ReverseMap[code]) {
      bytes.push(cp1252ReverseMap[code]);
      continue;
    }

    return value;
  }

  try {
    return new TextDecoder("utf-8").decode(new Uint8Array(bytes));
  } catch {
    return value;
  }
}

function repairMojibake(value) {
  const original = String(value);
  if (!suspiciousEncodingPattern.test(original)) {
    return original;
  }

  const repaired = decodeLatinMisreadUtf8(original);
  if (!repaired || repaired.includes("\uFFFD")) {
    return original;
  }

  return suspiciousScore(repaired) < suspiciousScore(original) ? repaired : original;
}

function shouldKeepLine(line) {
  const trimmed = line.trim();
  const comparison = trimmed.normalize("NFD").replace(/[\u0300-\u036f]/g, "");
  if (!trimmed) {
    return true;
  }

  if (/^\d+$/.test(trimmed)) {
    return false;
  }

  if (/^20\d{2}-\d{2}$/.test(trimmed)) {
    return false;
  }

  if (/^(Area de Innovacion Metodologica y Evaluativa|Seminario de Integracion I|Apunte actualizado|segundo semestre|Segundo semestre)$/i.test(comparison)) {
    return false;
  }

  return true;
}

function sanitizeString(value) {
  let text = repairMojibake(String(value));
  text = text.replace(/\r/g, "").replace(/\f/g, "\n");
  text = text
    .split("\n")
    .map((line) => line.trimEnd())
    .filter(shouldKeepLine)
    .join("\n");
  text = text.replace(/[ \t]+\n/g, "\n");
  text = text.replace(/\n{3,}/g, "\n\n");
  return text.trim();
}

function sanitizeTree(value) {
  if (typeof value === "string") {
    return sanitizeString(value);
  }

  if (Array.isArray(value)) {
    return value.map(sanitizeTree);
  }

  if (value && typeof value === "object") {
    return Object.fromEntries(
      Object.entries(value).map(([key, innerValue]) => [key, sanitizeTree(innerValue)])
    );
  }

  return value;
}

function normalizeAnswer(value) {
  return sanitizeString(String(value || ""))
    .toLowerCase()
    .normalize("NFD")
    .replace(/[\u0300-\u036f]/g, "")
    .replace(/[^\p{L}\p{N}\s]/gu, "")
    .replace(/\s+/g, " ")
    .trim();
}

function getSection(docId, sectionId) {
  return (sectionsMap[docId] || []).find((section) => section.id === sectionId) || null;
}

function getCaseDisplayTitle(caseData) {
  const title = caseData.caseTitle || "";
  if (!title || /^caso\s+[a-z]$/i.test(title)) {
    return `Caso ${caseData.caseLetter}`;
  }

  return `Caso ${caseData.caseLetter}: ${title}`;
}

function buildStudyLinks(studyRefs) {
  if (!studyRefs || !studyRefs.length) {
    return `<p class="source-note">Este bloque todavia no tiene enlaces de estudio asociados.</p>`;
  }

  return `
    <div class="study-links">
      ${studyRefs.map((ref) => {
        const page = pageMap[ref.docId];
        const section = getSection(ref.docId, ref.sectionId);
        if (!page || !section) {
          return "";
        }

        const docLabel = docLabels[ref.docId] || ref.docId;
        return `
          <a class="study-link" href="${page}#section-${ref.docId}-${ref.sectionId}">
            <span>${escapeHtml(docLabel)}</span>
            <strong>${escapeHtml(section.title)} - pp. ${section.start}-${section.end}</strong>
          </a>
        `;
      }).join("")}
    </div>
  `;
}

function buildQuestionCard(question, caseData) {
  questionPayloads.set(question.id, {
    correctKey: question.correctKey,
    correctText: question.correctText,
    explanation: question.explanation,
    studyRefs: caseData.studyRefs,
    sourceTitle: caseData.sourceTitle,
    caseLabel: `Caso ${caseData.caseLetter}`,
  });

  return `
    <article class="question-card" data-question-id="${question.id}">
      <header class="question-head">
        <div class="question-badge">Pregunta ${question.number}</div>
        <p class="question-status" data-role="question-status">Sin responder</p>
      </header>

      <p class="question-prompt">${escapeHtml(question.prompt)}</p>

      <div class="option-list" role="radiogroup" aria-label="Alternativas pregunta ${question.number}">
        ${question.options.map((option) => `
          <label class="option-item" data-option-key="${option.key}">
            <input type="radio" name="${question.id}" value="${option.key}" />
            <span class="option-key">${option.key.toUpperCase()}</span>
            <span class="option-text">${escapeHtml(option.text)}</span>
          </label>
        `).join("")}
      </div>

      <div class="question-actions">
        <button class="action-button primary" type="button" data-action="check-answer">Revisar</button>
        <button class="action-button" type="button" data-action="reset-answer">Limpiar</button>
      </div>

      <div class="feedback-anchor"></div>
    </article>
  `;
}

function buildCaseCard(caseData) {
  return `
    <details class="case-card" id="${caseData.id}">
      <summary class="case-summary">
        <div class="case-summary-top">
          <span class="case-chip">${escapeHtml(caseData.sourceTitle)}</span>
          <span class="case-chip subtle">${caseData.questions.length} preguntas</span>
        </div>
        <h3 class="case-title">${escapeHtml(getCaseDisplayTitle(caseData))}</h3>
      </summary>

      <div class="case-body">
        <div class="case-intro-grid">
          <section class="case-panel case-narrative">
            <h4>Contexto del caso</h4>
            <p>${escapeHtml(caseData.narrative)}</p>
          </section>

          <section class="case-panel study-guide">
            <h4>Donde repasar antes o despues</h4>
            ${buildStudyLinks(caseData.studyRefs)}
          </section>
        </div>

        <section class="question-list">
          ${caseData.questions.map((question) => buildQuestionCard(question, caseData)).join("")}
        </section>
      </div>
    </details>
  `;
}

function buildAreaPanel(areaKey) {
  const areaData = quizData[areaKey] || { cases: [], description: "" };
  if (!areaData.cases || !areaData.cases.length) {
    return `
      <section class="panel-intro">
        <h2>${escapeHtml(areaLabels[areaKey])}</h2>
        <p>${escapeHtml(areaData.description || "Esta parte del quizz todavia no esta cargada.")}</p>
      </section>
      <div class="empty-state">
        <p>Esta seccion queda preparada para cargar las preguntas despues.</p>
      </div>
    `;
  }

  const questionCount = areaData.cases.reduce((total, item) => total + item.questions.length, 0);

  return `
    <section class="panel-intro">
      <div class="panel-intro-top">
        <h2>${escapeHtml(areaData.title || areaLabels[areaKey])}</h2>
        <span class="panel-counter">${questionCount} preguntas</span>
      </div>
      <p>${escapeHtml(areaData.description || "")}</p>
    </section>

    <section class="case-list">
      ${areaData.cases.map(buildCaseCard).join("")}
    </section>
  `;
}

function renderApp() {
  questionPayloads.clear();
  byId("app").innerHTML = `
    <header class="page-hero">
      <div class="wrap">
        <div class="hero-top">
          <a class="hero-link" href="./index.html">Volver a Estudio</a>
        </div>
        <div class="hero-title">
          <h1>Quizz</h1>
          <p>Practica con las preguntas como evaluacion. Al revisar una respuesta, el quizz te muestra la pauta, la alternativa correcta y donde estudiar esa materia.</p>
        </div>
      </div>
    </header>

    <main class="main-content">
      <div class="wrap">
        <div class="tabs" role="tablist" aria-label="Areas del quizz">
          ${Object.keys(areaLabels).map((areaKey, index) => `
            <button
              id="tab-${areaKey}"
              class="tab-button ${index === 0 ? "is-active" : ""}"
              type="button"
              data-tab="${areaKey}"
              role="tab"
              aria-selected="${index === 0 ? "true" : "false"}"
              aria-controls="panel-${areaKey}"
            >
              ${escapeHtml(areaLabels[areaKey])}
            </button>
          `).join("")}
        </div>

        ${Object.keys(areaLabels).map((areaKey, index) => `
          <section
            id="panel-${areaKey}"
            class="tab-panel ${index === 0 ? "is-active" : ""}"
            role="tabpanel"
            aria-labelledby="tab-${areaKey}"
          >
            ${buildAreaPanel(areaKey)}
          </section>
        `).join("")}
      </div>
    </main>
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
    button.addEventListener("click", () => setActiveTab(button.dataset.tab));
  });
}

function resolveCorrectOption(questionCard, payload) {
  if (payload.correctKey) {
    const explicit = questionCard.querySelector(`input[value="${payload.correctKey}"]`);
    if (explicit) {
      const text = explicit.closest(".option-item")?.querySelector(".option-text")?.textContent || payload.correctText;
      return { key: payload.correctKey, text };
    }
  }

  const target = normalizeAnswer(payload.correctText);
  const inputs = Array.from(questionCard.querySelectorAll('input[type="radio"]'));

  for (const input of inputs) {
    const text = input.closest(".option-item")?.querySelector(".option-text")?.textContent || "";
    const normalized = normalizeAnswer(text);
    if (normalized === target || normalized.includes(target) || target.includes(normalized)) {
      return { key: input.value, text };
    }
  }

  return { key: "", text: payload.correctText };
}

function clearOptionState(questionCard) {
  questionCard.querySelectorAll(".option-item").forEach((item) => {
    item.classList.remove("is-selected", "is-correct-answer", "is-wrong-answer");
  });
}

function updateSelectionState(questionCard) {
  clearOptionState(questionCard);

  const checked = questionCard.querySelector('input[type="radio"]:checked');
  const statusNode = questionCard.querySelector('[data-role="question-status"]');

  if (!checked) {
    if (statusNode) {
      statusNode.textContent = "Sin responder";
    }
    return;
  }

  checked.closest(".option-item")?.classList.add("is-selected");
  if (statusNode) {
    statusNode.textContent = `Marcada ${checked.value.toUpperCase()}`;
  }
}

function renderFeedback(questionCard, selectedKey) {
  const questionId = questionCard.dataset.questionId;
  const payload = questionPayloads.get(questionId);
  const anchor = questionCard.querySelector(".feedback-anchor");
  const statusNode = questionCard.querySelector('[data-role="question-status"]');
  if (!payload) {
    anchor.innerHTML = `
      <section class="feedback-block is-wrong">
        <h5 class="feedback-title">No fue posible revisar esta pregunta</h5>
        <p>Falta la carga de datos de la pregunta. Recarga la pagina e intenta nuevamente.</p>
      </section>
    `;
    return;
  }
  const resolved = resolveCorrectOption(questionCard, payload);
  const isCorrect = Boolean(resolved.key) && selectedKey === resolved.key;
  const correctText = resolved.text || payload.correctText;

  clearOptionState(questionCard);
  const checked = questionCard.querySelector('input[type="radio"]:checked');
  checked?.closest(".option-item")?.classList.add("is-selected");
  if (resolved.key) {
    questionCard.querySelector(`.option-item[data-option-key="${resolved.key}"]`)?.classList.add("is-correct-answer");
  }
  if (!isCorrect && checked) {
    checked.closest(".option-item")?.classList.add("is-wrong-answer");
  }

  if (statusNode) {
    statusNode.textContent = isCorrect ? "Correcta" : "Revisada";
  }

  anchor.innerHTML = `
    <section class="feedback-block ${isCorrect ? "is-correct" : "is-wrong"}">
      <h5 class="feedback-title">${isCorrect ? "Respuesta correcta" : "Respuesta incorrecta"}</h5>
      <div class="feedback-row">
        <span class="feedback-label">Alternativa correcta</span>
        <p>${escapeHtml(correctText)}</p>
      </div>
      <div class="feedback-row">
        <span class="feedback-label">Fuente</span>
        <p>${escapeHtml(payload.sourceTitle)} - ${escapeHtml(payload.caseLabel)}</p>
      </div>
      <div class="feedback-row">
        <span class="feedback-label">Donde estudiar</span>
        ${buildStudyLinks(payload.studyRefs)}
      </div>
      <details class="foundation">
        <summary>Ver fundamento de la pauta</summary>
        <p>${escapeHtml(payload.explanation || "No se encontro fundamento en el texto base.")}</p>
      </details>
    </section>
  `;
}

function bindQuizActions() {
  document.addEventListener("change", (event) => {
    const target = event.target;
    if (!(target instanceof HTMLInputElement) || target.type !== "radio") {
      return;
    }

    const questionCard = target.closest(".question-card");
    if (questionCard) {
      updateSelectionState(questionCard);
    }
  });

  document.addEventListener("click", (event) => {
    const target = event.target;
    if (!(target instanceof HTMLElement)) {
      return;
    }

    if (target.dataset.action === "check-answer") {
      const questionCard = target.closest(".question-card");
      const checked = questionCard?.querySelector('input[type="radio"]:checked');
      const anchor = questionCard?.querySelector(".feedback-anchor");

      if (!questionCard || !anchor) {
        return;
      }

      if (!checked) {
        anchor.innerHTML = `
          <section class="feedback-block is-wrong">
            <h5 class="feedback-title">Falta elegir una alternativa</h5>
            <p>Selecciona una opcion antes de revisar la respuesta.</p>
          </section>
        `;
        return;
      }

      try {
        renderFeedback(questionCard, checked.value);
      } catch (error) {
        anchor.innerHTML = `
          <section class="feedback-block is-wrong">
            <h5 class="feedback-title">Ocurrio un error al revisar</h5>
            <p>${escapeHtml(error?.message || "Error desconocido")}</p>
          </section>
        `;
      }
    }

    if (target.dataset.action === "reset-answer") {
      const questionCard = target.closest(".question-card");
      if (!questionCard) {
        return;
      }

      questionCard.querySelectorAll('input[type="radio"]').forEach((input) => {
        input.checked = false;
      });

      clearOptionState(questionCard);
      const statusNode = questionCard.querySelector('[data-role="question-status"]');
      if (statusNode) {
        statusNode.textContent = "Sin responder";
      }

      const anchor = questionCard.querySelector(".feedback-anchor");
      if (anchor) {
        anchor.innerHTML = "";
      }
    }
  });
}

function boot() {
  renderApp();
  bindTabs();
  bindQuizActions();
  setActiveTab("civil");
}

boot();
