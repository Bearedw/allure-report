# Allure на GitHub Pages

Разовая публикация локального отчёта Allure. Репозиторий автотестов и его CI не используются: результаты забираются с этого компьютера и выкладываются сюда.

Сейчас на сайте заглушка. После прогона её заменит собранный отчёт.

Адрес: https://bearedw.github.io/allure-report/

## Публикация

Нужны Java 8+ и зависимости `playwright-automation` (`npm ci`), потому что отчёт собирает `allure-commandline` из того проекта.

```powershell
cd C:\Users\artha\Projects\allure-pages
.\publish.ps1
```

По умолчанию берутся результаты из `C:\Users\artha\Projects\autotest\playwright-automation\allure-results`.

```powershell
.\publish.ps1 -Results D:\path\allure-results
.\publish.ps1 -Report D:\path\allure-report
```

`-Report` — уже собранный каталог (`allure generate`), без повторной генерации. Повторный запуск заменяет предыдущий отчёт целиком.

Файл `.nojekyll` обязателен: без него GitHub Pages (Jekyll) не отдаёт часть статики Allure.

## Что попадает в открытый доступ

GitHub Pages отдаёт сайт публично, даже если отчёт собран только локально. В отчёт Allure попадают вложения Playwright: скриншоты, видео и trace упавших тестов, а также тела запросов, если репортер их приложил. Перед публикацией имеет смысл просмотреть `allure-results`.

GitHub не принимает файл больше 100 МБ. Скрипт останавливается, если такое вложение есть.
