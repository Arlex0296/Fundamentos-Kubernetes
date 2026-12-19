# Reto 02: Pod con OOMKilled por límite de memoria bajo

## Qué pasaba

El Pod `reto-02-oom` arrancaba y se moría una y otra vez (3 reinicios en 3 minutos, con `BackOff` entre intentos). El estado anterior del contenedor lo decía claro:

```
lastState: reason=OOMKilled  exitCode=137
Limits: memory: 8Mi
```

El programa de Python crea un texto de 24 MiB, y además el intérprete ocupa su propia memoria. Con un techo de 8Mi, el kernel mata el proceso apenas pasa el límite. El código 137 es 128 + 9 (la señal `SIGKILL`).

## Qué cambié

| Campo | Antes | Después |
| :--- | :--- | :--- |
| `requests.memory` | `8Mi` | `64Mi` |
| `limits.memory` | `8Mi` | `64Mi` |

`requests` es lo que el scheduler reserva en el nodo y `limits` es el techo. Al ponerlos iguales, el nodo le reserva toda la memoria que el contenedor puede llegar a usar. La CPU no era el problema y la dejé igual.

## Cómo lo comprobé

Primero intenté `kubectl apply` sobre el Pod existente y el API Server lo rechazó (`Forbidden: pod updates may not change fields...`): los recursos de un Pod no se cambian en caliente. Lo borré y lo volví a crear:

```
NAME          READY   STATUS    RESTARTS   AGE
reto-02-oom   1/1     Running   0          48s

kubectl top pod reto-02-oom
reto-02-oom   0m   28Mi
```

Usa unos 28 MiB, bien por debajo del nuevo límite de 64Mi.

## Lo que aprendí

- `OOMKilled` con código 137 significa que el contenedor pasó su `limits.memory`.
- La memoria no se puede frenar como la CPU: si se pasa el límite, el proceso se muere.
- `kubectl top pod` sirve para ver el consumo real y elegir un límite con margen.
- Que `requests` y `limits` de memoria sean iguales no vuelve al Pod `Guaranteed`: para eso la CPU también tiene que tener los dos iguales. Este Pod quedó `Burstable` porque la CPU pide 50m y su límite es 100m.
