# 온밤 사내망

자캐 커뮤니티 웹게임 "온밤"입니다. `index.html` 한 파일이 게임 전체이고, 빌드 과정은 없습니다.

- 화면: `index.html` (Vercel이 main 브랜치를 그대로 배포)
- 서버: Supabase (계정, 사원 저장, 공유 문서고, 포스트잇, 사원 명부, 관리자)
- 데이터베이스 설계: `supabase/migrations/`
- Supabase 주소와 공개(publishable) 키는 `index.html` 안의 `SB_URL`, `SB_KEY`에 있습니다. 브라우저에 드러나도 되는 값이고, 실제 잠금은 행 단위 보안 정책이 맡습니다.
- 맨 처음 입사한 계정이 관리자가 됩니다.
- 수치(가격, 확률, 시간)는 `index.html` 스크립트 맨 위 상수에 모여 있습니다.
