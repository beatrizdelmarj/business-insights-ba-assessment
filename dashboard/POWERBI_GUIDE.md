# Guía de reconexión — versión simple

El dashboard ya está construido (7 páginas, estilo, navegación). Este documento es para
**reconectar cada visual** de las 9 tablas `mart_` (que ya no existen) a las 3 tablas simples
(`fact_csat`, `fact_self_audit`, `dim_agent`) + medidas DAX. El diseño visual no se toca.

## Paso A — Refresca las 3 tablas base

Los archivos `fact_csat.csv`, `fact_self_audit.csv` y `dim_agent.csv` cambiaron de columnas
(se agregó `period`, `tenure_order`, `agent_group`; se quitaron `is_post`, `topic_key`,
`topic_3`, `inquiry_resolved`, `inquiry_contact_count`). Como el nombre de columnas cambió,
un simple "Refresh" puede fallar (mismo problema que la vez de `week_start`→`month_start`).
Más seguro: **bórralas y vuelve a importarlas**.

1. En el panel Data, clic derecho sobre `fact_csat` → **Delete from model**. Repite con
   `fact_self_audit` y `dim_agent`.
2. Get data → Text/CSV → misma carpeta `data/clean/` → importa los 3 archivos de nuevo.
   Revisa que ningún header salga como "Column1" (mismo chequeo de siempre).

## Paso B — Borra las 10 tablas que ya no existen

Clic derecho → Delete from model sobre cada una:
`mart_weekly_csat_trend`, `mart_pre_post_summary`, `mart_pre_post_by_group`,
`mart_topic_dsat`, `mart_behavior_trend`, `mart_tenure_proficiency`,
`mart_self_vs_reality_summary`, `mart_self_vs_reality_by_agent`, `mart_opportunities_freq`,
`dim_topic`.

Esto va a romper temporalmente casi todos los visuales — es esperado, los arreglamos abajo
página por página.

## Paso C — Relaciones (ahora solo 2)

Vista Model → las relaciones viejas se borraron solas junto con las tablas. Crea, arrastrando
campo a campo:
- `dim_agent[agent_name]` → `fact_csat[agent_name]`
- `dim_agent[agent_name]` → `fact_self_audit[agent_name]`

## Paso D — Actualiza las medidas

1. En el panel Data, borra la medida **`Topic DSAT Rate`** (clic derecho → Delete) — ya no
   hace falta, `[DSAT Rate]` funciona directo sobre `fact_csat` a cualquier nivel.
2. Edita **`CSAT Rate Pre`** (doble clic) y reemplaza su fórmula completa por:
   ```
   CSAT Rate Pre = CALCULATE([CSAT Rate], fact_csat[period] = "Pre")
   ```
3. Edita **`CSAT Rate Post`** igual:
   ```
   CSAT Rate Post = CALCULATE([CSAT Rate], fact_csat[period] = "Post")
   ```
4. Las otras 21 medidas se quedan exactamente igual, no las toques.

## Paso E — Reconecta cada página

### Overview
- Las 4 tarjetas y los 2 slicers: **no cambian**, siguen apuntando a medidas y a
  `fact_csat[response_date]`/`[contact_method]` que ya existen igual que antes.
- Gráfico de línea: quita el campo viejo del eje X → arrastra `fact_csat[week_start]`.
  Quita el campo viejo del eje Y → arrastra la medida `[CSAT Rate]`.

### Pre vs Post
- Gráfico de barras agrupadas: eje X → `dim_agent[agent_group]`. Legend → `fact_csat[period]`.
  Eje Y → medida `[CSAT Rate]`.
- (La columna "Period" que habías creado a mano en Power BI ya no existe — se borró con la
  tabla `mart_pre_post_by_group`. No hace falta recrearla, ahora `period` viene de SQL.)

### Topics and Improvement
- Gráfico de temas: eje Y → `fact_csat[topic_1]` y `fact_csat[topic_2]` (los dos, para el
  drill-down). Eje X → medida `[DSAT Rate]` (ya no "Topic DSAT Rate").
- Gráfico de oportunidades: eje Y → `fact_self_audit[opportunities]` directo. Eje X → medida
  `[Self Audits Count]`. (Ya no hace falta el filtro "field = opportunities", esa columna
  no existe más — `opportunities` es su propio campo ahora.)
- Nota de texto: no cambia.

### Behavior & Tenure
- Gráfico de tendencia: eje X → `fact_self_audit[audit_date]` (usa el nivel "Month" de la
  jerarquía de fecha automática de Power BI — ahora es seguro porque son medidas, no
  columnas crudas). Eje Y → las 5 medidas: `[Self Professionalism Rate]`,
  `[Self Clarity Rate]`, `[Self Empathy Rate]`, `[Self Value Guest Time Rate]`,
  `[Self Ability Solve Rate]`.
- Gráfico de tenure: eje X → `fact_csat[tenure_bucket]`. Eje Y → `[Clarity Rate]`,
  `[Ability Solve Rate]`, `[Empathy Rate]`. Filtro del visual: `fact_csat[is_production]` = True.
  Sort by column: selecciona `tenure_bucket` en vista Data → Column tools → Sort by column →
  `tenure_order`.

### Self-perception
- Dona: Legend → `fact_self_audit[self_perception_gap]` (esta columna no cambió de nombre).
  Values → medida `[Self Audits Count]`.
- Scatter: campo de agrupación (Values/Details) → `dim_agent[agent_name]`. Eje X → medida
  `[Real CSAT Rate (Audited)]`. Eje Y → medida `[Self CSAT Rate]`. Size → medida
  `[Self Audits Count]`. Tooltip: `dim_agent[agent_name]` (puede repetirse ahí).

### Agent Detail (drillthrough)
- Campo de drillthrough: cámbialo a `dim_agent[agent_name]` (antes era de
  `mart_self_vs_reality_by_agent`, que ya no existe).
- Card superior: `dim_agent[agent_name]`.
- Las 3 cards de medidas (`CSAT Rate`, `Self CSAT Rate`, `Perception Gap (pp)`): no cambian.
- Tabla: no cambia, sigue siendo de `fact_csat`.

### Topic Detail (drillthrough)
- Campo de drillthrough: cámbialo a `fact_csat[topic_1]` (antes era de `mart_topic_dsat`).
- Card superior: `fact_csat[topic_1]`.
- Card de tasa: medida `[DSAT Rate]` (ya no "Topic DSAT Rate").
- Tabla: filas → `fact_csat[topic_2]`. Valores → medida `[DSAT Rate]` y medida
  `[Total Surveys]`.

## Verificación final

Todos los números deben coincidir exactamente con los que ya validamos antes (68.0% CSAT
general, 69.8%/67.5% pre/post, 57.26%/39.32%/3.42% en la dona, etc.) — el modelo es más
simple, pero los datos y los resultados son los mismos.
