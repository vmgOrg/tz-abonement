---
name: prepare-pr
description: Готовит черновик описания запроса на слияние: по коммитам ветки и шаблону .github/pull_request_template.md заполняет pr-description.local.md. Вызывается только явно человеком: /prepare-pr.
disable-model-invocation: true
---

!`git log --oneline origin/main..HEAD || true`

!`git diff --stat origin/main...HEAD || true`

По коммитам ветки и шаблону `.github/pull_request_template.md` напиши черновик описания запроса на слияние в файл `pr-description.local.md` в корне репозитория — заполни каждый раздел шаблона. Если вывод команд пуст — сравнивать не с чем (ветка совпадает с origin/main или origin/main не существует): об этом сообщи, черновик не пиши.

- Файл `pr-description.local.md` репозиторий игнорирует (`*.local.*`); в коммит его не включай.
- `git push` и `gh pr create` — только по явной просьбе человека.
