---
name: check-trace
description: Проверяет трассируемость требований раздела 4 ТЗ (tz/04-*.md) скриптом tools/check_trace.py. Применять, когда в ветке меняются требования раздела 4 и перед слиянием.
allowed-tools: Bash(python tools/check_trace.py*)
---

!`python tools/check_trace.py`

Вывод команды — отчёт: одна строка JSON.

- `status` — `pass`: сообщи, что трассируемость в порядке.
- `status` — `block`: перечисли замечания из поля `reason` по `файл:строка`. Сам ничего не чини — замечания возвращаются автору раздела.
