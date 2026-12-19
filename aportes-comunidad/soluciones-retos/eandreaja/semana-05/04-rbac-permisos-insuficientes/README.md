# Reto 04: RBAC con permisos insuficientes

## Qué pasaba

El ServiceAccount `auditor-reto-04` tenía que poder ver los Pods, pero recibía `Forbidden`:

```
kubectl get pods --as=system:serviceaccount:default:auditor-reto-04
Error from server (Forbidden): pods is forbidden: User "system:serviceaccount:default:auditor-reto-04"
cannot list resource "pods" in API group "" in the namespace "default"
```

Con `kubectl auth can-i` (pregunta si una identidad podría hacer algo, sin hacerlo) vi el panorama completo:

```
list pods          -> no
get pods           -> no
create configmaps  -> yes
delete pods        -> no
```

RBAC tiene tres piezas: el ServiceAccount (quién), el Role (qué recursos y qué verbos) y el RoleBinding (el puente entre los dos). El Role decía `resources: ["configmaps"]` y `verbs: ["create"]`: al auditor le faltaba lo que necesitaba y le sobraba un permiso de escritura.

El título del reto menciona un RoleBinding mal enlazado, pero lo revisé y estaba bien: apunta al ServiceAccount y al Role correctos, en el mismo namespace. El error estaba solo en el Role.

## Qué cambié

| Campo del Role | Antes | Después |
| :--- | :--- | :--- |
| `resources` | `["configmaps"]` | `["pods"]` |
| `verbs` | `["create"]` | `["get", "list"]` |

Elegí solo `get` y `list` (mínimo privilegio): un auditor lee, no modifica.

## Cómo lo comprobé

Apliqué el archivo (solo el Role quedó `configured`; el ServiceAccount y el RoleBinding, `unchanged`) y repetí las preguntas:

```
list pods                -> yes
get pods                 -> yes
create configmaps        -> no
delete pods              -> no
list pods -n kube-system -> no
```

`kubectl get pods` con esa identidad ya no da `Forbidden`. El último `no` muestra que un Role vale solo en su namespace.

## Lo que aprendí

- RBAC solo suma permisos: lo que no está escrito está prohibido.
- `kubectl auth can-i ... --as=...` sirve para probar permisos sin tocar nada.
- Arreglar permisos también es quitar los que sobran, no solo agregar los que faltan.
