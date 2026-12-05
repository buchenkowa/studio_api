# Курс: Rails API на примере системы записи в студию

Конспект пройденных уроков. Идея проекта: роли (админ, тренер, клиент), запись на занятия,
прогресс и дневник питания, разграничение доступа. Фронтенд (React) пока отложен,
делаем бэкенд и JSON API.

**Как продолжить в новой сессии Claude Code:** открыть этот файл и сказать
«продолжаем курс по `docs/course.md`». Текущее домашнее задание описано в конце файла.

---

## План курса

| № | Тема | Статус |
|---|---|---|
| 0 | Разбор старого `habits_tracker`: что такое модель, контроллер, маршрут | ✅ |
| 1 | Проектирование БД на бумаге: сущности, атрибуты, связи | ✅ |
| 2 | SQL в psql: `CREATE TABLE`, `INSERT`, `UPDATE`, `SELECT`, `JOIN`, `COUNT`, `SUM` | ✅ |
| 3 | `rails new --api`, миграции | ✅ |
| 4 | Модели: связи, валидации, `enum`, `rails console`, seeds | ✅ |
| 5 | Маршруты и контроллеры, отдаём JSON, проверка через `curl` | ✅ часть 1 |
| 6 | Аутентификация: регистрация клиента, вход и выход, сессии | |
| 7 | Роли и Pundit: проверка доступа по роли | |
| 8 | Бизнес-правила: лимит мест, отмена записи не позже чем за N часов | |
| 9 | Владение и согласие: свой и чужой прогресс, дневник с разрешения клиента | |
| 10 | Приглашение тренера по ссылке с токеном | |
| 11 | Тесты: «тренер не видит чужие данные» | |

---

## Урок 0. Как связаны части Rails

Путь одного запроса:

```
POST /users  →  config/routes.rb  →  UsersController#create  →  модель User  →  таблица users
               «кому передать»      «принять, ответить»       «правила, связи»   «хранение»
```

Соглашения об именах, по которым Rails связывает части сам:

| Таблица | Модель | Контроллер |
|---|---|---|
| `users` (мн. ч.) | `User` (ед. ч.) | `UsersController` |
| `bookings` | `Booking` | `BookingsController` |

- **Миграция** — инструкция «создай или измени таблицу». Итог всех миграций Rails пишет в `db/schema.rb`.
- **Модель** — Ruby-класс для одной таблицы: связи, валидации, методы.
- **Контроллер** принимает запрос и отдаёт ответ. Белый список параметров (`params.require(...).permit(...)`) не даёт клиенту прислать лишние поля, например `role: "admin"`.

---

## Урок 1. Проектирование базы данных

### Шесть правил

1. **Сущность — то, чего будет много строк.** Проверка: можно ли создать ещё одну такую запись?
   «Расписание» — не таблица, а запрос к занятиям.
2. **Атрибут — одно значение.** «Список клиентов», «какие студии» — это связи, а не колонки.
3. **Каждый факт хранится в одном месте.** Дата занятия хранится в занятии, а не в каждой записи на него.
4. **Не храни то, что можно вычислить** (статус «идёт сейчас», возраст, свободные места).
   И обратное: **храни то, что вычислить нельзя** (кто чей тренер — это решение человека).
5. **Ссылайся по `id`, а не по имени.**
6. **Ссылка `..._id` живёт на стороне «многих».** У занятия есть `trainer_id`, у тренера нет «списка занятий».

### Виды связей
Проговаривай связь словами в обе стороны:

- **1:N** — «у тренера много занятий, у занятия один тренер» → `trainer_id` в `trainings`.
- **N:M** — «у клиента много занятий, на занятии много клиентов» → промежуточная таблица `bookings`.
- **1:1** — «у клиента один профиль» → `user_id` с `UNIQUE` в `client_profiles`.

### Итоговая схема

```
users (email, password_digest, first_name, last_name, role: admin/trainer/client)
 ├─1:1─ client_profiles (user_id UNIQUE, birth_date, height_cm, diary_shared = false)
 ├─N:M─ trainer_clients (trainer_id, client_id, UNIQUE пара)
 ├─1:N─ trainings (trainer_id, title, starts_at, duration_minutes, capacity, cancelled_at)
 │        └─1:N─ bookings (client_id, training_id, status: booked/attended/missed/cancelled, UNIQUE пара)
 ├─1:N─ food_entries (client_id, recorded_at, meal_type, calories, protein, fat, carbs, note)
 └─1:N─ progress_entries (client_id, author_id, recorded_on, metric, value, note)
```

Как схема закрывает три вида проверки доступа из ТЗ:

| Проверка | Где в схеме |
|---|---|
| По роли | `users.role` |
| По владению | `bookings.client_id`, `trainings.trainer_id`, `progress_entries.author_id` |
| По согласию | `client_profiles.diary_shared` |

Студии и абонементы отложены. Таблица для занятий называется `trainings`, потому что `class` в Ruby — зарезервированное слово.

---

## Урок 2. SQL

### Четыре команды

| Команда | Что делает |
|---|---|
| `CREATE TABLE` | создаёт **пустую** таблицу: колонки и правила |
| `INSERT` | добавляет **новую** строку |
| `UPDATE` | меняет **существующую** строку (без `WHERE` изменит все!) |
| `SELECT` | только читает |

Две стадии: **структура** (`CREATE TABLE`, в Rails это миграции) и **данные** (`INSERT`/`UPDATE`, в Rails это seeds и запросы к API).

### Ограничения (база защищает данные сама)

| SQL | Что запрещает |
|---|---|
| `PRIMARY KEY` | одинаковые `id` |
| `NOT NULL` | пустое значение |
| `UNIQUE` / `UNIQUE (a, b)` | дубль значения или пары |
| `REFERENCES users(id)` | ссылку на несуществующую строку |
| `CHECK (capacity > 0)` | значение вне правила |
| `DEFAULT false` | не запрещает, а подставляет значение, если его не указали |

### Шпаргалка запросов

```sql
-- JOIN: собрать данные из нескольких таблиц
SELECT u.first_name, t.title, b.status
FROM bookings b
JOIN users u     ON u.id = b.client_id
JOIN trainings t ON t.id = b.training_id;

-- свободные места: LEFT JOIN, чтобы занятия без записей тоже попали в результат
SELECT t.title, t.capacity - COUNT(b.id) AS free
FROM trainings t
LEFT JOIN bookings b ON b.training_id = t.id AND b.status <> 'cancelled'
GROUP BY t.id;

-- «существует ли строка» — EXISTS (после AND должно стоять условие, а не число)
SELECT 'можно' FROM client_profiles cp
WHERE cp.user_id = 3 AND cp.diary_shared = true
  AND EXISTS (SELECT 1 FROM trainer_clients tc WHERE tc.trainer_id = 2 AND tc.client_id = 3);

-- сумма за день
SELECT SUM(calories) FROM food_entries WHERE client_id = 3 AND recorded_at::date = '2026-11-24';
```

### psql
`psql studio_api_development` — подключиться; `\dt` — таблицы; `\d users` — структура; `\q` — выход.

### `id` и пропуски
`id` выдаёт счётчик (sequence). Он только растёт и номера не возвращает, даже после удаления строки
или неудачного `INSERT`. Пропуски в `id` — норма. Не полагайся на то, что `id` идут подряд,
и не пиши `id` вручную в seeds.

---

## Урок 3. Миграции

### Словарь: SQL и Rails

| SQL | Миграция Rails |
|---|---|
| `id bigserial PRIMARY KEY` | ничего, Rails добавит сам |
| `email varchar NOT NULL` | `t.string :email, null: false` |
| `UNIQUE (email)` | `add_index :users, :email, unique: true` |
| `DEFAULT 'client'` | `default: "client"` |
| `user_id bigint REFERENCES users(id)` | `t.references :user, foreign_key: true` |
| `trainer_id bigint REFERENCES users(id)` | `t.references :trainer, foreign_key: { to_table: :users }` |
| `UNIQUE (user_id)` на ссылке | `t.references :user, index: { unique: true }` |
| `UNIQUE (client_id, training_id)` | `add_index :bookings, [:client_id, :training_id], unique: true` |
| `CHECK (capacity > 0)` | `t.check_constraint "capacity > 0"` |
| — | `t.timestamps` → `created_at`, `updated_at` |

Типы: `string`, `text`, `integer`, `decimal` (дробные: вес 64.5), `boolean`, `date`, `datetime`.
Соглашение об именах: `_on` — дата (`recorded_on`), `_at` — дата и время (`starts_at`).

### Команды

```bash
bin/rails db:create                 # создать базы
bin/rails generate model User ...   # модель + миграция
bin/rails generate migration RemoveStartAtFromTrainings start_at:datetime
bin/rails db:migrate                # применить новые миграции
bin/rails db:migrate:status         # что применено (up/down)
bin/rails db:rollback               # откатить последнюю
bin/rails db:drop db:create db:migrate   # пересоздать базу с нуля (данные пропадут!)
```

### Как править уже выполненную миграцию
Rails выполняет каждую миграцию **один раз** и запоминает это в таблице `schema_migrations`.
Изменённый файл старой миграции повторно не запустится.

- **Миграция есть только у тебя** (не закоммичена и не отправлена): поправить файл и пересоздать базу.
- **Миграция уже в git или у других**: старые файлы не трогать, писать **новую** миграцию
  (`change_column`, `change_column_null`, `change_column_default`, `rename_column`, `remove_column`).
  Если Rails не может сам понять, как откатить изменение (например, смену типа), пишут `up` и `down` вместо `change`.

### Как читать ошибку миграции
Нужны две строки: последняя `== ... migrating` (какая миграция) и строка с `PG::` (что ответила база).
Первая ошибка останавливает все следующие миграции, поэтому ошибки находятся по одной.

---

## Урок 4. Модели (часть 1)

Модель строит SQL за тебя: `User.create!` → `INSERT`, `User.find(3)` → `SELECT`, `user.update` → `UPDATE`.

### Связи

```ruby
class User < ApplicationRecord
  has_secure_password                       # password → password_digest (гем bcrypt)
  enum :role, { admin: "admin", trainer: "trainer", client: "client" }

  has_one  :client_profile
  has_many :bookings, foreign_key: :client_id
  has_many :booked_trainings, through: :bookings, source: :training

  has_many :trainings, foreign_key: :trainer_id
  has_many :client_links, class_name: "TrainerClient", foreign_key: :trainer_id
  has_many :clients, through: :client_links, source: :client

  validates :email, presence: true, uniqueness: true
  validates :first_name, presence: true
end
```

- `belongs_to` пишут в модели, **в таблице которой лежит** `..._id`. `has_many`/`has_one` — обратная сторона.
- **`class_name`** — когда имя связи не совпадает с именем класса: `belongs_to :client, class_name: "User"`.
  Если совпадает (`belongs_to :training`), `class_name` не нужен, а лишний ломает связь.
- **`foreign_key`** — когда колонка называется не по имени модели: `has_many :bookings, foreign_key: :client_id`
  (по умолчанию Rails искал бы `user_id`).
- **`through:` + `source:`** — связь N:M через промежуточную модель.
- **`enum`** даёт методы `anya.client?`, `User.trainer` и запрещает неизвестные значения.

### Валидации и ограничения в БД

| | Ограничение в БД | Валидация в модели |
|---|---|---|
| Когда | при `INSERT` | до `INSERT` |
| Результат | исключение `PG::...` | `errors.full_messages`, которые можно отдать фронтенду |
| Обойти | нельзя | можно (SQL напрямую) |

Ставят **и то и другое**.

### rails console

```ruby
u = User.new(email: "anna@studio.test")   # u — пользователь, ещё не сохранён
u.errors                                   # пусто: проверки ещё не запускались
u.valid?                                   # => false, проверки запустились
u.errors.full_messages                     # список ошибок

oleg.trainings.create!(title: "Йога", starts_at: "2026-12-01 19:00", capacity: 2)  # trainer_id подставится сам
anya.booked_trainings                      # Rails печатает SQL с JOIN
```

- `create!` / `save!` при ошибке падают с исключением; `save` возвращает `false`, ошибки лежат в `errors`.
- В цепочке `a.b.c` в переменную попадает результат **последнего** вызова: `u = User.new(...).errors` положит в `u` ошибки, а не пользователя.
- `undefined method 'X' for an instance of Y` значит «у объекта класса Y нет метода X». Проверь, что в переменной: `u.class`.

---

### Связи has_many: прямая или through
Есть ли в целевой таблице колонка `..._id`, указывающая на `users`?
- **да** → прямая связь: `has_many :food_entries, foreign_key: :client_id`;
- **нет** → через промежуточную таблицу: `has_many :trainers, through: :trainer_links, source: :trainer`.

Две колонки на одну таблицу (`client_id` и `author_id`) — две связи с разными именами:
```ruby
has_many :progress_entries, foreign_key: :client_id
has_many :authored_progress_entries, class_name: "ProgressEntry", foreign_key: :author_id
```
Связь, через которую идёт `through`, объявляется **выше** («сначала дорога, потом путь по ней»).
У `has_one` нет множественного числа: `luda.client_profile`, `luda.create_client_profile!`.

### Seeds и find_or_create_by!
```ruby
коллекция.find_or_create_by!(ЧЕМ ЗАПИСЬ УНИКАЛЬНА) do |запись|
  запись.assign_attributes(ОСТАЛЬНЫЕ ПОЛЯ)
end
```
1. `SELECT ... LIMIT 1` по условиям из скобок (коллекция добавляет владельца: `luda.food_entries` → `client_id`).
2. Нашлась — вернуть её, блок не выполняется.
3. Не нашлась — `new` в памяти, блок дописывает поля, затем валидации и **один** `INSERT`.

Правила seeds: никаких `id` руками — только объекты (`ivan.trainings.find_or_create_by!`);
повторный `bin/rails db:seed` не должен падать; в данных всегда есть второй тренер со своим учеником.
`bin/rails db:reset` — пересоздать базу и залить seeds.

## Урок 5. Контроллеры и JSON (часть 1)

```
curl → config/routes.rb → Controller#action → модель → SQL → render json: + код ответа
```
- `resources :trainings, only: [:index, :show, :create]` → `GET /trainings`, `GET /trainings/:id`, `POST /trainings`.
  Посмотреть: `bin/rails routes -g training`.
- Имя действия в маршруте и имя метода в контроллере совпадают буква в букву (`creat` → `ActionNotFound`).
- Ответ собираем сами (`training_json`): только нужные поля, никаких `password_digest`/`email`, плюс вычисленное (`free_seats`).
- `includes(:trainer)` — против N+1 запросов.
- В контроллере `save` (без `!`): при ошибке — `render json: { errors: ... }, status: :unprocessable_entity`.
- Коды: 200 ok, 201 created, 404 not found (`find` сам), 422 unprocessable entity, 401/403 — уроки 6–7.
- `curl -i` показывает код ответа; `-X POST -H 'Content-Type: application/json' -d '{...}'` — отправить JSON.
- `"Application Trace": []` в ошибке — в моём коде ничего не упало, значит нужного кода нет или он называется иначе.

### Кто что видит в GET /users (подготовка к Pundit)
| Кто спрашивает | Что получает | Вид проверки |
|---|---|---|
| не вошёл | ничего (401) | аутентификация |
| клиент | только тренеров | по роли |
| тренер | только **своих** клиентов | по владению (`trainer_clients`) |
| админ | всех | по роли |

Один и тот же адрес отдаёт разный набор записей в зависимости от того, кто спрашивает — это `policy_scope` в Pundit.

## Мои типичные ошибки

| Ошибка | Как распознать | Как правильно |
|---|---|---|
| `SELECT` вместо `CREATE TABLE`, `UPDATE` вместо `INSERT` | пытаюсь читать или менять то, чего ещё нет | сначала структура, потом данные |
| Забыла условие на владельца (`WHERE trainer_id = ...`) | запрос «работает» на данных с одним тренером | в тестовых данных всегда есть **чужие** записи |
| Число колонок ≠ числу значений в `INSERT` | `INSERT has more expressions than target columns` | писать колонки и значения столбиком друг под другом |
| Имя связи вместо колонки в `add_index` | `column "user" does not exist` | в индексе указывать `:user_id` |
| Дубль индекса после `t.references` | `relation "index_..." already exists` | `index: { unique: true }` прямо в `references` |
| Несколько колонок в индексе без `[]` | | `add_index :t, [:a_id, :b_id]` |
| Нет `class_name` / лишний `class_name` | `Missing model class Client` / `User expected, got Training` | правило про совпадение имён выше |
| Русская буква в имени файла | два «одинаковых» файла | `ls \| cat -A` покажет непечатные байты |
| Лишний вызов в цепочке | `undefined method ... for ActiveModel::Errors` | `u.class` |
| Правка не сохранена в редакторе | коммит без изменений | `git diff` перед коммитом |
| `through` там, где связь прямая | `Could not find the source association` | вопрос «есть ли колонка на users» |
| Связь `through` объявлена раньше промежуточной | `HasManyThroughOrderError` | промежуточную связь — выше |
| `validates` без правила | `You need to supply at least one validation` | `allow_nil` — уточнение, нужно само правило |
| Переменная переименована не везде | `NameError: undefined local variable` | `grep -n имя файл` |
| Неверный формат даты | поле молча стало `nil` → `can't be blank` | `"2026-12-04 15:36"` |

## Привычки в git
- Один шаг — один коммит с понятным сообщением (`feat(models): ...`, `fix(db): ...`).
- `git diff` перед коммитом.
- Пока коммит не отправлен (`git push`), его можно дописать (`--amend`); после отправки — только новые коммиты.

---

## Где я сейчас (2026-12-06)

Сделано: схема, модели, seeds, `TrainingsController` (index/show/create), `UsersController` (index/show).
Сейчас любой может получить список всех пользователей и создать занятие — закроем после аутентификации.
Необязательное ⭐: в `UsersController#show` тренеру — его `clients`, клиенту — его `trainers`.

Дальше — урок 6: аутентификация (регистрация клиента, вход, `current_user`, 401).
