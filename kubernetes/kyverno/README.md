# Kyverno

Kyverno runs in the cluster to create and change resources based on policies.
The policy checks that run in CI are separate; they live in `.kyverno/`.

## When Kyverno is down

New resources wait to be generated until it is back. The API server also rejects
changes to any resource covered by a policy whose webhook fails closed.

The `AdmissionWebhookUnavailable` and `AdmissionWebhookCallsFailing` alerts
report a webhook that is down. If Kyverno cannot be brought back quickly, remove
its webhook:

```bash
kubectl delete mutatingwebhookconfiguration kyverno-resource-mutating-webhook-cfg
```

Kyverno recreates it when it recovers.
