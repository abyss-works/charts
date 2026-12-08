# abyss-works Helm Charts

Shared Helm chart monorepo for `abyss-works` services.

## Repository Structure

```text
charts/
  <chart-name>/
    Chart.yaml
    values.yaml
    values.schema.json
    templates/
    examples/
```

Each chart lives under `charts/<chart-name>/` (for example, `charts/abyss-app/`).

## Release Tag Convention

Charts are versioned independently using per-chart Git tags:

```text
<chart-name>-vX.Y.Z
```

Example: `abyss-app-v0.2.0`

### `0.x` Versioning Policy

- `0.(Y+1).0`: Breaking changes or adding a new resource module.
- `0.Y.(Z+1)`: Backward-compatible label, field, or bug-fix updates.

## Key Defaults & Behavior (`abyss-app`)

### `null` (Default) vs `{}` (Disable) for Map Fields

To avoid Helm deep-merge collisions when overriding structured Kubernetes maps, the following fields default to `null` in `values.yaml`:

- `nodeSelector` (default when `null`: `{ kubernetes.io/hostname: oci-node }`)
- `lifecycle` (default when `null`: `preStop` `sleep 5`)
- `readinessProbe` (default when `null`: HTTP GET `/api/health` on `service.targetPort`)
- `livenessProbe` (default when `null`: TCP socket on `service.targetPort`)
- `database.cnpg.nodeSelector` (default when `null`: `{ kubernetes.io/hostname: oci-node }`)

Rules:
- Omit the key or set `null` to use the chart default.
- Set a custom map to replace the default cleanly without deep-merging leftover keys.
- Set `{}` to disable and omit the block completely (also supported on `extraWorkloads.<name>` and `cronJobs.<name>` overrides).

### Namespace Protection

- `namespace.create` defaults to `true`; set `false` if the Namespace is managed externally.
- `namespace.prune` defaults to `false`, which adds `argocd.argoproj.io/sync-options: Prune=false` and `helm.sh/resource-policy: keep` to protect the Namespace from accidental pruning. Set `namespace.prune: true` to omit these annotations.

### CNPG Backups (Opt-In)

- `database.cnpg.barman.enabled` and `database.cnpg.backup.enabled` both default to `false`. Enable them explicitly in environments where Barman Cloud object storage and `ScheduledBackup` are configured.

### CronJob Defaults

- Default HTTP-trigger CronJobs (`curlimages/curl:8.11.1`) run with `podSecurityContext` `runAsNonRoot: true`, `runAsUser: 100`, `runAsGroup: 101` (`curl_user`), and `seccompProfile.type: RuntimeDefault`.
- `activeDeadlineSeconds` defaults to `timeoutSeconds + 60` for default curl jobs unless explicitly set (set `0` to omit).

### Workload Extensions (`annotations`, `initContainers`, `topologySpreadConstraints`)

- `annotations` (and `extraWorkloads.<name>.annotations`): Optional string map rendered into Deployment `metadata.annotations` (for example, `secrets.infisical.com/auto-reload: "true"`).
- `initContainers` (and `extraWorkloads.<name>.initContainers`): Optional list of Kubernetes `Container` objects rendered into `spec.template.spec.initContainers`.
- `topologySpreadConstraints` (and `extraWorkloads.<name>.topologySpreadConstraints`): Optional list of Kubernetes `TopologySpreadConstraint` objects rendered into `spec.template.spec.topologySpreadConstraints`.

### Same-Namespace NetworkPolicy

- `networkPolicy.sameNamespace.enabled` defaults to `true`, rendering a `<app>-same-namespace` `NetworkPolicy` that allows intra-namespace Ingress and Egress across all pods in the release namespace (`podSelector: {}`).
- Set `networkPolicy.sameNamespace.enabled: false` to omit this `NetworkPolicy`. Setting `networkPolicy`, `networkPolicy.sameNamespace`, or `networkPolicy.sameNamespace.enabled` to `null` preserves the default (`true`).

## Pod Role Labels (`abyss-app`)

`abyss-app` applies standardized pod labels for workload classification and network policy targeting without altering immutable Deployment selectors:

| Workload | `app.kubernetes.io/component` | `abyssworks.dev/db-client: "true"` |
| --- | --- | --- |
| Primary Deployment | `app` | Applied when `dbClient: true`, or when `dbClient` is unset (`null`) and `database.cnpg.enabled: true` |
| `extraWorkloads.<name>` | `<entry>.component` (default `extra`) | Applied only when `<entry>.dbClient: true` (default `false`) |
| `cronJobs.<name>` | `cronjob` | Applied only when `<entry>.dbClient: true` (default `false`) |

- `podLabels` (`podLabels`, `extraWorkloads.<name>.podLabels`, `cronJobs.<name>.podLabels`) can add custom pod labels or override default role/DB labels.
- Immutable selector labels (`selectorLabels` on the primary Deployment, `app: <app>-<name>` on `extraWorkloads`) are never overwritten.

## Argo CD Multi-Source Usage

Consume a pinned chart release alongside app-specific values files using Argo CD `spec.sources`:

```yaml
apiVersion: argoproj.io/v1alpha1
kind: Application
metadata:
  name: my-app-preview
  namespace: argocd
spec:
  project: my-app
  destination:
    server: https://kubernetes.default.svc
    namespace: my-app-preview
  sources:
    - repoURL: https://github.com/abyss-works/charts
      path: charts/abyss-app
      targetRevision: abyss-app-v0.2.0
      helm:
        valueFiles:
          - $values/k8s/values-preview.yaml
    - repoURL: https://github.com/abyss-works/my-app
      targetRevision: dev
      ref: values
```

Standard environment names are `prod` (`main` branch, `values-prod.yaml`) and `preview` (`dev` branch, `values-preview.yaml`).

## Local Validation

```sh
helm lint --strict charts/abyss-app
helm template my-app charts/abyss-app -f charts/abyss-app/examples/values-hamsudoku-preview.yaml \
  | kubeconform -strict -ignore-missing-schemas -summary
```
