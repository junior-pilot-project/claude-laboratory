// kobus 세션 쿠키 방식 검증
// 1. GET /main.do → 세션 쿠키 획득
// 2. POST /mrs/alcnSrch.do (쿠키 포함) → /mrs/rotinf.do 리다이렉트
// 3. GET /mrs/rotinf.do (쿠키 포함) → HTML 파싱

const BASE = 'https://www.kobus.co.kr';
const UA = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36';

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

function extractCookies(res) {
  const raw = res.headers.getSetCookie?.() ?? [];
  return raw.map(c => c.split(';')[0]).join('; ');
}

(async () => {
  // 1단계: 세션 쿠키 획득
  console.log('[1] GET /main.do — 세션 쿠키 획득');
  const mainRes = await fetch(`${BASE}/main.do`, {
    headers: { 'User-Agent': UA },
    redirect: 'follow',
  });
  const cookies = extractCookies(mainRes);
  console.log('쿠키:', cookies || '없음');

  // 2단계: 검색 POST (쿠키 포함, 리다이렉트 수동 처리)
  console.log('\n[2] POST /mrs/alcnSrch.do');
  const postRes = await fetch(`${BASE}/mrs/alcnSrch.do`, {
    method: 'POST',
    headers: {
      'Content-Type': 'application/x-www-form-urlencoded',
      'User-Agent': UA,
      'Referer': `${BASE}/main.do`,
      'Cookie': cookies,
    },
    body: new URLSearchParams(PARAMS).toString(),
    redirect: 'manual',
  });
  console.log('상태:', postRes.status, '| Location:', postRes.headers.get('location'));

  const allCookies = [cookies, extractCookies(postRes)].filter(Boolean).join('; ');

  // 3단계: 결과 페이지 GET
  const rawLocation = postRes.headers.get('location') ?? '/mrs/rotinf.do';
  const resultUrl = rawLocation.startsWith('http') ? rawLocation : `${BASE}${rawLocation}`;
  console.log('\n[3] GET', resultUrl);
  const resultRes = await fetch(resultUrl, {
    headers: { 'User-Agent': UA, 'Cookie': allCookies, 'Referer': `${BASE}/mrs/alcnSrch.do` },
    redirect: 'follow',
  });
  console.log('상태:', resultRes.status, '| URL:', resultRes.url);

  const html = await resultRes.text();
  const hasDataTime = html.includes('data-time');
  const hasStartTime = html.includes('start_time');
  console.log('data-time 존재:', hasDataTime);
  console.log('start_time 존재:', hasStartTime);

  if (hasDataTime) {
    const matches = [...html.matchAll(/data-time="([^"]+)"/g)];
    console.log(`\n시간 데이터 ${matches.length}개:`, matches.slice(0, 5).map(m => m[1]));
    console.log('\n✅ 세션 쿠키 방식 동작함 — Playwright 없이 가능');
  } else {
    console.log('\n응답 앞부분:', html.slice(0, 400));
    console.log('\n❌ 결과 파싱 실패');
  }

  // 4단계: JSON 엔드포인트도 세션 포함해서 재시도
  console.log('\n[4] POST /mrs/readAlcnSrch.ajax (세션 포함)');
  const ajaxRes = await fetch(`${BASE}/mrs/readAlcnSrch.ajax`, {
    method: 'POST',
    headers: {
      'Content-Type': 'application/x-www-form-urlencoded',
      'X-Requested-With': 'XMLHttpRequest',
      'User-Agent': UA,
      'Cookie': allCookies,
      'Referer': `${BASE}/mrs/rotinf.do`,
    },
    body: new URLSearchParams(PARAMS).toString(),
  });
  const ajaxText = await ajaxRes.text();
  console.log('응답 (첫 500자):', ajaxText.slice(0, 500));
  try {
    const d = JSON.parse(ajaxText);
    const keys = Object.keys(d);
    console.log('JSON 키:', keys);
    if (keys.length > 0) console.log('\n✅ JSON 방식도 세션으로 동작함');
  } catch {
    console.log('JSON 파싱 실패');
  }
})();
