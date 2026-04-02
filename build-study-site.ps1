$ErrorActionPreference = 'Stop'

$projectRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$sourceTextDir = Join-Path (Split-Path -Parent $projectRoot) 'derecho_texto'
$sourcePdfDir = 'C:\Users\Grimv\Desktop\derecho'
$dataDir = Join-Path $projectRoot 'data'

New-Item -ItemType Directory -Force -Path $dataDir | Out-Null

$documents = @(
    @{
        Id = 'acto-juridico'
        TextFile = 'ACTO JURÍDICO PRIMER EJERCICIO UNAB - Grupo DG.txt'
        PdfFile = 'ACTO JURÍDICO PRIMER EJERCICIO UNAB - Grupo DG.pdf'
        Title = 'Acto jurídico: apunte base'
        Group = 'Civil'
        Type = 'Apunte base'
        Tags = @('acto jurídico', 'requisitos de validez', 'objeto ilícito', 'vicios del consentimiento', 'nulidad', 'contratos')
        Use = 'Base principal para semanas 1, 2 y 3 en civil.'
    }
    @{
        Id = 'bienes'
        TextFile = 'BIENES PRIMER EJERCICIO UNAB.txt'
        PdfFile = 'BIENES PRIMER EJERCICIO UNAB.pdf'
        Title = 'Bienes: apunte base'
        Group = 'Civil'
        Type = 'Apunte base'
        Tags = @('bienes', 'clasificación de bienes', 'dominio', 'tradición', 'posesión', 'prescripción', 'acción reivindicatoria')
        Use = 'Base principal para semanas 3 y 4 en civil.'
    }
    @{
        Id = 'procesal-organico'
        TextFile = '1ER EJERCICIO UNAB  PROCESAL ORGÁNICO - DESAFÍO GRADO.txt'
        PdfFile = '1ER EJERCICIO UNAB  PROCESAL ORGÁNICO - DESAFÍO GRADO.pdf'
        Title = 'Derecho procesal orgánico: apunte base'
        Group = 'Procesal'
        Type = 'Apunte base'
        Tags = @('eficacia de la ley procesal', 'jurisdicción', 'métodos de solución', 'árbitros', 'competencia', 'tribunales')
        Use = 'Base principal para semanas 1, 2 y 3 en procesal.'
    }
    @{
        Id = 'reglas-comunes'
        TextFile = 'PROC. DECLARATIVOS CIVILES NORMAS COMUNES 1EREJERCICIO UNAB GRUPO DG. (1).txt'
        PdfFile = 'PROC. DECLARATIVOS CIVILES NORMAS COMUNES 1EREJERCICIO UNAB GRUPO DG. (1).pdf'
        Title = 'Normas comunes a todo procedimiento'
        Group = 'Procesal'
        Type = 'Apunte base'
        Tags = @('sujetos procesales', 'comparecencia', 'plazos', 'actuaciones judiciales', 'notificaciones', 'incidentes', 'medidas cautelares', 'medidas prejudiciales', 'medidas precautorias')
        Use = 'Base principal para semanas 4 y 5 en procesal.'
    }
    @{
        Id = 'juicio-ordinario'
        TextFile = 'PROC. DECLARATIVOS CIVILES JUICIO ORDINARIO 3ER EJERCICIO UNAB GRUPO DG..txt'
        PdfFile = 'PROC. DECLARATIVOS CIVILES JUICIO ORDINARIO 3ER EJERCICIO UNAB GRUPO DG..pdf'
        Title = 'Juicio ordinario civil'
        Group = 'Procesal'
        Type = 'Apunte base'
        Tags = @('juicio ordinario', 'demanda', 'emplazamiento', 'defensa del demandado', 'prueba', 'procedimientos posteriores a la prueba')
        Use = 'Base fuerte para semana 5 y para análisis de casos.'
    }
    @{
        Id = 'diagnostica-seminario'
        TextFile = 'EV+DIAGNOi%CC%80STICA+SEMINARIO+I+-+PAUTA.txt'
        PdfFile = 'EV+DIAGNOi%CC%80STICA+SEMINARIO+I+-+PAUTA.pdf'
        Title = 'Evaluación diagnóstica Seminario I'
        Group = 'Integración'
        Type = 'Pauta / caso integrado'
        Tags = @('integración', 'acto jurídico', 'bienes', 'procesal civil', 'casos', 'preguntas de aplicación')
        Use = 'Sirve para ver cómo mezclan civil y procesal en una misma evaluación.'
    }
    @{
        Id = 'eeg-p1-2021-20'
        TextFile = 'I EEG P1 (2021-20).txt'
        PdfFile = 'I EEG P1 (2021-20).pdf'
        Title = 'EEG Parte 1 2021-20'
        Group = 'Pautas EEG'
        Type = 'Pauta de corrección'
        Tags = @('civil', 'constitucional', 'casos', 'fundamentos', 'preguntas tipo examen')
        Use = 'Útil para pauta de análisis y práctica de casos.'
    }
    @{
        Id = 'eeg-p1-2022-10'
        TextFile = 'I EEG P1 (2022-10).txt'
        PdfFile = 'I EEG P1 (2022-10).pdf'
        Title = 'EEG Parte 1 2022-10'
        Group = 'Pautas EEG'
        Type = 'Pauta de corrección'
        Tags = @('civil', 'constitucional', 'casos', 'fundamentos', 'preguntas tipo examen')
        Use = 'Útil para pauta de análisis y práctica de casos.'
    }
    @{
        Id = 'eeg-p1-2022-20'
        TextFile = 'I EEG P1 (2022-20).txt'
        PdfFile = 'I EEG P1 (2022-20).pdf'
        Title = 'EEG Parte 1 2022-20'
        Group = 'Pautas EEG'
        Type = 'Pauta de corrección'
        Tags = @('civil', 'bienes', 'acto jurídico', 'casos', 'fundamentos')
        Use = 'Útil para civil patrimonial con estructura de caso.'
    }
    @{
        Id = 'eeg-p2-2021-20'
        TextFile = 'I EEG P2 (2021-20).txt'
        PdfFile = 'I EEG P2 (2021-20).pdf'
        Title = 'EEG Parte 2 2021-20'
        Group = 'Pautas EEG'
        Type = 'Pauta de corrección'
        Tags = @('procesal', 'constitucional', 'competencia', 'incidentes', 'casos')
        Use = 'Útil para procesal aplicado y resolución de casos.'
    }
    @{
        Id = 'eeg-p2-2022-10'
        TextFile = 'I EEG P2 (2022-10).txt'
        PdfFile = 'I EEG P2 (2022-10).pdf'
        Title = 'EEG Parte 2 2022-10'
        Group = 'Pautas EEG'
        Type = 'Pauta de corrección'
        Tags = @('procesal', 'constitucional', 'competencia', 'demanda', 'incidentes', 'casos')
        Use = 'Útil para procesal aplicado y resolución de casos.'
    }
    @{
        Id = 'eeg-p2-2022-20'
        TextFile = 'I EEG P2 (2022-20).txt'
        PdfFile = 'I EEG P2 (2022-20).pdf'
        Title = 'EEG Parte 2 2022-20'
        Group = 'Pautas EEG'
        Type = 'Pauta de corrección'
        Tags = @('procesal', 'demanda', 'notificación', 'juicio ordinario', 'casos')
        Use = 'Útil para procesal civil y estructura del litigio.'
    }
    @{
        Id = 'eeg-parte1-2020-10'
        TextFile = 'I EEG PARTE 1 (2020-10).txt'
        PdfFile = 'I EEG PARTE 1 (2020-10).pdf'
        Title = 'EEG Parte 1 2020-10'
        Group = 'Pautas EEG'
        Type = 'Pauta de corrección'
        Tags = @('civil', 'constitucional', 'casos', 'fundamentos')
        Use = 'Útil para pauta de análisis y práctica de casos.'
    }
    @{
        Id = 'eeg-parte1-2020-20'
        TextFile = 'I EEG PARTE 1 (2020-20).txt'
        PdfFile = 'I EEG PARTE 1 (2020-20).pdf'
        Title = 'EEG Parte 1 2020-20'
        Group = 'Pautas EEG'
        Type = 'Pauta de corrección'
        Tags = @('civil', 'acto jurídico', 'bienes', 'casos')
        Use = 'Útil para civil patrimonial con formato examen.'
    }
    @{
        Id = 'eeg-parte1-2021-10'
        TextFile = 'I EEG parte 1 (2021-10).txt'
        PdfFile = 'I EEG parte 1 (2021-10).pdf'
        Title = 'EEG Parte 1 2021-10'
        Group = 'Pautas EEG'
        Type = 'Pauta de corrección'
        Tags = @('civil', 'acto jurídico', 'casos', 'fundamentos')
        Use = 'Útil para civil patrimonial con formato examen.'
    }
    @{
        Id = 'eeg-parte2-2020-10'
        TextFile = 'I EEG PARTE 2 (2020-10).txt'
        PdfFile = 'I EEG PARTE 2 (2020-10).pdf'
        Title = 'EEG Parte 2 2020-10'
        Group = 'Pautas EEG'
        Type = 'Pauta de corrección'
        Tags = @('procesal', 'constitucional', 'competencia', 'casos')
        Use = 'Útil para procesal y acciones constitucionales.'
    }
    @{
        Id = 'eeg-parte2-2020-20'
        TextFile = 'I EEG PARTE 2 (2020-20).txt'
        PdfFile = 'I EEG PARTE 2 (2020-20).pdf'
        Title = 'EEG Parte 2 2020-20'
        Group = 'Pautas EEG'
        Type = 'Pauta de corrección'
        Tags = @('procesal', 'constitucional', 'competencia', 'casos')
        Use = 'Útil para procesal y acciones constitucionales.'
    }
    @{
        Id = 'eeg-parte2-2021-10'
        TextFile = 'I EEG parte 2 (2021-10).txt'
        PdfFile = 'I EEG parte 2 (2021-10).pdf'
        Title = 'EEG Parte 2 2021-10'
        Group = 'Pautas EEG'
        Type = 'Pauta de corrección'
        Tags = @('procesal', 'competencia', 'casos', 'fundamentos')
        Use = 'Útil para procesal civil aplicado.'
    }
)

$weeks = @(
    @{
        Name = 'Semana 1'
        Civil = @(
            'Realizar mapa conceptual o apunte propio de los requisitos de validez del acto jurídico.',
            'Enfocar especialmente los casos de objeto ilícito señalados en el Código Civil.'
        )
        Procesal = @(
            'Eficacia de la ley procesal en el tiempo.',
            'Eficacia de la ley procesal en el territorio.'
        )
        Tasks = @()
        SourceIds = @('acto-juridico', 'procesal-organico')
    }
    @{
        Name = 'Semana 2'
        Civil = @(
            'Vicios del consentimiento o acto jurídico.',
            'Indicar hechos principales, partes del conflicto y cronología de hechos relevantes.',
            'Identificar al menos dos conflictos jurídicos relevantes.',
            'Desarrollar dos instituciones jurídicas aplicables.'
        )
        Procesal = @(
            'Apunte sobre eficacia de la ley procesal.',
            'Derecho procesal orgánico.',
            'Indicar hechos principales y partes del conflicto.',
            'Cronología de hechos relevantes, conflictos jurídicos relevantes e instituciones jurídicas aplicables.'
        )
        Tasks = @(
            'Cuadro comparativo respecto a la nulidad en derecho civil indicando similitudes y diferencias.',
            'Breve resumen sobre los tipos de tribunales chilenos.'
        )
        SourceIds = @('acto-juridico', 'procesal-organico', 'eeg-p1-2021-20', 'eeg-parte2-2020-10')
    }
    @{
        Name = 'Semana 3'
        Civil = @(
            'Nulidad y pauta de análisis de casos.'
        )
        Procesal = @(
            'Factores de competencia.',
            'Reglas de distribución de causas.'
        )
        Tasks = @(
            'Apunte o cuadro comparativo sobre el concepto y clasificación de los bienes.',
            'Mapa conceptual de sujetos procesales.'
        )
        SourceIds = @('acto-juridico', 'bienes', 'procesal-organico', 'reglas-comunes', 'eeg-p2-2022-10')
    }
    @{
        Name = 'Semana 4'
        Civil = @(
            'Concepto y clasificación de bienes.'
        )
        Procesal = @(
            'Sujetos procesales.'
        )
        Tasks = @(
            'Concepto y fuentes de las obligaciones.',
            'Plazos y resoluciones judiciales.'
        )
        SourceIds = @('bienes', 'reglas-comunes')
    }
    @{
        Name = 'Semana 5'
        Civil = @(
            'Concepto y fuentes de las obligaciones.',
            'Indicar cuál o cuáles son los conflictos jurídicos.',
            'Distinguir los instrumentos jurídicos pertinentes en relación con los hechos del caso.',
            'Identificar elementos esenciales de los instrumentos jurídicos.',
            'Identificar los efectos jurídicos generales aplicables al caso.'
        )
        Procesal = @(
            'Notificaciones, resoluciones judiciales y plazos.',
            'Indicar cuáles son los conflictos jurídicos.',
            'Distinguir los instrumentos jurídicos.',
            'Identificar los elementos esenciales de los instrumentos jurídicos.',
            'Identificar los efectos jurídicos.'
        )
        Tasks = @(
            'Realizar pauta de análisis de casos respectiva, civil y procesal.'
        )
        SourceIds = @('reglas-comunes', 'juicio-ordinario', 'eeg-p2-2022-20', 'diagnostica-seminario')
    }
    @{
        Name = 'Semana 6'
        Civil = @()
        Procesal = @()
        Tasks = @(
            'Minuta de propuesta de asesoría.',
            'Analizar instrumentos jurídicos posibles.',
            'Entregar una breve solución que proteja los intereses de la parte involucrada.'
        )
        SourceIds = @('acto-juridico', 'bienes', 'procesal-organico', 'reglas-comunes', 'juicio-ordinario', 'diagnostica-seminario')
    }
)

$syllabus = @{
    Civil = @(
        'Requisitos de validez del acto jurídico, enfocados en los casos de objeto ilícito.',
        'Vicio del consentimiento o acto jurídico.',
        'Nulidad en derecho civil, similitudes y diferencias entre ambas.',
        'Concepto y clasificación de los bienes.',
        'Concepto y fuentes de las obligaciones.'
    )
    Procesal = @(
        'Eficacia de la ley procesal, en el tiempo y en el territorio.',
        'Derecho procesal orgánico.',
        'Tipos de tribunales chilenos.',
        'Factores de competencia y reglas de distribución de causa.',
        'Sujetos procesales.',
        'Notificaciones, resoluciones procesales y plazos.'
    )
}

$topicRoutes = @(
    @{
        Area = 'Civil'
        Title = 'Requisitos de validez del acto jurídico y objeto ilícito'
        Focus = 'Lectura detallada del apunte base, con apoyo posterior de pautas EEG para ver cómo se pregunta en casos.'
        SourceIds = @('acto-juridico', 'diagnostica-seminario', 'eeg-parte1-2021-10', 'eeg-p1-2022-20')
    }
    @{
        Area = 'Civil'
        Title = 'Vicios del consentimiento y nulidad'
        Focus = 'Estudiar teoría desde el apunte y contrastarla con preguntas de casos y fundamentos de respuesta.'
        SourceIds = @('acto-juridico', 'eeg-p1-2021-20', 'eeg-p1-2022-10', 'eeg-parte1-2020-20')
    }
    @{
        Area = 'Civil'
        Title = 'Bienes, dominio, tradición, posesión y prescripción'
        Focus = 'Tomar el apunte completo de bienes como columna vertebral y usar EEG para aplicación práctica.'
        SourceIds = @('bienes', 'eeg-p1-2022-20', 'diagnostica-seminario')
    }
    @{
        Area = 'Procesal'
        Title = 'Eficacia de la ley procesal, jurisdicción y tribunales'
        Focus = 'Trabajar desde procesal orgánico y reforzar con pautas donde aparezcan competencia, tribunal competente y clasificación.'
        SourceIds = @('procesal-organico', 'eeg-p2-2021-20', 'eeg-parte2-2021-10')
    }
    @{
        Area = 'Procesal'
        Title = 'Competencia, distribución y sujetos procesales'
        Focus = 'Cruzar procesal orgánico con normas comunes y luego revisar preguntas tipo examen.'
        SourceIds = @('procesal-organico', 'reglas-comunes', 'eeg-p2-2022-10', 'eeg-parte2-2020-10')
    }
    @{
        Area = 'Procesal'
        Title = 'Notificaciones, resoluciones, plazos y juicio ordinario'
        Focus = 'Estudiar reglas comunes y juicio ordinario de forma conjunta, porque en las pautas aparecen mezclados.'
        SourceIds = @('reglas-comunes', 'juicio-ordinario', 'eeg-p2-2022-20', 'eeg-p2-2021-20')
    }
)

function Convert-ToFileUrl {
    param([string]$Path)
    return ([System.Uri]::new($Path)).AbsoluteUri
}

function Get-Excerpt {
    param([string]$Text)
    $compact = ($Text -replace '\s+', ' ').Trim()
    if ($compact.Length -le 260) {
        return $compact
    }
    return $compact.Substring(0, 260) + '...'
}

function Get-SourcePattern {
    param(
        [string]$DocId,
        [ValidateSet('Text', 'Pdf')]
        [string]$Kind
    )

    switch ("$DocId|$Kind") {
        'acto-juridico|Text' { return 'ACTO*Grupo DG.txt' }
        'acto-juridico|Pdf' { return 'ACTO*Grupo DG.pdf' }
        'bienes|Text' { return 'BIENES*UNAB.txt' }
        'bienes|Pdf' { return 'BIENES*UNAB.pdf' }
        'procesal-organico|Text' { return '1ER EJERCICIO*PROCESAL*GRADO.txt' }
        'procesal-organico|Pdf' { return '1ER EJERCICIO*PROCESAL*GRADO.pdf' }
        'reglas-comunes|Text' { return 'PROC. DECLARATIVOS CIVILES NORMAS COMUNES*.txt' }
        'reglas-comunes|Pdf' { return 'PROC. DECLARATIVOS CIVILES NORMAS COMUNES*.pdf' }
        'juicio-ordinario|Text' { return 'PROC. DECLARATIVOS CIVILES JUICIO ORDINARIO*.txt' }
        'juicio-ordinario|Pdf' { return 'PROC. DECLARATIVOS CIVILES JUICIO ORDINARIO*.pdf' }
        'diagnostica-seminario|Text' { return 'EV*PAUTA.txt' }
        'diagnostica-seminario|Pdf' { return 'EV*PAUTA.pdf' }
        'eeg-p1-2021-20|Text' { return 'I EEG P1 (2021-20).txt' }
        'eeg-p1-2021-20|Pdf' { return 'I EEG P1 (2021-20).pdf' }
        'eeg-p1-2022-10|Text' { return 'I EEG P1 (2022-10).txt' }
        'eeg-p1-2022-10|Pdf' { return 'I EEG P1 (2022-10).pdf' }
        'eeg-p1-2022-20|Text' { return 'I EEG P1 (2022-20).txt' }
        'eeg-p1-2022-20|Pdf' { return 'I EEG P1 (2022-20).pdf' }
        'eeg-p2-2021-20|Text' { return 'I EEG P2 (2021-20).txt' }
        'eeg-p2-2021-20|Pdf' { return 'I EEG P2 (2021-20).pdf' }
        'eeg-p2-2022-10|Text' { return 'I EEG P2 (2022-10).txt' }
        'eeg-p2-2022-10|Pdf' { return 'I EEG P2 (2022-10).pdf' }
        'eeg-p2-2022-20|Text' { return 'I EEG P2 (2022-20).txt' }
        'eeg-p2-2022-20|Pdf' { return 'I EEG P2 (2022-20).pdf' }
        'eeg-parte1-2020-10|Text' { return 'I EEG PARTE 1 (2020-10).txt' }
        'eeg-parte1-2020-10|Pdf' { return 'I EEG PARTE 1 (2020-10).pdf' }
        'eeg-parte1-2020-20|Text' { return 'I EEG PARTE 1 (2020-20).txt' }
        'eeg-parte1-2020-20|Pdf' { return 'I EEG PARTE 1 (2020-20).pdf' }
        'eeg-parte1-2021-10|Text' { return 'I EEG parte 1 (2021-10).txt' }
        'eeg-parte1-2021-10|Pdf' { return 'I EEG parte 1 (2021-10).pdf' }
        'eeg-parte2-2020-10|Text' { return 'I EEG PARTE 2 (2020-10).txt' }
        'eeg-parte2-2020-10|Pdf' { return 'I EEG PARTE 2 (2020-10).pdf' }
        'eeg-parte2-2020-20|Text' { return 'I EEG PARTE 2 (2020-20).txt' }
        'eeg-parte2-2020-20|Pdf' { return 'I EEG PARTE 2 (2020-20).pdf' }
        'eeg-parte2-2021-10|Text' { return 'I EEG parte 2 (2021-10).txt' }
        'eeg-parte2-2021-10|Pdf' { return 'I EEG parte 2 (2021-10).pdf' }
        default { return $null }
    }
}

function Resolve-SourcePath {
    param(
        [string]$Directory,
        [string]$PreferredName,
        [string]$Pattern
    )

    $directPath = Join-Path $Directory $PreferredName
    if (Test-Path -LiteralPath $directPath) {
        return $directPath
    }

    $match = Get-ChildItem -LiteralPath $Directory -File | Where-Object { $_.Name -like $Pattern } | Select-Object -First 1
    if ($match) {
        return $match.FullName
    }

    throw "No se encontró un archivo para el patrón '$Pattern' en '$Directory'."
}

$docPayload = foreach ($doc in $documents) {
    $textPath = Resolve-SourcePath -Directory $sourceTextDir -PreferredName $doc.TextFile -Pattern (Get-SourcePattern -DocId $doc.Id -Kind Text)
    $pdfPath = Resolve-SourcePath -Directory $sourcePdfDir -PreferredName $doc.PdfFile -Pattern (Get-SourcePattern -DocId $doc.Id -Kind Pdf)

    $rawText = Get-Content -LiteralPath $textPath -Raw -Encoding UTF8
    $normalizedText = $rawText.Replace("`f", "`r`n`r`n===== CAMBIO DE PAGINA =====`r`n`r`n").Trim()
    $lineCount = ($normalizedText -split "`r?`n").Count
    $textName = Split-Path -Leaf $textPath
    $pdfName = Split-Path -Leaf $pdfPath

    [PSCustomObject]@{
        id = $doc.Id
        title = $doc.Title
        group = $doc.Group
        type = $doc.Type
        tags = $doc.Tags
        use = $doc.Use
        sourceTextName = $textName
        sourcePdfName = $pdfName
        sourceTextPath = $textPath
        sourcePdfPath = $pdfPath
        sourceTextUrl = (Convert-ToFileUrl -Path $textPath)
        sourcePdfUrl = (Convert-ToFileUrl -Path $pdfPath)
        excerpt = Get-Excerpt -Text $normalizedText
        characters = $normalizedText.Length
        lineCount = $lineCount
        text = $normalizedText
    }
}

$overview = @{
    title = 'Material de estudio Derecho'
    subtitle = 'Sitio base construido con extracción completa de los PDFs, más cronograma semanal y mini temario.'
    totalDocuments = $docPayload.Count
    baseTextDirectory = $sourceTextDir
    basePdfDirectory = $sourcePdfDir
    principles = @(
        'No reemplaza los apuntes: conserva la extracción completa de cada PDF.',
        'Sirve como base de estudio ordenada por semanas, temas y biblioteca documental.',
        'El estilo es deliberadamente simple para priorizar contenido y navegación.'
    )
}

$payload = [PSCustomObject]@{
    generatedAt = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss')
    overview = $overview
    syllabus = $syllabus
    weeks = $weeks
    topicRoutes = $topicRoutes
    documents = $docPayload
}

$json = $payload | ConvertTo-Json -Depth 8
$output = "window.STUDY_DATA = $json;"
$dataFile = Join-Path $dataDir 'study-data.js'
[System.IO.File]::WriteAllText($dataFile, $output, [System.Text.UTF8Encoding]::new($false))

Write-Host "Datos generados en: $dataFile"
