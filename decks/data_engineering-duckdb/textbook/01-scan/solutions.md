# 1장 해설 · 어느 집단에 같은 무게를 줄까?

[독립 문제](README.md)에서 주별 결과를 확인한 뒤 읽는다. 원래 식에서 열 하나와 그룹 기준만 바꾼다.
`GROUP BY`가 같은 주의 신청끼리 모은 다음 각 그룹에서 건수를 세므로, 분모가 해당 주의 신청 수로 바뀐다.

```sql
SELECT state_code, count(*) AS applications,
       count(income) AS reported,
       round(100.0 * (count(*) - count(income)) / nullif(count(*), 0), 2)
           AS missing_pct
FROM read_parquet(?)
WHERE activity_year = ?
GROUP BY state_code
```

CA는 신청 2건 중 1건이 누락돼 50%, NY는 4건 중 1건이 누락돼 25%다.
주별 결과는 두 행이며 스캔에서 소득과 함께 주 코드도 전달한다.
단순 평균 37.5%는 두 주에 같은 가중치를 준다. 신청 한 건에 같은 가중치를 주려면
결측 건수의 합을 신청 수의 합으로 나눠야 한다. 따라서 전체는 2/6, 약 33.33%다.
원래의 전체 신청 수와 기재 수까지 각각 6과 4로 복원되는지 확인한다.

두 주의 신청 수가 우연히 같다면 단순 평균도 전체 결측률과 일치한다. 그래서 신청 수가 다른 사례로 검증해야
두 계산법이 답하는 질문의 차이를 볼 수 있다.
