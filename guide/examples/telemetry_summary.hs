{-# LANGUAGE RecordWildCards #-}

-- 학습용 텔레메트리 집계기입니다.
-- 외부 package 없이 실행할 수 있도록 CSV 형식을 의도적으로 단순화했습니다.
module Main (main) where

import Data.Either (partitionEithers)
import Data.List (groupBy, intercalate, sort, sortOn)
import System.Environment (getArgs)
import System.Exit (exitFailure)
import Text.Printf (printf)
import Text.Read (readMaybe)

data Event = Event
  { eventService :: String,
    eventStatus :: Int,
    eventDurationMs :: Double
  }
  deriving (Show)

data Summary = Summary
  { summaryService :: String,
    summaryTotal :: Int,
    summaryErrors :: Int,
    summaryErrorRate :: Double,
    summaryP95Ms :: Double
  }
  deriving (Show)

main :: IO ()
main = do
  args <- getArgs
  case args of
    [csvPath, thresholdText] -> run csvPath thresholdText
    _ -> do
      putStrLn "사용법: runghc telemetry_summary.hs <events.csv> <error-rate-percent>"
      exitFailure

run :: FilePath -> String -> IO ()
run csvPath thresholdText =
  case readMaybe thresholdText of
    Nothing -> do
      putStrLn "오류: error-rate-percent는 숫자여야 합니다."
      exitFailure
    Just threshold -> do
      contents <- readFile csvPath
      let numberedRows = zip [2 :: Int ..] (drop 1 (lines contents))
          (problems, events) = partitionEithers (map parseNumberedRow numberedRows)
          summaries = summarize events

      mapM_ (putStrLn . ("경고: " ++)) problems
      printTable summaries

      let breached = filter ((> threshold) . summaryErrorRate) summaries
      if null breached
        then printf "통과: 모든 서비스의 오류율이 %.2f%% 이하입니다.\n" threshold
        else do
          putStrLn $ "실패: 임계치를 넘은 서비스: " ++ intercalate ", " (map summaryService breached)
          exitFailure

parseNumberedRow :: (Int, String) -> Either String Event
parseNumberedRow (lineNumber, row) =
  case splitComma row of
    [_timestamp, service, statusText, durationText]
      | null service -> invalid "service가 비어 있습니다."
      | otherwise ->
          case (readMaybe statusText, readMaybe durationText) of
            (Just status, Just duration)
              | duration >= 0 -> Right (Event service status duration)
            _ -> invalid "status 또는 duration_ms가 올바른 숫자가 아닙니다."
    _ -> invalid "열은 timestamp,service,status,duration_ms 네 개여야 합니다."
  where
    invalid message = Left ("행 " ++ show lineNumber ++ ": " ++ message)

splitComma :: String -> [String]
splitComma [] = [""]
splitComma (',' : rest) = "" : splitComma rest
splitComma (character : rest) =
  let first : remaining = splitComma rest
   in (character : first) : remaining

summarize :: [Event] -> [Summary]
summarize events = map summarizeService grouped
  where
    grouped = groupBy sameService (sortOn eventService events)
    sameService left right = eventService left == eventService right

summarizeService :: [Event] -> Summary
summarizeService [] = error "summarizeService에는 비어 있지 않은 목록이 필요합니다."
summarizeService events@(firstEvent : _) =
  Summary
    { summaryService = eventService firstEvent,
      summaryTotal = total,
      summaryErrors = errorCount,
      summaryErrorRate = fromIntegral errorCount * 100 / fromIntegral total,
      summaryP95Ms = percentile95 (map eventDurationMs events)
    }
  where
    total = length events
    errorCount = length (filter ((>= 500) . eventStatus) events)

percentile95 :: [Double] -> Double
percentile95 [] = 0
percentile95 values = sortedValues !! boundedIndex
  where
    sortedValues = sort values
    nearestRank = ceiling (0.95 * fromIntegral (length values))
    boundedIndex = max 0 (min (length values - 1) (nearestRank - 1))

printTable :: [Summary] -> IO ()
printTable summaries = do
  putStrLn "service              total  errors  error_rate  p95_ms"
  putStrLn "-------------------  -----  ------  ----------  ------"
  mapM_ printSummary summaries

printSummary :: Summary -> IO ()
printSummary Summary {..} =
  printf "%-19s  %5d  %6d  %9.2f%%  %6.1f\n"
    summaryService
    summaryTotal
    summaryErrors
    summaryErrorRate
    summaryP95Ms
