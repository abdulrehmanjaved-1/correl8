# Upgrading an existing install

`python -m core.upgrade` is the one thing that changes Correl8's database schema. It runs as the database owner (the `POSTGRES_*` settings, or `--database-url`), holds a lock so only one copy runs at a time, and prints one JSON line.

The app logs in as `correl8_app`, which reads and writes rows and cannot create objects in the `public` schema. Revision `0023_runtime_role_no_create` removes that grant. Anything of your own that creates objects as `correl8_app` now gets `permission denied for schema public`; give it its own role. A `public` schema that still grants `CREATE` to `PUBLIC` (a database first created on PostgreSQL 14 or older) leaves `correl8_app` able to create through `PUBLIC`. `--check` lists that as drift on `schema public`, and `REVOKE CREATE ON SCHEMA public FROM PUBLIC` closes it.

```bash
python -m core.upgrade --check                    # report only; writes nothing
python -m core.upgrade --restore-point <id>       # apply, naming the restore point just taken
```

Instead of a restore point you can set `CORREL8_UPGRADE_ACK_VERSION` to this release's version and `CORREL8_UPGRADE_ACK_REASON` to why you are going ahead without one. Each run that applies or refuses is appended to `$CORREL8_UPGRADE_DIR/history.jsonl`.

## Compose, the desktop app, and start.sh

`docker compose up`, the desktop stack, and `./start.sh` (and `scripts/app_up.sh`) run this command for you. It runs once Postgres is healthy and before the API, the daemon, the workers, and the agent processes start. Nothing is served while it runs: that is a maintenance window. Source events are not queued. When the stack is back, pollers re-read their lookback — 60 minutes for Splunk.

The directory is `/var/lib/correl8-upgrade` in Compose and on the desktop (the `upgrade_state` volume), and `~/.correl8-upgrade` for `start.sh`. A pre-upgrade snapshot is taken first and its id is passed in. Set the two acknowledgement variables above to go ahead without one.

A refused upgrade changes nothing and exits non-zero. This install stays down until you fix the cause or reinstall the previous release. The API, daemon, workers, and agent processes are not started.

Rolling back by image tag alone is not the way back. Restore the restore point, using the release that took it, then install the previous release.

Each snapshot, the pre-upgrade one included, is followed by a second one in the same repository, tagged `wrapping-key`, holding only `JWT_SECRET_KEY`; the snapshot's own `.env` has that line removed. A restore keeps the install's `JWT_SECRET_KEY` and falls back to the paired one if the install's does not open the restored key ring (see [compromise recovery](compromise-recovery.md)).

## Helm

The chart runs the command as Jobs of the backend image, logged in as the database owner, with `/var/lib/correl8-upgrade` on a 1Gi PVC that is kept across upgrades and after `helm uninstall`. What stands between an upgrade and a lost database depends on `backups.destination.repo` ([values](../infra/helm/correl8/README.md#scheduled-backups)).

**Backups on.** Set `backups.destination.repo` and the chart takes the backup itself. The apply Job takes a *restore point* (`python -m core.backup pre-upgrade`) after it has stopped the release and before a revision runs, and the post-install Job takes one before it creates the schema. The Job's log names the snapshot: `restore point <id>`. `no restore point due` means none was needed: a restart of the same version, or a valid acknowledgement. The restore point stands in for the acknowledgement, so neither value below is needed. A valid pair still overrides it, skips the snapshot and is recorded in `history.jsonl`. A snapshot that fails or outlasts `backups.restorePointTimeoutSeconds` refuses the upgrade, and the recorded scales come back.

- **What is in it.** The database, the erasure list and the State Directory, verified before the snapshot counts. Bifrost's data and `.env` are not in it. Each snapshot is followed by a second one tagged `wrapping-key`, holding only `JWT_SECRET_KEY` (see above). The upgrade Jobs do not hold that key, so a restore point logs `JWT_SECRET_KEY is not set here; no wrapping-key snapshot`. That is a warning and the restore point still counts; the scheduler pod does hold the key and takes the pair.
- **Durable State Directory.** `stateDirectory.volume` must be a ReadWriteMany claim. The chart refuses to render backups on the default emptyDir, which belongs to one pod: the erasure list and the backup status would reach no other pod, and a restore could not replace what a pod-local directory holds. On the default emptyDir there is no scheduled backup and no restore point, so use the acknowledgement below.
- **Postgres client.** The backend image's `pg_dump` is version 16 and refuses a server of a newer major version (`pg_dump 16 is older than the server (17)`). On such a server the restore point fails, and so does the upgrade, with the scales put back. Move the backend image to a newer client first.
- **Retention.** `backups.destination.keepLast` prunes a local repository only. On `s3:` and other remote repositories retention is yours, set by bucket rules; Correl8 never deletes there.

**Backups off.** Helm takes no Correl8 backup. Instead, set both acknowledgement values on `helm install` and on every `helm upgrade`:

```bash
helm upgrade correl8 infra/helm/correl8 -n correl8 --reuse-values --timeout 30m \
  --set upgrade.acknowledgeVersion=1.0.0 \
  --set upgrade.acknowledgeReason="RDS snapshot correl8-2026-10-22 taken at 09:00"
```

`upgrade.acknowledgeVersion` must equal the chart's `appVersion`, and the backend image must be that version. A value left over from an earlier upgrade (with `--reuse-values`, the previous one) refuses, as does an empty reason. That way each upgrade is acknowledged separately.

**Install.** A post-install Job takes the empty database to head and sets `correl8_app`'s and `correl8_agent`'s passwords. App pods fail their startup check until it finishes, then become Ready. Do not pass `--wait` on the first install. Helm waits for Ready before it runs post-install hooks, so the install would time out.

**Upgrade.** Two pre-upgrade Jobs run before Helm changes any manifest:

1. Weight -10 checks the acknowledgement (not with backups on), then runs `python -m core.upgrade --check`. When it refuses, Helm stops. Nothing has been stopped, and the previous release keeps serving.
2. Weight 0 records the replica count of every Deployment and StatefulSet in the release, and the KEDA pause annotation on their ScaledObjects. Postgres and Redis are left out. It pauses KEDA (`autoscaling.keda.sh/paused-replicas: "0"`) and scales the workloads to 0. That covers the API, daemon, workers, agent processes, MCP runner, Medic and its gateway, pgAdmin and Splunk. An HPA stops acting on a target at 0 replicas, so HPAs are not changed. The Job waits until those pods are gone (`upgrade.stopTimeoutSeconds`), terminates the remaining `correl8_app` sessions in the database, takes the restore point when backups are on, and runs the upgrade. Where the owner is not a superuser (Bitnami, most managed databases), ending another role's session needs `pg_signal_backend`. Without that grant, an upgrade that finds a leftover session refuses and restores. Then Helm applies the new manifests, and the new pods start at head.

From the scale-down until the new pods are Ready, nothing is served. Plan this as a maintenance window and give `--timeout` enough time for it. Source events are not queued. When the release is back, pollers re-read their lookback.

When the upgrade fails:

- **`alembic_version` unchanged.** The Job puts back the replica counts and KEDA annotations it recorded, and exits non-zero. The previous release serves again. A refusal does this.
- **`alembic_version` changed.** A revision has run, so the workloads stay at 0 and KEDA stays paused. With backups on, the Job's log ends by naming the restore point's snapshot id: restore it as [below](#restoring-after-a-failed-upgrade-backups-on), then run `helm rollback`. With backups off, restore your own backup of the database first. Then remove the pause annotation from each ScaledObject; the Job's log prints the `kubectl annotate` command for each one. `helm rollback` does not remove an annotation it never set.

A database with an unrecognised stamp refuses at the weight -10 check, and the previous release keeps serving.

Rotating `AGENT_INTERNAL_TOKEN` is not an upgrade step. Finish that rotation, or undo it completely, before an upgrade or a rollback. A rollback of a chart-rendered Secret restores that revision's value. The procedure is [Rotating AGENT_INTERNAL_TOKEN](agent-internal-token.md).

A rollback restores the pre-upgrade database, so it loses the reservations of erased people's usernames and emails written since. Correl8's restore re-applies the erasures themselves and reserves those names again from the erasure list. With a database backup of your own that is yours to redo.

**Check only.** To see what an upgrade would do, run `--check` once as a Job of the new backend image, logged in as the owner. Do not use `helm upgrade` for this. Without the acknowledgement, a pending upgrade answers `needs_restore_point` and exits 1. With it, the answer is `apply`. For the in-chart Postgres, with release `correl8` in namespace `correl8`:

```bash
kubectl -n correl8 apply -f - <<'EOF'
apiVersion: batch/v1
kind: Job
metadata:
  name: correl8-upgrade-check-only
spec:
  backoffLimit: 0
  ttlSecondsAfterFinished: 3600
  template:
    metadata:
      # The upgrade Jobs' labels, so their NetworkPolicies admit this pod.
      labels:
        app.kubernetes.io/name: correl8-upgrade
        app.kubernetes.io/instance: correl8
        app.kubernetes.io/component: upgrade
    spec:
      restartPolicy: Never
      automountServiceAccountToken: false
      containers:
        - name: check
          image: <your-registry>/correl8-backend:1.0.0   # the release you plan to install
          command: ["python", "-m", "core.upgrade", "--check"]
          env:
            - {name: POSTGRES_HOST, value: correl8-postgres}
            - {name: POSTGRES_DB, value: c8_soc}
            - {name: POSTGRES_USER, value: c8}   # the owner, not correl8_app
            - name: POSTGRES_PASSWORD
              valueFrom: {secretKeyRef: {name: correl8-postgres, key: POSTGRES_PASSWORD}}
            - {name: CORREL8_UPGRADE_ACK_VERSION, value: "1.0.0"}
            - {name: CORREL8_UPGRADE_ACK_REASON, value: "check only"}
EOF
# Exit 0 or 1 both carry the report: wait for either.
until kubectl -n correl8 get job/correl8-upgrade-check-only \
    -o jsonpath='{.status.succeeded}{.status.failed}' | grep -q 1; do sleep 2; done
kubectl -n correl8 logs job/correl8-upgrade-check-only
```

### Restoring after a failed upgrade (backups on)

Use this when the apply Job failed after a revision ran (`alembic_version` changed). Its log ends with `Restore snapshot <id>`. With backups off, restore your own backup instead; nothing here applies. The restore is Correl8's own (`python -m core.backup restore`), run as a one-shot Job, not a chart template. It puts back the database and the State Directory as they were at the restore point (the erasure list too, then adds the ids erased since), ends every sign-in, stops restored runs, discards queued ones, expires pending approvals and re-applies erasures. Run the steps in this order, and do not skip one:

1. **Read the snapshot id and the image.** Do it first: the apply Job's pod is deleted 15 minutes after it ends (`ttlSecondsAfterFinished`). The restore must run the image that took the snapshot, which is the one the apply Job ran, because a restore refuses a snapshot taken by a newer version than its own.

   ```bash
   SNAPSHOT=$(kubectl -n correl8 logs job/correl8-upgrade-apply | sed -n 's/^correl8-upgrade: restore point //p')
   IMAGE=$(kubectl -n correl8 get job correl8-upgrade-apply -o jsonpath='{.spec.template.spec.containers[0].image}')
   ACTOR="your name"   # recorded as changed_by on the restore's audit row
   echo "$SNAPSHOT $IMAGE"
   ```

   Restore this snapshot and no other: never `latest`. That is advice about the database: the restore point holds the state from just before the upgrade, and an older snapshot returns an older database. The erasure list is not a reason to choose one. The restore reads the live list before it swaps the State Directory and blanks every id on it again afterwards, so a person erased after the snapshot stays erased.
2. **Suspend GitOps sync.** Argo CD: turn the application's automated sync off (`argocd app set correl8 --sync-policy none`). Flux: `flux suspend helmrelease correl8 -n correl8`. A controller that syncs now starts the release again, or runs the upgrade again. Resume it only when Git names the release you roll back to, or the fix.
3. **Keep KEDA paused.** The failed Job left each ScaledObject paused at 0. Leave the annotation until the last step.
4. **Scale every client to 0, with Redis up.** The Job already did, but a controller, an HPA or a person may have started something since. This includes the backup scheduler, Medic and pgAdmin. Postgres and Redis stay up: the restore needs Postgres, and needs Redis to discard queued runs.

   ```bash
   kubectl -n correl8 scale deployment,statefulset --replicas=0 \
     -l 'app.kubernetes.io/instance=correl8,app.kubernetes.io/component notin (postgres,redis),app.kubernetes.io/name notin (postgresql,redis)'
   kubectl -n correl8 get pods
   ```

   Anything else that holds a connection to the database must stop too (a `psql` session, a tool outside the release). The restore refuses while any other client is connected: `refusing restore: 1 other connection(s) on c8_soc`. Nothing has been changed then; disconnect it and run the Job again after deleting the failed one.
5. **Run the restore.** It has the apply Job's database settings and State Directory (without the ConfigMap's `backups.json`: the restore swaps directory entries and cannot replace a mountpoint), the destination's volume or credentials, the passphrase as a file, Redis, and `JWT_SECRET_KEY` from the release's Secret (the restore rotates the key when it must). It mounts no Kubernetes token, and carries the upgrade Jobs' labels so their NetworkPolicies admit it to Postgres, Redis and a network destination. For the in-chart Postgres and Redis, release `correl8` in namespace `correl8`, with a local repository on the claim `correl8-backups`:

   ```bash
   kubectl -n correl8 apply -f - <<EOF
   apiVersion: batch/v1
   kind: Job
   metadata:
     name: correl8-restore
   spec:
     backoffLimit: 0
     ttlSecondsAfterFinished: 86400
     template:
       metadata:
         # The upgrade Jobs' labels, so their NetworkPolicies admit this pod.
         labels:
           app.kubernetes.io/name: correl8-upgrade
           app.kubernetes.io/instance: correl8
           app.kubernetes.io/component: upgrade
       spec:
         restartPolicy: Never
         automountServiceAccountToken: false
         securityContext: {runAsNonRoot: true, runAsUser: 1000, runAsGroup: 1000, fsGroup: 1000, seccompProfile: {type: RuntimeDefault}}
         containers:
           - name: restore
             image: ${IMAGE}
             securityContext: {allowPrivilegeEscalation: false, capabilities: {drop: [ALL]}}
             command:
               - python
               - -m
               - core.backup
               - restore
               - --repo=/backups                        # backups.destination.repo
               - --passphrase-file=/run/correl8-backup/passphrase
               - --snapshot=${SNAPSHOT}
               - --actor=${ACTOR}
               - --reason=failed upgrade, restored before helm rollback
             envFrom:
               - configMapRef: {name: correl8-config, optional: true}
             env:
               - {name: HOME, value: /home/correl8}
               - {name: POSTGRES_HOST, value: correl8-postgres}
               - {name: POSTGRES_DB, value: c8_soc}
               - {name: POSTGRES_USER, value: c8}   # the owner, not correl8_app
               - name: POSTGRES_PASSWORD
                 valueFrom: {secretKeyRef: {name: correl8-postgres, key: POSTGRES_PASSWORD}}
               - {name: CORREL8_BACKUP_OWNER_CONNECTION, value: "1"}
               - {name: REDIS_URL, value: "redis://correl8-redis:6379/0"}
               - name: REDIS_PASSWORD
                 valueFrom: {secretKeyRef: {name: correl8-redis-auth, key: REDIS_PASSWORD}}
               - name: JWT_SECRET_KEY
                 valueFrom: {secretKeyRef: {name: correl8-secrets, key: JWT_SECRET_KEY, optional: true}}
               - {name: CORREL8_DIR, value: /var/lib/correl8}
               - {name: CORREL8_ERASURE_DIR, value: /var/lib/correl8}
               # A network destination: one entry per backups.destination.env, e.g.
               # - name: AWS_ACCESS_KEY_ID
               #   valueFrom: {secretKeyRef: {name: correl8-backups-creds, key: AWS_ACCESS_KEY_ID}}
             volumeMounts:
               - {name: correl8-state, mountPath: /var/lib/correl8}
               - {name: passphrase, mountPath: /run/correl8-backup, readOnly: true}
               - {name: backups-repo, mountPath: /backups}   # a local repository only
         volumes:
           - name: correl8-state
             persistentVolumeClaim: {claimName: correl8-state}   # stateDirectory.volume
           - name: passphrase
             secret:
               secretName: correl8-backups-creds                # backups.existingSecret
               items: [{key: RESTIC_PASSWORD, path: passphrase}]   # backups.destination.passphraseSecret
           - name: backups-repo
             persistentVolumeClaim: {claimName: correl8-backups}   # backups.destination.volume
   EOF
   until kubectl -n correl8 get job/correl8-restore -o jsonpath='{.status.succeeded}{.status.failed}' | grep -q 1; do sleep 3; done
   kubectl -n correl8 logs job/correl8-restore
   ```

   Where your release differs (another name or namespace, Bitnami or external Postgres and Redis, a `secrets.existingSecret`), take the `POSTGRES_*` entries from `kubectl -n correl8 get job correl8-upgrade-apply -o yaml`, `REDIS_*` from the backend Deployment, and `JWT_SECRET_KEY` from the Secret the backend reads. The claim names are the chart's `stateDirectory.volume` and `backups.destination.volume` values. The Secret entry is optional because a Secret may hold no `JWT_SECRET_KEY`.

   A good run ends with the settle lines: `backup date`, `approvals expired`, `sign-ins ended`, `runs stopped`, and `queued jobs discarded`. It also keeps what it moved aside: the database as `c8_soc_pre_restore_<stamp>` and the previous State Directory in `.correl8-pre-restore-<stamp>` inside it. Drop them when you no longer need them. The log may also say `restored orchestrator_workdir`: a location outside the State Directory is restored into this Pod's own filesystem and goes with it. A failed run says why, and a refusal before the swap changes nothing.
6. **Set `JWT_SECRET_KEY` right.** When the restore prints `the new JWT_SECRET_KEY is in …/secrets.enc (the State Directory); remove JWT_SECRET_KEY from the environment …`, the restore re-encrypted the secrets store under a new key it wrote into `secrets.enc` in the State Directory. An environment value outranks that file, so the key in the Secret would make the older release read the restored database with the wrong key. Remove `JWT_SECRET_KEY` from the Secret the pods read. The restore can only say it, not do it. Where the line is not printed, the key in the Secret stays as it is. How the removal meets `helm rollback` depends on who owns the Secret:
   - **`secrets.existingSecret` or an ExternalSecret.** Helm does not render it, so remove the key before the rollback and it stays removed. For a plain Secret: `kubectl -n correl8 patch secret <name> --type=json -p '[{"op":"remove","path":"/data/JWT_SECRET_KEY"}]'`. With an ExternalSecret, remove it from the store it reads.
   - **The chart's own Secret (`secrets.jwtSecretKey` set).** `helm rollback` renders the Secret again from the revision you roll back to, and puts the old `JWT_SECRET_KEY` back, edit or not. So roll back first, remove the key as above, and restart what reads it at once: `kubectl -n correl8 rollout restart deployment -l 'app.kubernetes.io/instance=correl8,app.kubernetes.io/component notin (postgres,redis)'`. The pods that came up with the old key hold it until then. Also drop `secrets.jwtSecretKey` from your values (or Git), or the next `helm upgrade` puts the old key back.
7. **`helm rollback`.** `helm rollback` runs none of the upgrade hooks, so it stops nothing and takes no restore point: it applies the earlier manifests to whatever database is there, and the pods start. That is why the restore comes first. Pick the last revision that was `deployed`:

   ```bash
   helm history correl8 -n correl8
   helm rollback correl8 <revision> -n correl8 --timeout 15m
   ```
8. **Un-pause KEDA, then resume sync.** Run the `kubectl annotate` command the apply Job's log prints for each ScaledObject, or remove the annotation: `kubectl -n correl8 annotate scaledobject <name> autoscaling.keda.sh/paused-replicas-`. Resume Argo CD or Flux only once Git names the revision you are now running.

Afterwards the old release serves the database as it was at the restore point. Everyone signs in again, and the restore's audit row and upgrade-history line say why. Restricted cases keep the reader list they had then (see [Restricted cases and restores](#restricted-cases-and-restores)).

### GitOps and the time an upgrade takes

- **Size the timeout.** The hooks run inside the tool's timeout: Helm's `--timeout`, a Flux HelmRelease's `spec.timeout`. With backups on, the worst case adds up as the stop wait (`upgrade.stopTimeoutSeconds`, 600), the restore point (`backups.restorePointTimeoutSeconds`, 1800), the time the revisions take on your data, and the rollout until the pods are Ready. With the defaults, that is 40 minutes before the first revision starts. Set `--timeout 60m` or more for a large database, and lower the two values if you want the upgrade to give up sooner. Once the timeout passes, Helm marks the release failed while the Job may still be running; do not start a second upgrade until it has ended.
- **Argo CD.** It runs the chart's pre-install and pre-upgrade hooks as `PreSync` on every sync, not only on a new version. Each sync scales the release to 0 and takes a restore point, and a retried sync does both again. Turn automated sync and self-heal off for this release, or accept the stop on every sync.
- **Flux.** A HelmRelease runs the hooks as Helm does, on each upgrade it performs.

## When it refuses

A refusal exits 1, changes nothing, and gives its reason in the `reason` field.

**Unknown drift.** After the repairs, something Correl8 owns still differs from a fresh install. That could be a column, index, constraint, grant or owner on one of Correl8's tables, or a table, function or extension that a fresh install has. The `drift` field lists each object together with what was expected and what was found. It contains schema only, never row data. This refusal has **no override**. A restore point does not get past it and neither does the acknowledgement. Objects that Correl8 does not own, such as a table you added or Helm's `_correl8_schema_versions`, are listed under `adoption.unowned` and never block.


**"restore first".** The database had already reached `0001_baseline`. Then an older build started against it and re-stamped `schema_version`, which is what happens if you roll back by image tag alone. The schema can no longer be trusted. Restore the restore point taken before the upgrade, using the release that took it, and then upgrade again. Do not roll back by changing the image tag.

## Support path

If the drift report names something you did not change, or a change you need to keep, keep running your current release and email the `--check` JSON (it holds no row data) to info@correl8.co.

## Restricted cases and restores

A restricted case's reader list is part of the case row, so a restore brings back the list as it was when the backup was taken. **Restoring a backup taken before a case was restricted reopens that case** to everyone who can read cases. Revisions run forward only (`core/upgrade/__init__.py`), so this holds for Correl8's restore and for a Helm rollback from your own backup alike. After a restore, restrict again any case that must stay restricted; the audit trail's `case.restrict` entries name them.

## Running with no route out

**The gateway's sheets.** At boot Bifrost fetches its pricing and model-parameter sheets from `getbifrost.ai`, and with no route there it exits. Set `BIFROST_LOCAL_SHEETS=true` in `.env` (Compose) or `bifrost.localSheets: true` (Helm) to read the empty sheets shipped beside `infra/docker/bifrost/config.json` instead. Left unset, the publisher's sheets are used. Turning it off again on an existing gateway volume brings the publisher's pricing back, but Bifrost 2.2.1 keeps the local model-parameter sheet it stored until it is changed in the gateway's own console; Correl8's rate reads do not use that sheet. Bifrost's MCP catalogue sync is off on every install; Correl8 does not use it.

With empty sheets the gateway knows no rates, so a hosted model's calls are recorded unpriced, and a run under a cost ceiling (`max_cost_usd`) is parked once too many of its calls are unpriced. A model server inside your site prices at zero instead:

- Ollama always does.
- Any other provider (an OpenAI-compatible server, a LAN gateway) does once it is stated self-hosted: Settings > AI models, the provider's card, Statements, Self-hosted: "Yes, on hardware we control". That writes `config.self_hosted: true` on every active row of the provider type, and the type prices at zero only when every active row carries it. Through the API, `PUT /api/llm/providers/{provider_id}` with `"statements": {"self_hosted": "yes"}` does the same.

A hosted model you still reach through a proxy can be priced by hand in the gateway's pricing overrides.

**OCR.** The backend image carries Tesseract's English data (`eng.traineddata`) in `/usr/share/correl8/tessdata`, which `TESSDATA_PREFIX` names, so a scanned English page is read without a download. Other languages are still fetched on first use; with no route out, put their `.traineddata` files in a folder and point `TESSDATA_PREFIX` at it. That folder must hold `eng.traineddata` too.

**Rule libraries.** A library imported from a repo cannot update without a route to its host, and says so. To keep those rules current, copy them onto the server and add them as a local source under a root listed in `CORREL8_DETECTION_LOCAL_ROOTS`.
