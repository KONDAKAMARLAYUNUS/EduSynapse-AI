# EduSynapse AI — Milestone 1 (Core Platform)

*Intelligent Education. Connected Institutions. Autonomous Decisions.*

An Agentic AI-Based Intelligent Educational Franchise Management and Optimization System.
This milestone delivers the **core management platform**: React dashboard + Spring Boot REST API + MySQL.
AI agents (FastAPI / LangGraph / Gemini) are intentionally **not** included yet.

## Status — read this first

| Area | State |
|---|---|
| Frontend source | Written; all 21 files pass an esbuild syntax check. **Not yet built or run** (no npm network in the authoring environment). |
| Backend source | Written; all 56 Java files pass a javac **syntax** check. **Not yet compiled against Spring/Lombok, not yet started.** |
| MySQL schema / sample data | Written; data sanity-checked by script. **Not yet executed on MySQL.** |
| End-to-end integration | **Not yet tested.** |

Run the verification steps below on your machine first; expect to fix a few small compile/runtime issues. Report any error text and it can be fixed quickly.

## Stack
React 18 + Vite · Tailwind CSS 3 · Recharts · React Router · Spring Boot 3.3 (Java 17+) · Spring Data JPA · Spring Security + JWT (jjwt) · MySQL 8 · Maven

## Structure
```
edusynapse-ai/
├── backend/          Spring Boot (controller / service / repository / entity / dto / config / security / exception / util)
├── frontend/         React app (components / pages / layouts / services / hooks / context / utils)
├── database/         schema.sql, sample_data.sql, generate_sample_data.py
└── README.md
```

## Prerequisites
Node 18+, JDK 17+, Maven 3.9+, MySQL 8.

## 1. Database
```bash
mysql -u root -p < database/schema.sql          # creates edusynapse_db + all 13 tables
mysql -u root -p < database/sample_data.sql     # DEV ONLY: wipes and reloads sample rows
```
Sample data: 5 branches, 8 courses, 12 faculty, 40 students, enrollments, ~570 attendance rows (dates relative to today), activity feed.
`sample_data.sql` is regenerable: `python3 database/generate_sample_data.py > database/sample_data.sql`.

## 2. Backend
```bash
cd backend
export DB_PASSWORD='your-mysql-password'                 # DB_USERNAME defaults to root, DB_HOST to localhost
export EDUSYNAPSE_JWT_SECRET="$(openssl rand -base64 48)" # REQUIRED, >= 32 chars; app refuses to start without it
# Demo accounts use the password demo123 by default (override with EDUSYNAPSE_SEED_PASSWORD)
mvn spring-boot:run                                       # http://localhost:8080
```
At every start the three demo accounts are created (or their password re-synced) with BCrypt-hashed passwords. Each email gives a different level of access:

| Email | Role |
|---|---|
| admin@edusynapse.ai | ADMIN — all branches; pages: Dashboard, Branches, Students, Faculty, Courses, Attendance |
| manager@edusynapse.ai | BRANCH_MANAGER — own branch only; pages: Branch Dashboard, Students, Faculty, Attendance |
| faculty@edusynapse.ai | FACULTY — own branch only; page: Attendance only |

All three use the password **demo123** (lowercase). It is a demo default in `application.properties`, not stored in SQL or the frontend. Change it before any real use.
Do **not** set `EDUSYNAPSE_DEMO_OPEN_LOGIN=true` if you want separate role logins; that switch makes every login an admin.
Re-running `sample_data.sql` deletes users; restart the backend to re-seed them.

## 3. Frontend
```bash
cd frontend
npm install
npm run dev        # http://localhost:5173
npm run build      # production build check
```
If the API is not at `http://localhost:8080/api`, copy `.env.example` to `.env` and set `VITE_API_URL`.
CORS allows `http://localhost:5173` by default (`CORS_ALLOWED_ORIGINS` to change).

## Demo open-login mode (optional)
To let **any username and password** sign in (for demos only), start the backend with:
```bash
export EDUSYNAPSE_DEMO_OPEN_LOGIN=true
```
Everyone then signs in as the seeded admin account (users are still seeded on first start). The login page shows a "Demo mode" banner and skips its validation. Default is `false`; never enable it on anything reachable by other people.

## Security model (development-stage)
* JWT (HS256, 8 h expiry), stateless; account `active` flag re-checked on every request. BCrypt password hashing.
* Each role has its own menu and pages; opening a page of another role redirects to the user's own home. This is enforced on the server too: dashboard/faculty/course reads = ADMIN, BRANCH_MANAGER; branch/course writes = ADMIN; student/faculty writes = ADMIN, BRANCH_MANAGER; attendance writes = all three.
* Data hiding: `AccessScope` limits BRANCH_MANAGER and FACULTY to the branch assigned to their user (the seeded manager and faculty belong to the first branch, Chennai Central). Records of other branches are reported as not found, and writes to other branches return 403.
* **Not production-ready:** token stored in `sessionStorage` (readable by XSS), no login rate-limiting/lockout, no refresh tokens, no HTTPS config, no audit of who deleted what beyond the activity feed, DB schema managed by SQL script (no Flyway).

## API reference
Base URL `http://localhost:8080/api`. All endpoints except login need `Authorization: Bearer <token>`.
Errors: `{timestamp,status,error,message,path,fieldErrors?}` — 400 validation/malformed, 401 unauthenticated, 403 forbidden, 404 missing, 409 duplicate or still-referenced record.

| Method & path | Purpose | Roles (write) |
|---|---|---|
| `POST /auth/login` `{email,password}` | → `{token,expiresInMinutes,user}` | public |
| `GET /auth/me` | current user | any |
| `GET /dashboard/stats` | totals, branch distribution, attendance overview/trend, branch performance, recent activities | any |
| `GET /branches?q&status` · `GET/PUT/DELETE /branches/{id}` · `POST /branches` | branch CRUD (response includes student/faculty counts). Delete → 409 if students/faculty exist | ADMIN |
| `GET /courses?q&status` · `GET/PUT/DELETE /courses/{id}` · `POST /courses` | course CRUD. Delete → 409 if enrolled students exist | ADMIN |
| `GET /faculty?q&branchId` · `GET/PUT/DELETE /faculty/{id}` · `POST /faculty` | faculty CRUD, assigned to a branch | ADMIN, BRANCH_MANAGER |
| `GET /students?q&branchId&courseId&status` · `GET/PUT/DELETE /students/{id}` · `POST /students` | student CRUD; `courseId` in the body creates/switches the active enrollment | ADMIN, BRANCH_MANAGER |
| `GET /attendance?studentId&branchId&from&to` | records (dates `YYYY-MM-DD`) | any |
| `GET /attendance/summary?studentId&branchId&from&to` | per-student and overall percentage | any |
| `POST /attendance/bulk` `{date,records:[{studentId,status,remarks}]}` | upsert one record per student per day; future dates rejected | ADMIN, BRANCH_MANAGER, FACULTY |
| `DELETE /attendance/{id}` | remove a record | ADMIN, BRANCH_MANAGER, FACULTY |

Attendance % = (PRESENT + LATE) ÷ (all records except EXCUSED) × 100.

Quick smoke test (after backend start):
```bash
TOKEN=$(curl -s localhost:8080/api/auth/login -H 'Content-Type: application/json' \
  -d '{"email":"admin@edusynapse.ai","password":"<seed password>"}' | python3 -c 'import sys,json;print(json.load(sys.stdin)["token"])')
curl -s localhost:8080/api/dashboard/stats -H "Authorization: Bearer $TOKEN" | head -c 400
```

## Implemented in this milestone
Login with validation and role-aware landing (faculty → attendance); dashboard with 4 KPIs and 5 Recharts visuals + activity feed; full CRUD with search, filters, detail view and delete confirmation for branches, students, faculty and courses; student↔branch and student↔course assignment; faculty↔branch assignment; attendance recording (bulk, editable per day), filtered records, per-student percentages; sidebar/top bar/profile menu/logout; loading, empty and error states; centralized exception handling; DTO-only API; CORS; JWT + BCrypt + RBAC; 13-table schema.

## Pending for next milestones
User/role administration UI · assessments, resources and admissions modules (tables exist, no code) · pagination server-side · tests (unit + integration) · Flyway migrations · FastAPI + LangGraph + Gemini service · Student Success Guardian, Branch Coordinator, Forecast, Simulation and Institution Guardian agents · predictive analytics · digital twin · cross-branch resource allocation. The `agent_activities` and `ai_recommendations` tables and `ActivityService` are the planned integration points.

## Known limitations
* Everything above under "Status" is unverified at runtime.
* Branch/course/faculty lists are returned unpaginated (client paginates 10/page); fine for hundreds of rows, not for tens of thousands.
* A student has one active course at a time in this milestone.
* Dashboard "Total students" counts all students including graduated.
* JPQL queries with optional (null) parameters are standard for Hibernate 6 on MySQL but are the first place to look if a filter misbehaves.
