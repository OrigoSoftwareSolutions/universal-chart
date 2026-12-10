{{- define "helpers.container.render" -}}
  {{- $ := .context -}}
  {{- $name := .name -}}
  {{- $c := .value -}}
  {{- $enableHealthCheck := .enableHealthCheckShorthand -}}
  {{- $enableMapPorts := .enableMapPorts -}}
  {{- $useDefaultImage := .useDefaultImage -}}
  {{- $workloadName := .workloadName | default .name -}}
  {{- $workloadContainerSecurityContext := .workloadContainerSecurityContext -}}
  {{- $workloadHealthCheck := .workloadHealthCheck -}}
  {{- $isInitContainer := .isInitContainer | default false -}}
  {{- with $c -}}
    {{- if $useDefaultImage }}
      {{- $image := include "helpers.tplvalues.render" (dict "value" (required (printf "Workload: .image is required.") .image) "context" $) -}}
      {{- $hasEmbeddedTag := regexMatch "^([^/]+/)*[^/:]+:[^/]+$" $image -}}
      {{- if and (not .imageTag) $hasEmbeddedTag }}
  image: {{ $image }}
      {{- else if .imageTag }}
  image: {{ $image }}:{{ include "helpers.tplvalues.render" (dict "value" .imageTag "context" $) }}
      {{- else }}
  image: {{ $image }}
      {{- end }}
    {{- else }}
      {{- $image := include "helpers.tplvalues.render" (dict "value" (required "Explicit containers[] and initContainers[] entries must set image" .image) "context" $) -}}
      {{- $hasEmbeddedTag := regexMatch "^([^/]+/)*[^/:]+:[^/]+$" $image -}}
      {{- if and (not .imageTag) $hasEmbeddedTag }}
  image: {{ $image }}
      {{- else if .imageTag }}
  image: {{ $image }}:{{ include "helpers.tplvalues.render" (dict "value" .imageTag "context" $) }}
      {{- else }}
  image: {{ $image }}
      {{- end }}
    {{- end }}
  imagePullPolicy: {{ include "helpers.tplvalues.render" (dict "value" (.imagePullPolicy | default $.Values.defaultImagePullPolicy) "context" $) }}
    {{- /* Init containers only: `Always` makes a native sidecar (starts before, and keeps running beside, the main containers). */ -}}
    {{- if and $isInitContainer .restartPolicy }}
  restartPolicy: {{ include "helpers.tplvalues.render" (dict "value" .restartPolicy "context" $) }}
    {{- end }}
    {{- /* Deep-merge container securityContext: workload → container. Each tier overrides previous keys. */ -}}
    {{- $effectiveContainerSecCtx := dict -}}
    {{- with $workloadContainerSecurityContext }}{{ $effectiveContainerSecCtx = mustMergeOverwrite $effectiveContainerSecCtx (deepCopy .) }}{{ end -}}
    {{- with .securityContext }}{{ $effectiveContainerSecCtx = mustMergeOverwrite $effectiveContainerSecCtx (deepCopy .) }}{{ end -}}
    {{- if $effectiveContainerSecCtx }}
  securityContext: {{- include "helpers.tplvalues.render" (dict "value" $effectiveContainerSecCtx "context" $) | nindent 4 }}
    {{- end }}
    {{- if and $.Values.diagnosticMode.enabled (not $isInitContainer) }}
  args: {{- include "helpers.tplvalues.render" ( dict "value" $.Values.diagnosticMode.args "context" $) | nindent 2 }}
    {{- else if .args }}
  args: {{- include "helpers.tplvalues.render" ( dict "value" .args "context" $) | nindent 2 }}
    {{- end }}
    {{- if and $.Values.diagnosticMode.enabled (not $isInitContainer) }}
  command: {{- include "helpers.tplvalues.render" ( dict "value" $.Values.diagnosticMode.command "context" $) | nindent 2 }}
    {{- else if .command }}
  command: {{- include "helpers.tplvalues.render" ( dict "value" .command "context" $) | nindent 2 }}
    {{- end }}
    {{- with .env }}
  env: {{- include "helpers.tplvalues.render" (dict "value" . "context" $) | nindent 2 }}
    {{- end }}
    {{- with .envFrom }}
  envFrom: {{- include "helpers.tplvalues.render" (dict "value" . "context" $) | nindent 2 }}
    {{- end }}
    {{- if and $enableMapPorts (kindIs "map" .ports) }}
  ports: {{- include "helpers.workload.singleContainerPorts" .ports | trim | nindent 2 }}
    {{- else }}
      {{- with .ports }}
  ports: {{- include "helpers.tplvalues.render" ( dict "value" . "context" $) | nindent 2 }}
      {{- end }}
    {{- end }}
    {{- if .lifecycle }}
  lifecycle: {{- include "helpers.tplvalues.render" ( dict "value" .lifecycle "context" $) | nindent 4 }}
    {{- end }}
    {{- if not $.Values.diagnosticMode.enabled }}
      {{- $effectiveHealthCheck := "" -}}
      {{- if and $enableHealthCheck .healthCheck }}{{ $effectiveHealthCheck = .healthCheck }}{{ end -}}
      {{- $hasOwnProbe := or .startupProbe .livenessProbe .readinessProbe -}}
      {{- if and (not $effectiveHealthCheck) (not $hasOwnProbe) (not $isInitContainer) $workloadHealthCheck }}{{ $effectiveHealthCheck = $workloadHealthCheck }}{{ end -}}
      {{- if $effectiveHealthCheck }}
  startupProbe: {{- include "helpers.workload.healthCheckProbe" (dict "probeType" "startup" "healthCheck" $effectiveHealthCheck) | nindent 4 }}
  livenessProbe: {{- include "helpers.workload.healthCheckProbe" (dict "probeType" "liveness" "healthCheck" $effectiveHealthCheck) | nindent 4 }}
  readinessProbe: {{- include "helpers.workload.healthCheckProbe" (dict "probeType" "readiness" "healthCheck" $effectiveHealthCheck) | nindent 4 }}
      {{- else }}
        {{- with .startupProbe }}
  startupProbe: {{- include "helpers.tplvalues.render" ( dict "value" . "context" $) | nindent 4 }}
        {{- end }}
        {{- with .livenessProbe }}
  livenessProbe: {{- include "helpers.tplvalues.render" ( dict "value" . "context" $) | nindent 4 }}
        {{- end }}
        {{- with .readinessProbe }}
  readinessProbe: {{- include "helpers.tplvalues.render" ( dict "value" . "context" $) | nindent 4 }}
        {{- end }}
      {{- end }}
    {{- end }}
    {{- with .resources }}
  resources: {{- include "helpers.tplvalues.render" ( dict "value" . "context" $) | nindent 4 }}
    {{- end }}
    {{- $vmounts := include "helpers.volumes.renderVolumeMounts" (dict "value" . "context" $) }}
  volumeMounts:{{- if eq (trim $vmounts) "[]" }} []{{- else }}{{ $vmounts | trim | nindent 2 }}{{- end }}
  {{- end -}}
{{- end -}}
