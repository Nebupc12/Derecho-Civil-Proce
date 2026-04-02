$ErrorActionPreference = "Stop"

$projectRoot = "C:\Users\Grimv\Desktop\VSA\ESTUDIO DERECHO"
$textRoot = "C:\Users\Grimv\Desktop\VSA\derecho_texto"
$outputPath = Join-Path $projectRoot "data\quiz-data.js"

function Normalize-QuizText {
  param([string]$Value)

  if ([string]::IsNullOrWhiteSpace($Value)) {
    return ""
  }

  $text = $Value -replace "`r", ""
  $text = $text -replace "`f", "`n"
  $text = $text -replace "[ \t]+\n", "`n"
  $text = $text -replace "\n{3,}", "`n`n"
  return $text.Trim()
}

function Normalize-AnswerValue {
  param([string]$Value)

  if ([string]::IsNullOrWhiteSpace($Value)) {
    return ""
  }

  $normalized = Normalize-QuizText $Value
  $normalized = $normalized.ToLowerInvariant()
  $normalized = $normalized -replace "[^\p{L}\p{N}\s]", ""
  $normalized = $normalized -replace "\s+", " "
  return $normalized.Trim()
}

function Get-AnswerOverlapScore {
  param(
    [string]$AnswerText,
    [string]$OptionText
  )

  $normalizedAnswer = Normalize-AnswerValue $AnswerText
  $normalizedOption = Normalize-AnswerValue $OptionText

  if ([string]::IsNullOrWhiteSpace($normalizedAnswer) -or [string]::IsNullOrWhiteSpace($normalizedOption)) {
    return 0
  }

  $answerWords = @($normalizedAnswer -split "\s+" | Where-Object { $_.Length -gt 0 })
  $optionWords = @($normalizedOption -split "\s+" | Where-Object { $_.Length -gt 0 })

  if ($answerWords.Count -eq 0 -or $optionWords.Count -eq 0) {
    return 0
  }

  $sharedCount = 0
  foreach ($word in $answerWords) {
    if ($optionWords -contains $word) {
      $sharedCount++
    }
  }

  return [double]$sharedCount / [double][Math]::Max($answerWords.Count, $optionWords.Count)
}

function Get-CaseBlocks {
  param([string]$Text)

  $pattern = '(?m)^\s*CASO\s+([A-Z])(?:[\.:]?[ \t]*(.*))?$'
  $matches = [regex]::Matches($Text, $pattern)
  $blocks = @()

  for ($i = 0; $i -lt $matches.Count; $i++) {
    $start = $matches[$i].Index
    $end = if ($i -lt $matches.Count - 1) { $matches[$i + 1].Index } else { $Text.Length }
    $blocks += [PSCustomObject]@{
      Letter = $matches[$i].Groups[1].Value
      Title = Normalize-QuizText $matches[$i].Groups[2].Value
      Text = $Text.Substring($start, $end - $start)
    }
  }

  return $blocks
}

function Get-QuestionBlocks {
  param([string]$CaseText)

  $pattern = '(?ms)^\s*(\d+)[\.-]+\s*CASO\s+([A-Z])\.?\s*(.*?)\n\s*a[\)\.]\s*(.*?)\n\s*b[\)\.]\s*(.*?)\n\s*c[\)\.]\s*(.*?)\n\s*d[\)\.]\s*(.*?)(?:\n\s*e[\)\.]\s*(.*?))?(?=\n\s*Respuesta correcta:|\n\s*En el siguiente recuadro)(.*?)(?=^\s*\d+[\.-]+\s*CASO\s+[A-Z]|^\s*CASO\s+[A-Z]|\z)'
  return [regex]::Matches($CaseText, $pattern)
}

function Build-QuizCases {
  param(
    [string]$AreaKey,
    [object[]]$Sources,
    [hashtable]$StudyRefs,
    [hashtable]$ManualCorrectKeys
  )

  $cases = New-Object System.Collections.Generic.List[object]

  foreach ($source in $Sources) {
    $textPath = Join-Path $textRoot $source.FileName
    $rawText = Get-Content -Path $textPath -Raw -Encoding UTF8
    $normalizedText = Normalize-QuizText $rawText
    $caseBlocks = Get-CaseBlocks $normalizedText

    foreach ($caseBlock in $caseBlocks) {
      if ($source.IncludeCases -notcontains $caseBlock.Letter) {
        continue
      }

      $questionMatches = Get-QuestionBlocks $caseBlock.Text
      if ($questionMatches.Count -eq 0) {
        continue
      }

      $firstQuestionIndex = $questionMatches[0].Index
      $headerMatch = [regex]::Match($caseBlock.Text, '(?m)^\s*CASO\s+[A-Z](?:[\.:]?[ \t]*.*)?$')
      $narrativeStart = if ($headerMatch.Success) { $headerMatch.Index + $headerMatch.Length } else { 0 }
      $narrativeLength = [Math]::Max(0, $firstQuestionIndex - $narrativeStart)
      $narrative = Normalize-QuizText $caseBlock.Text.Substring($narrativeStart, $narrativeLength)

      $questions = New-Object System.Collections.Generic.List[object]

      foreach ($match in $questionMatches) {
        $tail = Normalize-QuizText $match.Groups[9].Value
        $answerText = ""
        $explanation = ""

        $answerMatch = [regex]::Match($tail, '(?s)Respuesta correcta:\s*(.+?)(?=\n\s*Fundamento(?: de la respuesta)?:|\n\s*Fundamento:|\z)')
        if ($answerMatch.Success) {
          $answerText = Normalize-QuizText $answerMatch.Groups[1].Value
        }

        $foundationMatch = [regex]::Match($tail, '(?s)Fundamento(?: de la respuesta)?:\s*(.+)$')
        if ($foundationMatch.Success) {
          $explanation = Normalize-QuizText $foundationMatch.Groups[1].Value
        }

        $options = @()
        $options += [PSCustomObject]@{ key = "a"; text = Normalize-QuizText $match.Groups[4].Value }
        $options += [PSCustomObject]@{ key = "b"; text = Normalize-QuizText $match.Groups[5].Value }
        $options += [PSCustomObject]@{ key = "c"; text = Normalize-QuizText $match.Groups[6].Value }
        $options += [PSCustomObject]@{ key = "d"; text = Normalize-QuizText $match.Groups[7].Value }
        if ($match.Groups[8].Success -and -not [string]::IsNullOrWhiteSpace($match.Groups[8].Value)) {
          $options += [PSCustomObject]@{ key = "e"; text = Normalize-QuizText $match.Groups[8].Value }
        }

        $normalizedAnswer = Normalize-AnswerValue $answerText
        $correctKey = ""
        foreach ($option in $options) {
          $normalizedOption = Normalize-AnswerValue $option.text
          if ($normalizedOption -eq $normalizedAnswer -or $normalizedOption.StartsWith($normalizedAnswer) -or $normalizedAnswer.StartsWith($normalizedOption)) {
            $correctKey = $option.key
            break
          }
        }

        if (-not $correctKey) {
          $bestKey = ""
          $bestScore = 0.0

          foreach ($option in $options) {
            $score = Get-AnswerOverlapScore -AnswerText $answerText -OptionText $option.text
            if ($score -gt $bestScore) {
              $bestScore = $score
              $bestKey = $option.key
            }
          }

          if ($bestScore -ge 0.55) {
            $correctKey = $bestKey
          }
        }

        $questionId = "$($source.SourceId)-$($caseBlock.Letter.ToLowerInvariant())-$($match.Groups[1].Value)"
        if (-not $correctKey -and $ManualCorrectKeys.ContainsKey($questionId)) {
          $correctKey = $ManualCorrectKeys[$questionId]
        }

        $questions.Add([PSCustomObject]@{
          id = $questionId
          number = [int]$match.Groups[1].Value
          prompt = Normalize-QuizText $match.Groups[3].Value
          options = $options
          correctKey = $correctKey
          correctText = $answerText
          explanation = $explanation
        })
      }

      $refKey = "$($source.SourceId):$($caseBlock.Letter)"
      $studyLinks = if ($StudyRefs.ContainsKey($refKey)) { @($StudyRefs[$refKey]) } else { @() }

      $cases.Add([PSCustomObject]@{
        id = "$($source.SourceId)-$($caseBlock.Letter.ToLowerInvariant())"
        area = $AreaKey
        sourceId = $source.SourceId
        sourceTitle = $source.SourceTitle
        caseLetter = $caseBlock.Letter
        caseTitle = if ([string]::IsNullOrWhiteSpace($caseBlock.Title)) { "Caso $($caseBlock.Letter)" } else { $caseBlock.Title }
        narrative = $narrative
        studyRefs = $studyLinks
        questions = $questions
      })
    }
  }

  return $cases
}

$manualCorrectKeys = @{
  "eeg-parte1-2020-10-b-8" = "a"
  "eeg-parte1-2020-10-c-14" = "a"
}

$civilSources = @(
  [PSCustomObject]@{
    SourceId = "diagnostica-seminario"
    SourceTitle = "Evaluación diagnóstica Seminario I"
    FileName = "EV+DIAGNOi%CC%80STICA+SEMINARIO+I+-+PAUTA.txt"
    IncludeCases = @("A")
  },
  [PSCustomObject]@{
    SourceId = "eeg-p1-2021-20"
    SourceTitle = "EEG Parte 1 2021-20"
    FileName = "I EEG P1 (2021-20).txt"
    IncludeCases = @("B", "C", "D")
  },
  [PSCustomObject]@{
    SourceId = "eeg-p1-2022-10"
    SourceTitle = "EEG Parte 1 2022-10"
    FileName = "I EEG P1 (2022-10).txt"
    IncludeCases = @("B", "C", "D")
  },
  [PSCustomObject]@{
    SourceId = "eeg-p1-2022-20"
    SourceTitle = "EEG Parte 1 2022-20"
    FileName = "I EEG P1 (2022-20).txt"
    IncludeCases = @("A", "B", "C", "D")
  },
  [PSCustomObject]@{
    SourceId = "eeg-parte1-2020-10"
    SourceTitle = "EEG Parte 1 2020-10"
    FileName = "I EEG PARTE 1 (2020-10).txt"
    IncludeCases = @("B", "C", "D")
  },
  [PSCustomObject]@{
    SourceId = "eeg-parte1-2020-20"
    SourceTitle = "EEG Parte 1 2020-20"
    FileName = "I EEG PARTE 1 (2020-20).txt"
    IncludeCases = @("B", "C", "D")
  },
  [PSCustomObject]@{
    SourceId = "eeg-parte1-2021-10"
    SourceTitle = "EEG Parte 1 2021-10"
    FileName = "I EEG parte 1 (2021-10).txt"
    IncludeCases = @("B", "C", "D")
  }
)

$procesalSources = @(
  [PSCustomObject]@{
    SourceId = "eeg-p2-2021-20"
    SourceTitle = "EEG Parte 2 2021-20"
    FileName = "I EEG P2 (2021-20).txt"
    IncludeCases = @("G", "H")
  },
  [PSCustomObject]@{
    SourceId = "eeg-p2-2022-10"
    SourceTitle = "EEG Parte 2 2022-10"
    FileName = "I EEG P2 (2022-10).txt"
    IncludeCases = @("G", "H")
  },
  [PSCustomObject]@{
    SourceId = "eeg-p2-2022-20"
    SourceTitle = "EEG Parte 2 2022-20"
    FileName = "I EEG P2 (2022-20).txt"
    IncludeCases = @("G", "H")
  },
  [PSCustomObject]@{
    SourceId = "eeg-parte2-2020-10"
    SourceTitle = "EEG Parte 2 2020-10"
    FileName = "I EEG PARTE 2 (2020-10).txt"
    IncludeCases = @("G")
  },
  [PSCustomObject]@{
    SourceId = "eeg-parte2-2020-20"
    SourceTitle = "EEG Parte 2 2020-20"
    FileName = "I EEG PARTE 2 (2020-20).txt"
    IncludeCases = @("G")
  },
  [PSCustomObject]@{
    SourceId = "eeg-parte2-2021-10"
    SourceTitle = "EEG Parte 2 2021-10"
    FileName = "I EEG parte 2 (2021-10).txt"
    IncludeCases = @("G")
  }
)

$conjuntoSources = @(
  [PSCustomObject]@{
    SourceId = "diagnostica-seminario"
    SourceTitle = "Evaluación diagnóstica Seminario I"
    FileName = "EV+DIAGNOi%CC%80STICA+SEMINARIO+I+-+PAUTA.txt"
    IncludeCases = @("B")
  },
  [PSCustomObject]@{
    SourceId = "eeg-p2-2022-10"
    SourceTitle = "EEG Parte 2 2022-10"
    FileName = "I EEG P2 (2022-10).txt"
    IncludeCases = @("F")
  },
  [PSCustomObject]@{
    SourceId = "eeg-p2-2022-20"
    SourceTitle = "EEG Parte 2 2022-20"
    FileName = "I EEG P2 (2022-20).txt"
    IncludeCases = @("E", "F")
  },
  [PSCustomObject]@{
    SourceId = "eeg-parte2-2020-10"
    SourceTitle = "EEG Parte 2 2020-10"
    FileName = "I EEG PARTE 2 (2020-10).txt"
    IncludeCases = @("F")
  },
  [PSCustomObject]@{
    SourceId = "eeg-parte2-2020-20"
    SourceTitle = "EEG Parte 2 2020-20"
    FileName = "I EEG PARTE 2 (2020-20).txt"
    IncludeCases = @("F")
  },
  [PSCustomObject]@{
    SourceId = "eeg-parte2-2021-10"
    SourceTitle = "EEG Parte 2 2021-10"
    FileName = "I EEG parte 2 (2021-10).txt"
    IncludeCases = @("F")
  }
)

$caseStudyRefs = @{
  "diagnostica-seminario:A" = @(
    @{ docId = "acto-juridico"; sectionId = "concepto" }
    @{ docId = "acto-juridico"; sectionId = "clasificacion-actos" }
    @{ docId = "acto-juridico"; sectionId = "ineficacia" }
    @{ docId = "bienes"; sectionId = "los-bienes" }
    @{ docId = "bienes"; sectionId = "posesion" }
  )
  "eeg-p1-2021-20:B" = @(
    @{ docId = "acto-juridico"; sectionId = "clasificacion-contratos" }
    @{ docId = "acto-juridico"; sectionId = "capacidad" }
    @{ docId = "acto-juridico"; sectionId = "ineficacia" }
    @{ docId = "bienes"; sectionId = "tradicion" }
    @{ docId = "bienes"; sectionId = "posesion" }
  )
  "eeg-p1-2021-20:C" = @(
    @{ docId = "acto-juridico"; sectionId = "modalidades" }
    @{ docId = "acto-juridico"; sectionId = "clasificacion-contratos" }
    @{ docId = "bienes"; sectionId = "tradicion" }
    @{ docId = "bienes"; sectionId = "posesion-inscrita" }
    @{ docId = "bienes"; sectionId = "acciones-dominio" }
  )
  "eeg-p1-2021-20:D" = @(
    @{ docId = "acto-juridico"; sectionId = "capacidad" }
    @{ docId = "bienes"; sectionId = "dominio" }
    @{ docId = "bienes"; sectionId = "modos-adquirir" }
    @{ docId = "bienes"; sectionId = "posesion" }
  )
  "eeg-p1-2022-10:B" = @(
    @{ docId = "acto-juridico"; sectionId = "concepto-contrato" }
    @{ docId = "acto-juridico"; sectionId = "clasificacion-contratos" }
    @{ docId = "acto-juridico"; sectionId = "ineficacia" }
    @{ docId = "bienes"; sectionId = "tradicion" }
    @{ docId = "bienes"; sectionId = "posesion" }
  )
  "eeg-p1-2022-10:C" = @(
    @{ docId = "acto-juridico"; sectionId = "ineficacia" }
    @{ docId = "acto-juridico"; sectionId = "capacidad" }
    @{ docId = "bienes"; sectionId = "tradicion" }
    @{ docId = "bienes"; sectionId = "posesion-inscrita" }
    @{ docId = "bienes"; sectionId = "acciones-dominio" }
  )
  "eeg-p1-2022-10:D" = @(
    @{ docId = "acto-juridico"; sectionId = "capacidad" }
    @{ docId = "acto-juridico"; sectionId = "voluntad-vicios" }
    @{ docId = "bienes"; sectionId = "modos-adquirir" }
    @{ docId = "bienes"; sectionId = "tradicion" }
  )
  "eeg-p1-2022-20:A" = @(
    @{ docId = "acto-juridico"; sectionId = "voluntad-vicios" }
    @{ docId = "acto-juridico"; sectionId = "ineficacia" }
    @{ docId = "bienes"; sectionId = "los-bienes" }
    @{ docId = "bienes"; sectionId = "tradicion" }
    @{ docId = "bienes"; sectionId = "posesion-inscrita" }
  )
  "eeg-p1-2022-20:B" = @(
    @{ docId = "acto-juridico"; sectionId = "concepto-contrato" }
    @{ docId = "acto-juridico"; sectionId = "clasificacion-contratos" }
    @{ docId = "bienes"; sectionId = "los-bienes" }
    @{ docId = "bienes"; sectionId = "dominio" }
    @{ docId = "bienes"; sectionId = "tradicion" }
  )
  "eeg-p1-2022-20:C" = @(
    @{ docId = "acto-juridico"; sectionId = "concepto" }
    @{ docId = "acto-juridico"; sectionId = "voluntad-vicios" }
    @{ docId = "acto-juridico"; sectionId = "ineficacia" }
    @{ docId = "acto-juridico"; sectionId = "clasificacion-contratos" }
  )
  "eeg-p1-2022-20:D" = @(
    @{ docId = "bienes"; sectionId = "dominio" }
    @{ docId = "bienes"; sectionId = "tradicion" }
    @{ docId = "bienes"; sectionId = "posesion" }
    @{ docId = "bienes"; sectionId = "acciones-dominio" }
  )
  "eeg-parte1-2020-10:B" = @(
    @{ docId = "acto-juridico"; sectionId = "capacidad" }
    @{ docId = "acto-juridico"; sectionId = "ineficacia" }
    @{ docId = "bienes"; sectionId = "los-bienes" }
    @{ docId = "bienes"; sectionId = "posesion" }
  )
  "eeg-parte1-2020-10:C" = @(
    @{ docId = "acto-juridico"; sectionId = "clasificacion-actos" }
    @{ docId = "acto-juridico"; sectionId = "ineficacia" }
    @{ docId = "bienes"; sectionId = "tradicion" }
    @{ docId = "bienes"; sectionId = "los-bienes" }
  )
  "eeg-parte1-2020-10:D" = @(
    @{ docId = "acto-juridico"; sectionId = "concepto" }
    @{ docId = "acto-juridico"; sectionId = "concepto-contrato" }
    @{ docId = "acto-juridico"; sectionId = "clasificacion-contratos" }
    @{ docId = "bienes"; sectionId = "posesion" }
  )
  "eeg-parte1-2020-20:B" = @(
    @{ docId = "acto-juridico"; sectionId = "voluntad-vicios" }
    @{ docId = "bienes"; sectionId = "dominio" }
    @{ docId = "bienes"; sectionId = "tradicion" }
    @{ docId = "bienes"; sectionId = "posesion-inscrita" }
    @{ docId = "bienes"; sectionId = "reivindicatoria" }
  )
  "eeg-parte1-2020-20:C" = @(
    @{ docId = "acto-juridico"; sectionId = "clasificacion-actos" }
    @{ docId = "acto-juridico"; sectionId = "ineficacia" }
    @{ docId = "bienes"; sectionId = "los-bienes" }
    @{ docId = "bienes"; sectionId = "dominio" }
  )
  "eeg-parte1-2020-20:D" = @(
    @{ docId = "acto-juridico"; sectionId = "voluntad-vicios" }
    @{ docId = "acto-juridico"; sectionId = "clasificacion-contratos" }
    @{ docId = "acto-juridico"; sectionId = "concepto-contrato" }
    @{ docId = "bienes"; sectionId = "los-bienes" }
  )
  "eeg-parte1-2021-10:B" = @(
    @{ docId = "bienes"; sectionId = "tradicion" }
    @{ docId = "bienes"; sectionId = "posesion-inscrita" }
    @{ docId = "bienes"; sectionId = "prescripcion" }
    @{ docId = "bienes"; sectionId = "los-bienes" }
    @{ docId = "bienes"; sectionId = "acciones-dominio" }
  )
  "eeg-parte1-2021-10:C" = @(
    @{ docId = "acto-juridico"; sectionId = "clasificacion-actos" }
    @{ docId = "acto-juridico"; sectionId = "ineficacia" }
    @{ docId = "bienes"; sectionId = "posesion" }
    @{ docId = "bienes"; sectionId = "acciones-dominio" }
  )
  "eeg-parte1-2021-10:D" = @(
    @{ docId = "acto-juridico"; sectionId = "causa" }
    @{ docId = "acto-juridico"; sectionId = "ineficacia" }
    @{ docId = "acto-juridico"; sectionId = "capacidad" }
    @{ docId = "bienes"; sectionId = "dominio" }
    @{ docId = "bienes"; sectionId = "tradicion" }
  )
  "eeg-p2-2021-20:G" = @(
    @{ docId = "reglas-comunes"; sectionId = "comparecencia" }
    @{ docId = "reglas-comunes"; sectionId = "notificaciones" }
    @{ docId = "juicio-ordinario"; sectionId = "retiro-modificacion-desistimiento" }
    @{ docId = "reglas-comunes"; sectionId = "actuaciones" }
  )
  "eeg-p2-2021-20:H" = @(
    @{ docId = "juicio-ordinario"; sectionId = "emplazamiento" }
    @{ docId = "juicio-ordinario"; sectionId = "defensa-demandado" }
    @{ docId = "juicio-ordinario"; sectionId = "medios-prueba" }
    @{ docId = "reglas-comunes"; sectionId = "plazos" }
  )
  "eeg-p2-2022-10:G" = @(
    @{ docId = "reglas-comunes"; sectionId = "notificaciones" }
    @{ docId = "reglas-comunes"; sectionId = "comparecencia" }
    @{ docId = "reglas-comunes"; sectionId = "plazos" }
    @{ docId = "juicio-ordinario"; sectionId = "estructura" }
  )
  "eeg-p2-2022-10:H" = @(
    @{ docId = "juicio-ordinario"; sectionId = "estructura" }
    @{ docId = "juicio-ordinario"; sectionId = "defensa-demandado" }
    @{ docId = "reglas-comunes"; sectionId = "comparecencia" }
    @{ docId = "juicio-ordinario"; sectionId = "medios-prueba" }
  )
  "eeg-p2-2022-20:G" = @(
    @{ docId = "juicio-ordinario"; sectionId = "defensa-demandado" }
    @{ docId = "reglas-comunes"; sectionId = "plazos" }
    @{ docId = "juicio-ordinario"; sectionId = "posteriores-prueba" }
    @{ docId = "juicio-ordinario"; sectionId = "estructura" }
  )
  "eeg-p2-2022-20:H" = @(
    @{ docId = "reglas-comunes"; sectionId = "actuaciones" }
    @{ docId = "reglas-comunes"; sectionId = "notificaciones" }
    @{ docId = "juicio-ordinario"; sectionId = "medios-prueba" }
    @{ docId = "reglas-comunes"; sectionId = "incidentes" }
  )
  "eeg-parte2-2020-10:G" = @(
    @{ docId = "procesal-organico"; sectionId = "competencia" }
    @{ docId = "reglas-comunes"; sectionId = "comparecencia" }
    @{ docId = "reglas-comunes"; sectionId = "notificaciones" }
    @{ docId = "juicio-ordinario"; sectionId = "retiro-modificacion-desistimiento" }
  )
  "eeg-parte2-2020-20:G" = @(
    @{ docId = "reglas-comunes"; sectionId = "comparecencia" }
    @{ docId = "reglas-comunes"; sectionId = "plazos" }
    @{ docId = "juicio-ordinario"; sectionId = "estructura" }
    @{ docId = "reglas-comunes"; sectionId = "notificaciones" }
  )
  "eeg-parte2-2021-10:G" = @(
    @{ docId = "reglas-comunes"; sectionId = "comparecencia" }
    @{ docId = "juicio-ordinario"; sectionId = "emplazamiento" }
    @{ docId = "reglas-comunes"; sectionId = "notificaciones" }
    @{ docId = "juicio-ordinario"; sectionId = "retiro-modificacion-desistimiento" }
  )
  "diagnostica-seminario:B" = @(
    @{ docId = "reglas-comunes"; sectionId = "medidas-prejudiciales" }
    @{ docId = "reglas-comunes"; sectionId = "medidas-precautorias" }
    @{ docId = "reglas-comunes"; sectionId = "notificaciones" }
    @{ docId = "reglas-comunes"; sectionId = "plazos" }
    @{ docId = "juicio-ordinario"; sectionId = "defensa-demandado" }
  )
  "eeg-p2-2022-10:F" = @(
    @{ docId = "acto-juridico"; sectionId = "concepto-contrato" }
    @{ docId = "acto-juridico"; sectionId = "clasificacion-contratos" }
    @{ docId = "procesal-organico"; sectionId = "competencia" }
    @{ docId = "juicio-ordinario"; sectionId = "defensa-demandado" }
    @{ docId = "reglas-comunes"; sectionId = "actuaciones" }
  )
  "eeg-p2-2022-20:E" = @(
    @{ docId = "acto-juridico"; sectionId = "concepto-contrato" }
    @{ docId = "acto-juridico"; sectionId = "clasificacion-contratos" }
    @{ docId = "procesal-organico"; sectionId = "competencia" }
    @{ docId = "juicio-ordinario"; sectionId = "estructura" }
    @{ docId = "juicio-ordinario"; sectionId = "retiro-modificacion-desistimiento" }
  )
  "eeg-p2-2022-20:F" = @(
    @{ docId = "acto-juridico"; sectionId = "concepto-contrato" }
    @{ docId = "acto-juridico"; sectionId = "ineficacia" }
    @{ docId = "juicio-ordinario"; sectionId = "estructura" }
    @{ docId = "juicio-ordinario"; sectionId = "retiro-modificacion-desistimiento" }
    @{ docId = "reglas-comunes"; sectionId = "incidentes" }
  )
  "eeg-parte2-2020-10:F" = @(
    @{ docId = "acto-juridico"; sectionId = "concepto-contrato" }
    @{ docId = "procesal-organico"; sectionId = "metodos-solucion" }
    @{ docId = "procesal-organico"; sectionId = "competencia" }
    @{ docId = "reglas-comunes"; sectionId = "notificaciones" }
    @{ docId = "juicio-ordinario"; sectionId = "estructura" }
  )
  "eeg-parte2-2020-20:F" = @(
    @{ docId = "acto-juridico"; sectionId = "concepto-contrato" }
    @{ docId = "procesal-organico"; sectionId = "competencia" }
    @{ docId = "procesal-organico"; sectionId = "arbitros" }
    @{ docId = "procesal-organico"; sectionId = "jurisdiccion" }
    @{ docId = "juicio-ordinario"; sectionId = "estructura" }
  )
  "eeg-parte2-2021-10:F" = @(
    @{ docId = "acto-juridico"; sectionId = "voluntad-vicios" }
    @{ docId = "acto-juridico"; sectionId = "ineficacia" }
    @{ docId = "procesal-organico"; sectionId = "competencia" }
    @{ docId = "procesal-organico"; sectionId = "arbitros" }
    @{ docId = "juicio-ordinario"; sectionId = "estructura" }
  )
}

$civilCases = Build-QuizCases -AreaKey "civil" -Sources $civilSources -StudyRefs $caseStudyRefs -ManualCorrectKeys $manualCorrectKeys
$procesalCases = Build-QuizCases -AreaKey "procesal" -Sources $procesalSources -StudyRefs $caseStudyRefs -ManualCorrectKeys $manualCorrectKeys
$conjuntoCases = Build-QuizCases -AreaKey "conjunto" -Sources $conjuntoSources -StudyRefs $caseStudyRefs -ManualCorrectKeys $manualCorrectKeys

$quizData = [PSCustomObject]@{
  generatedAt = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss")
  civil = [PSCustomObject]@{
    title = "Civil"
    description = "Quizz de civil armado desde las pautas y evaluaciones complementarias."
    cases = $civilCases
  }
  procesal = [PSCustomObject]@{
    title = "Procesal"
    description = "Quizz de procesal con competencia, comparecencia, notificaciones, plazos, prueba y estructura del juicio ordinario."
    cases = $procesalCases
  }
  conjunto = [PSCustomObject]@{
    title = "Conjunto"
    description = "Casos puente donde los hechos civiles se cruzan con la tramitación procesal para estudiar ambas capas a la vez."
    cases = $conjuntoCases
  }
}

$json = $quizData | ConvertTo-Json -Depth 10
$content = "window.QUIZ_DATA = $json;`n"
Set-Content -Path $outputPath -Value $content -Encoding UTF8

$civilQuestions = ($civilCases | ForEach-Object { $_.questions.Count } | Measure-Object -Sum).Sum
$procesalQuestions = ($procesalCases | ForEach-Object { $_.questions.Count } | Measure-Object -Sum).Sum
$conjuntoQuestions = ($conjuntoCases | ForEach-Object { $_.questions.Count } | Measure-Object -Sum).Sum

Write-Host "Civil cases:" $civilCases.Count
Write-Host "Civil questions:" $civilQuestions
Write-Host "Procesal cases:" $procesalCases.Count
Write-Host "Procesal questions:" $procesalQuestions
Write-Host "Conjunto cases:" $conjuntoCases.Count
Write-Host "Conjunto questions:" $conjuntoQuestions
Write-Host "Generated:" $outputPath
