# Helm Chart Skill - Phase IV

## Purpose
This skill provides complete Helm chart layouts for deploying the Todo App (frontend and backend) to Kubernetes/Minikube, including all template files with correct configurations.

---

## Chart Directory Structure

```
helm/
├── todo-frontend/
│   ├── Chart.yaml
│   ├── values.yaml
│   └── templates/
│       ├── _helpers.tpl
│       ├── deployment.yaml
│       ├── service.yaml
│       ├── configmap.yaml
│       ├── ingress.yaml
│       └── secret.yaml          # Template only - apply manually
│
└── todo-backend/
    ├── Chart.yaml
    ├── values.yaml
    └── templates/
        ├── _helpers.tpl
        ├── deployment.yaml
        ├── service.yaml
        ├── configmap.yaml
        ├── ingress.yaml
        └── secret.yaml          # Template only - apply manually
```

---

## Todo Frontend Chart

### Chart.yaml

```yaml
apiVersion: v2
name: todo-frontend
description: A Helm chart for Todo App Frontend (Next.js 14)
type: application
version: 0.1.0
appVersion: "1.0.0"
```

### values.yaml

```yaml
# Replica configuration
replicaCount: 1

# Image configuration
image:
  repository: todo-frontend
  tag: latest
  # CRITICAL: Must be Never for local Minikube images
  pullPolicy: Never

# Service configuration
service:
  type: ClusterIP
  port: 80
  targetPort: 3000

# Ingress configuration
ingress:
  enabled: true
  className: nginx
  annotations: {}
  hosts:
    - host: todo.local
      paths:
        - path: /
          pathType: Prefix

# Resource limits
resources:
  limits:
    cpu: 500m
    memory: 512Mi
  requests:
    cpu: 100m
    memory: 128Mi

# ConfigMap values
config:
  # Uses Kubernetes cluster DNS to reach backend service
  apiUrl: "http://todo-backend:8000"

# Pod configuration
nodeSelector: {}
tolerations: []
affinity: {}
```

### templates/_helpers.tpl

```yaml
{{/*
Expand the name of the chart.
*/}}
{{- define "todo-frontend.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Create a default fully qualified app name.
*/}}
{{- define "todo-frontend.fullname" -}}
{{- if .Values.fullnameOverride }}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- $name := default .Chart.Name .Values.nameOverride }}
{{- if contains $name .Release.Name }}
{{- .Release.Name | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end }}
{{- end }}

{{/*
Create chart name and version as used by the chart label.
*/}}
{{- define "todo-frontend.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Common labels
*/}}
{{- define "todo-frontend.labels" -}}
helm.sh/chart: {{ include "todo-frontend.chart" . }}
{{ include "todo-frontend.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{/*
Selector labels
*/}}
{{- define "todo-frontend.selectorLabels" -}}
app.kubernetes.io/name: {{ include "todo-frontend.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}
```

### templates/deployment.yaml

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: {{ include "todo-frontend.fullname" . }}
  labels:
    {{- include "todo-frontend.labels" . | nindent 4 }}
spec:
  replicas: {{ .Values.replicaCount }}
  selector:
    matchLabels:
      {{- include "todo-frontend.selectorLabels" . | nindent 6 }}
  template:
    metadata:
      labels:
        {{- include "todo-frontend.selectorLabels" . | nindent 8 }}
    spec:
      containers:
        - name: {{ .Chart.Name }}
          image: "{{ .Values.image.repository }}:{{ .Values.image.tag }}"
          # CRITICAL: imagePullPolicy must be Never for local Minikube images
          imagePullPolicy: {{ .Values.image.pullPolicy }}
          ports:
            - name: http
              containerPort: {{ .Values.service.targetPort }}
              protocol: TCP
          envFrom:
            - configMapRef:
                name: {{ include "todo-frontend.fullname" . }}-config
          livenessProbe:
            httpGet:
              path: /
              port: http
            initialDelaySeconds: 10
            periodSeconds: 10
          readinessProbe:
            httpGet:
              path: /
              port: http
            initialDelaySeconds: 5
            periodSeconds: 5
          resources:
            {{- toYaml .Values.resources | nindent 12 }}
      {{- with .Values.nodeSelector }}
      nodeSelector:
        {{- toYaml . | nindent 8 }}
      {{- end }}
      {{- with .Values.affinity }}
      affinity:
        {{- toYaml . | nindent 8 }}
      {{- end }}
      {{- with .Values.tolerations }}
      tolerations:
        {{- toYaml . | nindent 8 }}
      {{- end }}
```

### templates/service.yaml

```yaml
apiVersion: v1
kind: Service
metadata:
  name: {{ include "todo-frontend.fullname" . }}
  labels:
    {{- include "todo-frontend.labels" . | nindent 4 }}
spec:
  type: {{ .Values.service.type }}
  ports:
    - port: {{ .Values.service.port }}
      targetPort: {{ .Values.service.targetPort }}
      protocol: TCP
      name: http
  selector:
    {{- include "todo-frontend.selectorLabels" . | nindent 4 }}
```

### templates/configmap.yaml

```yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: {{ include "todo-frontend.fullname" . }}-config
  labels:
    {{- include "todo-frontend.labels" . | nindent 4 }}
data:
  # NEXT_PUBLIC_API_URL uses Kubernetes cluster DNS
  # Format: http://<service-name>.<namespace>.svc.cluster.local:<port>
  # Simplified: http://<service-name>:<port> (same namespace)
  NEXT_PUBLIC_API_URL: {{ .Values.config.apiUrl | quote }}
```

### templates/ingress.yaml

```yaml
{{- if .Values.ingress.enabled -}}
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: {{ include "todo-frontend.fullname" . }}
  labels:
    {{- include "todo-frontend.labels" . | nindent 4 }}
  {{- with .Values.ingress.annotations }}
  annotations:
    {{- toYaml . | nindent 4 }}
  {{- end }}
spec:
  {{- if .Values.ingress.className }}
  ingressClassName: {{ .Values.ingress.className }}
  {{- end }}
  rules:
    {{- range .Values.ingress.hosts }}
    - host: {{ .host | quote }}
      http:
        paths:
          {{- range .paths }}
          - path: {{ .path }}
            pathType: {{ .pathType }}
            backend:
              service:
                name: {{ include "todo-frontend.fullname" $ }}
                port:
                  number: {{ $.Values.service.port }}
          {{- end }}
    {{- end }}
{{- end }}
```

### templates/secret.yaml (Comment Template Only)

```yaml
# =============================================================================
# SECRET TEMPLATE - DO NOT COMMIT REAL SECRETS
# =============================================================================
# Secrets should be created manually or via external secrets management.
#
# To create secrets manually:
#
# kubectl create secret generic todo-frontend-secret \
#   --from-literal=SOME_SECRET_KEY=your-secret-value
#
# Or apply from a file (not committed to git):
#
# apiVersion: v1
# kind: Secret
# metadata:
#   name: {{ include "todo-frontend.fullname" . }}-secret
# type: Opaque
# stringData:
#   SOME_SECRET_KEY: "your-secret-value"
#
# =============================================================================
```

---

## Todo Backend Chart

### Chart.yaml

```yaml
apiVersion: v2
name: todo-backend
description: A Helm chart for Todo App Backend (FastAPI)
type: application
version: 0.1.0
appVersion: "1.0.0"
```

### values.yaml

```yaml
# Replica configuration
replicaCount: 1

# Image configuration
image:
  repository: todo-backend
  tag: latest
  # CRITICAL: Must be Never for local Minikube images
  pullPolicy: Never

# Service configuration
service:
  type: ClusterIP
  port: 8000
  targetPort: 8000

# Ingress configuration
ingress:
  enabled: true
  className: nginx
  annotations:
    # Rewrite /api/* to /* for backend
    nginx.ingress.kubernetes.io/rewrite-target: /$2
  hosts:
    - host: todo.local
      paths:
        - path: /api(/|$)(.*)
          pathType: ImplementationSpecific

# Resource limits
resources:
  limits:
    cpu: 500m
    memory: 512Mi
  requests:
    cpu: 100m
    memory: 128Mi

# ConfigMap values
config:
  databaseUrl: "sqlite:///./todo_app.db"
  environment: "production"
  logLevel: "info"
  corsOrigins: "http://todo.local,http://localhost:3000"

# Pod configuration
nodeSelector: {}
tolerations: []
affinity: {}
```

### templates/_helpers.tpl

```yaml
{{/*
Expand the name of the chart.
*/}}
{{- define "todo-backend.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Create a default fully qualified app name.
*/}}
{{- define "todo-backend.fullname" -}}
{{- if .Values.fullnameOverride }}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- $name := default .Chart.Name .Values.nameOverride }}
{{- if contains $name .Release.Name }}
{{- .Release.Name | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end }}
{{- end }}

{{/*
Create chart name and version as used by the chart label.
*/}}
{{- define "todo-backend.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Common labels
*/}}
{{- define "todo-backend.labels" -}}
helm.sh/chart: {{ include "todo-backend.chart" . }}
{{ include "todo-backend.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{/*
Selector labels
*/}}
{{- define "todo-backend.selectorLabels" -}}
app.kubernetes.io/name: {{ include "todo-backend.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}
```

### templates/deployment.yaml

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: {{ include "todo-backend.fullname" . }}
  labels:
    {{- include "todo-backend.labels" . | nindent 4 }}
spec:
  replicas: {{ .Values.replicaCount }}
  selector:
    matchLabels:
      {{- include "todo-backend.selectorLabels" . | nindent 6 }}
  template:
    metadata:
      labels:
        {{- include "todo-backend.selectorLabels" . | nindent 8 }}
    spec:
      containers:
        - name: {{ .Chart.Name }}
          image: "{{ .Values.image.repository }}:{{ .Values.image.tag }}"
          # CRITICAL: imagePullPolicy must be Never for local Minikube images
          imagePullPolicy: {{ .Values.image.pullPolicy }}
          ports:
            - name: http
              containerPort: {{ .Values.service.targetPort }}
              protocol: TCP
          envFrom:
            - configMapRef:
                name: {{ include "todo-backend.fullname" . }}-config
          # Mount secrets if they exist
          # - secretRef:
          #     name: {{ include "todo-backend.fullname" . }}-secret
          livenessProbe:
            httpGet:
              path: /health
              port: http
            initialDelaySeconds: 15
            periodSeconds: 20
          readinessProbe:
            httpGet:
              path: /health
              port: http
            initialDelaySeconds: 5
            periodSeconds: 10
          resources:
            {{- toYaml .Values.resources | nindent 12 }}
      {{- with .Values.nodeSelector }}
      nodeSelector:
        {{- toYaml . | nindent 8 }}
      {{- end }}
      {{- with .Values.affinity }}
      affinity:
        {{- toYaml . | nindent 8 }}
      {{- end }}
      {{- with .Values.tolerations }}
      tolerations:
        {{- toYaml . | nindent 8 }}
      {{- end }}
```

### templates/service.yaml

```yaml
apiVersion: v1
kind: Service
metadata:
  name: {{ include "todo-backend.fullname" . }}
  labels:
    {{- include "todo-backend.labels" . | nindent 4 }}
spec:
  type: {{ .Values.service.type }}
  ports:
    - port: {{ .Values.service.port }}
      targetPort: {{ .Values.service.targetPort }}
      protocol: TCP
      name: http
  selector:
    {{- include "todo-backend.selectorLabels" . | nindent 4 }}
```

### templates/configmap.yaml

```yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: {{ include "todo-backend.fullname" . }}-config
  labels:
    {{- include "todo-backend.labels" . | nindent 4 }}
data:
  DATABASE_URL: {{ .Values.config.databaseUrl | quote }}
  ENVIRONMENT: {{ .Values.config.environment | quote }}
  LOG_LEVEL: {{ .Values.config.logLevel | quote }}
  CORS_ORIGINS: {{ .Values.config.corsOrigins | quote }}
```

### templates/ingress.yaml

```yaml
{{- if .Values.ingress.enabled -}}
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: {{ include "todo-backend.fullname" . }}
  labels:
    {{- include "todo-backend.labels" . | nindent 4 }}
  {{- with .Values.ingress.annotations }}
  annotations:
    {{- toYaml . | nindent 4 }}
  {{- end }}
spec:
  {{- if .Values.ingress.className }}
  ingressClassName: {{ .Values.ingress.className }}
  {{- end }}
  rules:
    {{- range .Values.ingress.hosts }}
    - host: {{ .host | quote }}
      http:
        paths:
          {{- range .paths }}
          - path: {{ .path }}
            pathType: {{ .pathType }}
            backend:
              service:
                name: {{ include "todo-backend.fullname" $ }}
                port:
                  number: {{ $.Values.service.port }}
          {{- end }}
    {{- end }}
{{- end }}
```

### templates/secret.yaml (Comment Template Only)

```yaml
# =============================================================================
# SECRET TEMPLATE - DO NOT COMMIT REAL SECRETS
# =============================================================================
# Secrets should be created manually or via external secrets management.
#
# Required secrets for backend:
# - JWT_SECRET: Secret key for JWT token signing
# - DATABASE_PASSWORD: If using external database
#
# To create secrets manually:
#
# kubectl create secret generic todo-backend-secret \
#   --from-literal=JWT_SECRET=your-super-secret-jwt-key \
#   --from-literal=DATABASE_PASSWORD=your-db-password
#
# Or apply from a file (not committed to git):
#
# apiVersion: v1
# kind: Secret
# metadata:
#   name: {{ include "todo-backend.fullname" . }}-secret
# type: Opaque
# stringData:
#   JWT_SECRET: "your-super-secret-jwt-key"
#   DATABASE_PASSWORD: "your-db-password"
#
# =============================================================================
```

---

## Combined Ingress (Alternative)

If you prefer a single Ingress resource routing both frontend and backend:

```yaml
# helm/todo-ingress/templates/ingress.yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: todo-app-ingress
  annotations:
    nginx.ingress.kubernetes.io/rewrite-target: /$2
spec:
  ingressClassName: nginx
  rules:
    - host: todo.local
      http:
        paths:
          # Frontend: / routes to frontend service
          - path: /()(.*)
            pathType: ImplementationSpecific
            backend:
              service:
                name: todo-frontend
                port:
                  number: 80
          # Backend: /api/* routes to backend service
          - path: /api(/|$)(.*)
            pathType: ImplementationSpecific
            backend:
              service:
                name: todo-backend
                port:
                  number: 8000
```

---

## values.yaml Patterns

### Override Image Tag for Different Environments

```yaml
# values-dev.yaml
image:
  tag: dev-latest

# values-prod.yaml
image:
  tag: v1.0.0
```

### Enable/Disable Ingress

```yaml
# Disable ingress (use port-forward instead)
ingress:
  enabled: false
```

### Custom Resource Limits

```yaml
resources:
  limits:
    cpu: 1000m
    memory: 1Gi
  requests:
    cpu: 200m
    memory: 256Mi
```

---

## Helm Template Validation Commands

### Validate Chart Syntax

```bash
# Lint the chart for errors
helm lint ./helm/todo-frontend
helm lint ./helm/todo-backend

# Expected output: "1 chart(s) linted, 0 chart(s) failed"
```

### Render Templates Locally (Dry Run)

```bash
# Render frontend templates to stdout
helm template todo-frontend ./helm/todo-frontend

# Render backend templates to stdout
helm template todo-backend ./helm/todo-backend

# Render with custom values
helm template todo-frontend ./helm/todo-frontend -f values-dev.yaml
```

### Validate Against Kubernetes API

```bash
# Dry run against cluster (checks API compatibility)
helm install todo-frontend ./helm/todo-frontend --dry-run --debug
helm install todo-backend ./helm/todo-backend --dry-run --debug
```

### Check Rendered YAML Validity

```bash
# Render and validate with kubectl
helm template todo-frontend ./helm/todo-frontend | kubectl apply --dry-run=client -f -
helm template todo-backend ./helm/todo-backend | kubectl apply --dry-run=client -f -
```

---

## Installation Commands

```bash
# Install frontend chart
helm install todo-frontend ./helm/todo-frontend

# Install backend chart
helm install todo-backend ./helm/todo-backend

# Install with custom values
helm install todo-frontend ./helm/todo-frontend -f custom-values.yaml

# Upgrade existing release
helm upgrade todo-frontend ./helm/todo-frontend

# Uninstall
helm uninstall todo-frontend
helm uninstall todo-backend
```

---

## Checklist Before Deploying

- [ ] `helm lint` passes for both charts
- [ ] `helm template` renders without errors
- [ ] `imagePullPolicy: Never` is set (for Minikube local images)
- [ ] ConfigMap has correct `NEXT_PUBLIC_API_URL` using cluster DNS
- [ ] Backend Ingress has `/api` path with rewrite annotation
- [ ] Secrets are created manually (not in chart)
- [ ] Resource limits are appropriate for your cluster
- [ ] `helm install --dry-run` succeeds against cluster
