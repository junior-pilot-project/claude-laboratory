// bustago API 직접 호출 검증 — 브라우저/쿠키 없이 동작하는지 확인
const params = new URLSearchParams({
  startType: 'S',
  orderDate: '20260625',
  orderBackDate: '',
  depTerId: '0001', // 동서울
  arrTerId: '9201', // 동대구
  depTime: '0000',
  arrTime: '',
  goBusGrade: '',
  goBackBusGrade: '',
});

(async () => {
  console.log('bustago API 직접 호출 시도 (쿠키 없음)...\n');

  const res = await fetch('https://www.bustago.or.kr/newweb/kr/ticket/ticketListJson3.do', {
    method: 'POST',
    headers: {
      'Content-Type': 'application/x-www-form-urlencoded; charset=UTF-8',
      'X-Requested-With': 'XMLHttpRequest',
      'Referer': 'https://www.bustago.or.kr/newweb/kr/ticket/ticket.do',
      'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36',
    },
    body: params.toString(),
  });

  console.log('HTTP 상태:', res.status);
  console.log('Content-Type:', res.headers.get('content-type'));

  const text = await res.text();
  console.log('\n응답 (첫 500자):', text.slice(0, 500));

  try {
    const data = JSON.parse(text);
    const list = data.ticketSingleList || [];
    console.log(`\n결과: ticketSingleList ${list.length}개`);
    if (list.length > 0) {
      console.log('첫 번째 항목:', list[0]);
      console.log('\n✅ 쿠키 없이 동작함 — fetch 전환 가능');
    } else {
      console.log('\n⚠️  응답은 왔지만 데이터 없음 (날짜/노선 문제일 수 있음)');
    }
  } catch {
    console.log('\n❌ JSON 파싱 실패 — 쿠키 또는 세션 필요할 수 있음');
  }
})();
