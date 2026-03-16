# LifeTrack — Multi-Language Tracker App
## λ Haskell Backend + HTML/CSS/JS Frontend

---

## 📁 Project Files

| File | Language | Role |
|------|----------|------|
| `Main.hs` | **Haskell** | REST API backend server |
| `lifetrack.cabal` | Cabal | Haskell build config |
| `index.html` | HTML + CSS + JS | Frontend UI |

---

## 🏗️ Architecture

```
Browser (index.html)
   JS fetches data via HTTP
        ↓  ↑
Haskell Server (Main.hs)
   Scotty handles REST routes
   Pure Haskell logic functions
   IORef mutable state
```

---

## 🚀 How to Run

### Option A — Just Open the HTML (No Haskell needed)
1. Double-click `index.html`
2. Opens in browser with local fallback data ✅

### Option B — Full Stack with Haskell Backend

**Step 1 — Install GHC + Cabal**
```
https://www.haskell.org/ghcup/
```

**Step 2 — Install dependencies & run**
```bash
cabal update
cabal run
```

**Step 3 — Open the frontend**
- Open `index.html` in browser
- It will auto-detect and connect to `http://localhost:3000`
- Status shows **"Haskell API Online"** in sidebar ✅

---

## λ Haskell Concepts Used

| Concept | Where Used |
|---------|-----------|
| **Data types** | `Habit`, `Expense`, `Workout`, `Todo` records |
| **Type classes** | `ToJSON`, `FromJSON` via Generics |
| **Pure functions** | `totalExpenses`, `completionRate`, `filterByPriority` |
| **Higher-order functions** | `foldr`, `filter`, `map` |
| **IORef** | Safe mutable state for in-memory storage |
| **Do notation** | Monadic IO actions in route handlers |
| **Pattern matching** | `completionRate []` base case |
| **Function composition** | `length . filter habitDone` |

---

## 🔌 REST API Endpoints (Haskell)

### Habits
| Method | Route | Description |
|--------|-------|-------------|
| GET | `/api/habits` | Get all habits |
| GET | `/api/habits/stats` | Get computed stats |
| POST | `/api/habits` | Add new habit |
| PUT | `/api/habits/:id/toggle` | Toggle done |
| DELETE | `/api/habits/:id` | Delete habit |

### Expenses
| Method | Route | Description |
|--------|-------|-------------|
| GET | `/api/expenses` | Get all expenses |
| GET | `/api/expenses/stats` | Budget summary |
| POST | `/api/expenses` | Add expense |
| DELETE | `/api/expenses/:id` | Delete expense |

### Workouts
| Method | Route | Description |
|--------|-------|-------------|
| GET | `/api/workouts` | Get all workouts |
| GET | `/api/workouts/stats` | Fitness stats |
| POST | `/api/workouts` | Log workout |
| DELETE | `/api/workouts/:id` | Delete workout |

### Todos
| Method | Route | Description |
|--------|-------|-------------|
| GET | `/api/todos` | Get all todos |
| GET | `/api/todos/stats` | Task stats |
| POST | `/api/todos` | Add todo |
| PUT | `/api/todos/:id/toggle` | Toggle done |
| DELETE | `/api/todos/:id` | Delete todo |

---

## 🧠 Tech Stack Summary

- **Haskell** — Backend logic, REST API, pure functions
- **Scotty** — Haskell web framework (like Express for Haskell)
- **Aeson** — JSON encoding/decoding in Haskell
- **HTML5** — Page structure
- **CSS3** — Dark theme, animations, responsive layout
- **JavaScript** — Frontend logic, API calls, DOM rendering
