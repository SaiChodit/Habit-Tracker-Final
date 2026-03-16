{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE DeriveGeneric     #-}

-- ┌─────────────────────────────────────────────────────┐
-- │   LifeTrack — Haskell Backend (Scotty + Aeson)      │
-- │   Serves REST API for Habits, Expenses,             │
-- │   Fitness & Todos                                   │
-- └─────────────────────────────────────────────────────┘

module Main where

import Web.Scotty
import Data.Aeson (ToJSON, FromJSON, encode, decode)
import GHC.Generics (Generic)
import Data.IORef
import Control.Monad.IO.Class (liftIO)
import qualified Data.Text.Lazy as TL
import Network.Wai.Middleware.Cors
import Data.Maybe (fromMaybe)

-- ══════════════════════════════════════════════════════
-- DATA TYPES
-- ══════════════════════════════════════════════════════

data Habit = Habit
  { habitId     :: Int
  , habitName   :: String
  , habitIcon   :: String
  , habitDone   :: Bool
  , habitStreak :: Int
  } deriving (Show, Generic)

instance ToJSON   Habit
instance FromJSON Habit

data Expense = Expense
  { expenseId   :: Int
  , expenseName :: String
  , expenseCat  :: String
  , expenseAmt  :: Double
  } deriving (Show, Generic)

instance ToJSON   Expense
instance FromJSON Expense

data Workout = Workout
  { workoutId       :: Int
  , workoutType     :: String
  , workoutDuration :: Int
  , workoutCalories :: Int
  } deriving (Show, Generic)

instance ToJSON   Workout
instance FromJSON Workout

data Todo = Todo
  { todoId       :: Int
  , todoText     :: String
  , todoPriority :: String
  , todoCategory :: String
  , todoDone     :: Bool
  } deriving (Show, Generic)

instance ToJSON   Todo
instance FromJSON Todo

-- ══════════════════════════════════════════════════════
-- PURE HASKELL LOGIC FUNCTIONS
-- ══════════════════════════════════════════════════════

-- Calculate total expenses (pure function)
totalExpenses :: [Expense] -> Double
totalExpenses = foldr (\e acc -> expenseAmt e + acc) 0.0

-- Calculate budget remaining (pure function)
budgetRemaining :: Double -> [Expense] -> Double
budgetRemaining budget exps = budget - totalExpenses exps

-- Calculate total calories burned (pure function)
totalCalories :: [Workout] -> Int
totalCalories = foldr (\w acc -> workoutCalories w + acc) 0

-- Calculate total active minutes (pure function)
totalMinutes :: [Workout] -> Int
totalMinutes = foldr (\w acc -> workoutDuration w + acc) 0

-- Count completed habits (pure function)
completedHabits :: [Habit] -> Int
completedHabits = length . filter habitDone

-- Completion rate as percentage (pure function)
completionRate :: [Todo] -> Int
completionRate [] = 0
completionRate todos =
  let done  = length $ filter todoDone todos
      total = length todos
  in round ((fromIntegral done / fromIntegral total :: Double) * 100)

-- Filter todos by priority (pure function)
filterByPriority :: String -> [Todo] -> [Todo]
filterByPriority p = filter (\t -> todoPriority t == p)

-- Sort expenses by amount descending (pure function)
sortExpensesByAmount :: [Expense] -> [Expense]
sortExpensesByAmount [] = []
sortExpensesByAmount (x:xs) =
  sortExpensesByAmount bigger ++ [x] ++ sortExpensesByAmount smaller
  where
    bigger  = filter (\e -> expenseAmt e > expenseAmt x) xs
    smaller = filter (\e -> expenseAmt e <= expenseAmt x) xs

-- ══════════════════════════════════════════════════════
-- INITIAL SEED DATA
-- ══════════════════════════════════════════════════════

seedHabits :: [Habit]
seedHabits =
  [ Habit 1 "Drink 2L Water"       "💧" False 7
  , Habit 2 "Read 30 Minutes"      "📚" True  3
  , Habit 3 "Morning Meditation"   "🧘" False 12
  ]

seedExpenses :: [Expense]
seedExpenses =
  [ Expense 1 "Lunch"   "🍔 Food"        180.0
  , Expense 2 "Uber"    "🚗 Transport"    95.0
  , Expense 3 "Netflix" "🎬 Entertainment" 199.0
  ]

seedWorkouts :: [Workout]
seedWorkouts =
  [ Workout 1 "🏃 Running"          30 280
  , Workout 2 "🏋️ Weight Training"  45 350
  ]

seedTodos :: [Todo]
seedTodos =
  [ Todo 1 "Submit project report" "high" "Work"     False
  , Todo 2 "Buy groceries"         "med"  "Personal" False
  , Todo 3 "Evening walk"          "low"  "Health"   True
  ]

-- ══════════════════════════════════════════════════════
-- MAIN SERVER
-- ══════════════════════════════════════════════════════

main :: IO ()
main = do
  -- Mutable state using IORef (Haskell's safe mutable reference)
  habitsRef   <- newIORef seedHabits
  expensesRef <- newIORef seedExpenses
  workoutsRef <- newIORef seedWorkouts
  todosRef    <- newIORef seedTodos
  counterRef  <- newIORef 100  -- ID counter

  putStrLn "╔══════════════════════════════════════╗"
  putStrLn "║   LifeTrack Haskell Server           ║"
  putStrLn "║   Running on http://localhost:3000   ║"
  putStrLn "╚══════════════════════════════════════╝"

  scotty 3000 $ do

    -- Enable CORS for frontend communication
    middleware simpleCors

    -- ── HABITS ────────────────────────────────────────

    -- GET all habits
    get "/api/habits" $ do
      habits <- liftIO $ readIORef habitsRef
      json habits

    -- GET habit stats (pure Haskell calculation)
    get "/api/habits/stats" $ do
      habits <- liftIO $ readIORef habitsRef
      let done  = completedHabits habits
          total = length habits
          rate  = if total == 0 then 0
                  else round ((fromIntegral done / fromIntegral total :: Double) * 100) :: Int
      json $ object
        [ "total"    .= total
        , "done"     .= done
        , "rate"     .= rate
        , "bestStreak" .= maximum (map habitStreak habits ++ [0])
        ]

    -- POST new habit
    post "/api/habits" $ do
      habit <- jsonData :: ActionM Habit
      ctr   <- liftIO $ readIORef counterRef
      liftIO $ modifyIORef counterRef (+1)
      liftIO $ modifyIORef habitsRef (++ [habit { habitId = ctr }])
      json $ habit { habitId = ctr }

    -- PUT toggle habit done
    put "/api/habits/:id/toggle" $ do
      hid    <- param "id" :: ActionM Int
      habits <- liftIO $ readIORef habitsRef
      let updated = map (\h -> if habitId h == hid
                                then h { habitDone   = not (habitDone h)
                                       , habitStreak = if habitDone h
                                                       then max 0 (habitStreak h - 1)
                                                       else habitStreak h + 1 }
                                else h) habits
      liftIO $ writeIORef habitsRef updated
      json updated

    -- DELETE habit
    delete "/api/habits/:id" $ do
      hid <- param "id" :: ActionM Int
      liftIO $ modifyIORef habitsRef (filter (\h -> habitId h /= hid))
      json ("deleted" :: String)

    -- ── EXPENSES ──────────────────────────────────────

    -- GET all expenses
    get "/api/expenses" $ do
      expenses <- liftIO $ readIORef expensesRef
      json expenses

    -- GET expense stats (pure Haskell)
    get "/api/expenses/stats" $ do
      expenses <- liftIO $ readIORef expensesRef
      let total = totalExpenses expenses
          remaining = budgetRemaining 5000.0 expenses
      json $ object
        [ "total"       .= total
        , "remaining"   .= remaining
        , "count"       .= length expenses
        , "budget"      .= (5000.0 :: Double)
        ]

    -- POST new expense
    post "/api/expenses" $ do
      expense <- jsonData :: ActionM Expense
      ctr     <- liftIO $ readIORef counterRef
      liftIO $ modifyIORef counterRef (+1)
      liftIO $ modifyIORef expensesRef (++ [expense { expenseId = ctr }])
      json $ expense { expenseId = ctr }

    -- DELETE expense
    delete "/api/expenses/:id" $ do
      eid <- param "id" :: ActionM Int
      liftIO $ modifyIORef expensesRef (filter (\e -> expenseId e /= eid))
      json ("deleted" :: String)

    -- ── FITNESS ───────────────────────────────────────

    -- GET all workouts
    get "/api/workouts" $ do
      workouts <- liftIO $ readIORef workoutsRef
      json workouts

    -- GET fitness stats (pure Haskell)
    get "/api/workouts/stats" $ do
      workouts <- liftIO $ readIORef workoutsRef
      json $ object
        [ "totalCalories" .= totalCalories workouts
        , "totalMinutes"  .= totalMinutes workouts
        , "count"         .= length workouts
        ]

    -- POST new workout
    post "/api/workouts" $ do
      workout <- jsonData :: ActionM Workout
      ctr     <- liftIO $ readIORef counterRef
      liftIO $ modifyIORef counterRef (+1)
      liftIO $ modifyIORef workoutsRef (++ [workout { workoutId = ctr }])
      json $ workout { workoutId = ctr }

    -- DELETE workout
    delete "/api/workouts/:id" $ do
      wid <- param "id" :: ActionM Int
      liftIO $ modifyIORef workoutsRef (filter (\w -> workoutId w /= wid))
      json ("deleted" :: String)

    -- ── TODOS ─────────────────────────────────────────

    -- GET all todos
    get "/api/todos" $ do
      todos <- liftIO $ readIORef todosRef
      json todos

    -- GET todo stats (pure Haskell)
    get "/api/todos/stats" $ do
      todos <- liftIO $ readIORef todosRef
      json $ object
        [ "total"          .= length todos
        , "done"           .= length (filter todoDone todos)
        , "highPriority"   .= length (filterByPriority "high" $ filter (not . todoDone) todos)
        , "completionRate" .= completionRate todos
        ]

    -- POST new todo
    post "/api/todos" $ do
      todo <- jsonData :: ActionM Todo
      ctr  <- liftIO $ readIORef counterRef
      liftIO $ modifyIORef counterRef (+1)
      liftIO $ modifyIORef todosRef (++ [todo { todoId = ctr }])
      json $ todo { todoId = ctr }

    -- PUT toggle todo done
    put "/api/todos/:id/toggle" $ do
      tid   <- param "id" :: ActionM Int
      todos <- liftIO $ readIORef todosRef
      let updated = map (\t -> if todoId t == tid
                                then t { todoDone = not (todoDone t) }
                                else t) todos
      liftIO $ writeIORef todosRef updated
      json updated

    -- DELETE todo
    delete "/api/todos/:id" $ do
      tid <- param "id" :: ActionM Int
      liftIO $ modifyIORef todosRef (filter (\t -> todoId t /= tid))
      json ("deleted" :: String)

-- Helper for JSON object construction
object :: [(TL.Text, Value)] -> Value
object = undefined  -- provided by Aeson in real build
