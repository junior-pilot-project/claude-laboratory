// kobus API 직접 호출 검증
// form action: POST /mrs/alcnSrch.do (서버 렌더링 HTML 응답)
// JSON endpoint 후보: POST /mrs/readAlcnSrch.ajax (주석 처리된 코드에서 발견)

const BASE = 'https://www.kobus.co.kr';

// 서울경부(010) → 부산(700), 2026-06-25
const PARAMS = {
  deprCd: '010',
  deprNm: '서울경부',
  arvlCd: '700',
  arvlNm: '부산',
  deprDtm: '20260625',
  deprDtmAll: '20260625',
  arvlDtm: '',
  arvlDtmAll: '',
  busClsCd: '',
  tfrCd: '',
  tfrNm: '',
  mainYn: 'Y',
};

const HEADERS = {
  'Content-Type': 'application/x-www-form-urlencoded',
  'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36',
  'Referer': 'https://www.kobus.co.kr/main.do',
  'Origin': 'https://www.kobus.co.kr',
};

async function tryHtml() {
  console.log('=== [1] HTML 방식: POST /mrs/alcnSrch.do ===\n');
  const body = new URLSearchParams(PARAMS).toString();

  const res = await fetch(`${BASE}/mrs/alcnSrch.do`, {
    method: 'POST',
    headers: HEADERS,
    body,
    redirect: 'follow',
  });

  console.log('HTTP 상태:', res.status);
  const text = await res.text();
  console.log('응답 크기:', text.length, 'bytes');

  // data-time 속성이 있는지 확인 (결과 파싱 가능 여부)
  const hasDataTime = text.includes('data-time');
  const hasStartTime = text.includes('start_time');
  const hasRemain = text.includes('remain');

  console.log('data-time 속성 존재:', hasDataTime);
  console.log('start_time 클래스 존재:', hasStartTime);
  console.log('remain 클래스 존재:', hasRemain);

  if (hasDataTime) {
    // 간단 파싱 (cheerio 없이 정규식)
    const matches = [...text.matchAll(/data-time="([^"]+)"/g)];
    console.log(`\n시간 데이터 ${matches.length}개 발견:`, matches.slice(0, 3).map(m => m[1]));
    console.log('\n✅ HTML 방식 동작함 — cheerio로 파싱하면 됨');
  } else {
    console.log('\n⚠️  결과 데이터 없음 (리다이렉트 또는 차단)');
    console.log('최종 URL:', res.url);
    console.log('응답 앞부분:', text.slice(0, 300));
  }
}

async function tryJson() {
  console.log('\n=== [2] JSON 방식: POST /mrs/readAlcnSrch.ajax ===\n');
  const body = new URLSearchParams(PARAMS).toString();

  const res = await fetch(`${BASE}/mrs/readAlcnSrch.ajax`, {
    method: 'POST',
    headers: {
      ...HEADERS,
      'X-Requested-With': 'XMLHttpRequest',
    },
    body,
  });

  console.log('HTTP 상태:', res.status);
  const text = await res.text();
  console.log('응답 (첫 500자):', text.slice(0, 500));

  try {
    const data = JSON.parse(text);
    console.log('\n✅ JSON 방식 동작함! 키:', Object.keys(data));
  } catch {
    console.log('\n❌ JSON 파싱 실패 (HTML 또는 오류 응답)');
  }
}

(async () => {
  await tryHtml();
  await tryJson();
})();
