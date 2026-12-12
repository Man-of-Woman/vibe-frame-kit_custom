# PC 간 작업 맥락 동기화 사용 매뉴얼 (`vibe-frame-kit`)

데스크탑과 노트북(Windows 11 및 macOS/Linux) 사이에서 **개발 환경**, **`.env` 환경변수 구조**, **AI 에이전트 작업 맥락(커뮤니케이션 데이터)** 을 충돌·유실 없이 일관되게 유지하기 위한 실전 사용 가이드입니다.

---

## 1. 동작 원리 한눈에 보기

이 키트는 크게 두 가지 레이어로 동작합니다.

1. **전역(Global) AI 규칙 & 스킬 (`install/install.ps1` / `install/install.sh`로 1회 설치)**
   - 설치 스크립트를 실행하면 PC에 설치된 AI 에이전트(**Gemini(Antigravity)**, **Claude**, **Codex**, **Muse**, **OpenCode**)를 대상으로 전역 규칙과 `pc-context-sync` 스킬을 등록합니다.
   - 이후 **어떤 프로젝트를 열든** AI가 자동으로 작업 맥락 복원·시크릿 보호·핸드오프 정리를 수행합니다.
2. **프로젝트별 Git 동기화 (`.context/handoff.md` 또는 `docs/context/handoff.md`)**
   - AI 앱의 로컬 DB를 복사하지 않고, 프로젝트 내부의 가벼운 Markdown 문서에 작업 상태와 의사결정을 기록해 Git으로 주고받습니다.

### 맥락 유지 수준 (`handoff.md` + `walkthrough/` 결합)
- **`.context/handoff.md` (단기 스냅샷 · 자동 복원)**: 매 `핸드오프` 시 직전 세션의 완료 내역, 현재 상태, 다음 할 일, `.env` 키 변경 사항으로 **덮어쓰기** 갱신됩니다. 새 PC에서 대화를 시작하면 전역 규칙에 의해 **자동으로 가장 먼저 읽혀** 적은 토큰으로 즉시 작업을 이어갈 수 있습니다.
- **`walkthrough/` 및 Git 히스토리 (장기 누적 · 필요 시 참조)**: 작업별 상세 기록(지시사항 원문, 변경 파일, 검증 결과 등)은 `walkthrough/YYYYMMDD_순번_커밋메시지.md`에 **덮어쓰기 없이 누적**되며, 과거 `handoff.md` 변경 이력도 Git 커밋 히스토리에 그대로 남습니다. 매 세션 시작 시 전체 `walkthrough/`를 자동 로드하지는 않지만, 이전 결정 배경이 필요할 때 해당 문서를 찾아 읽어 전체 맥락을 복원할 수 있습니다.
- **동기화 제외 대상**: 채팅창의 중간 시행착오·사소한 질의응답 원문이나 로컬 AI 앱의 내부 대화 목록 자체는 동기화되지 않으며, **핵심 지시·결정·결과물** 중심으로 유지됩니다.

> [!IMPORTANT]
> **절대 원칙**: 프로젝트 폴더는 **OneDrive / Google Drive / Dropbox / 바탕화면 / 문서** 바깥 경로(예: `D:\workspace\...` 또는 `C:\dev\...`)에 두세요. 클라우드 동기화 폴더 안에서는 `.git` 파일 손상 및 잠금 오류가 발생합니다.

---

## 2. 최초 1회 세팅 (데스크탑 & 노트북)

양쪽 PC에서 **최초 1회만** 실행하면 됩니다.

### Step 1. `vibe-frame-kit_custom` 클론
```powershell
mkdir D:\workspace -Force
cd D:\workspace
git clone https://github.com/Man-of-Woman/vibe-frame-kit_custom.git
cd vibe-frame-kit_custom
```

### Step 2. 전역 규칙 및 스킬 설치 실행
Windows에서는 설치된 에이전트를 자동 감지하고 Git 줄바꿈 설정(`core.autocrlf = false`)까지 함께 적용할 수 있습니다.
```powershell
powershell -ExecutionPolicy Bypass -File .\install\install.ps1 -AutoDetect -ConfigureGit
```
*(특정 도구만 지정하려면 `-Tool gemini,claude,codex`, 대화형으로 고르려면 `-Interactive` 또는 옵션 없이 실행하세요.)*

macOS / Linux에서는 아래처럼 실행합니다:
```bash
chmod +x ./install/install.sh
./install/install.sh        # 대화형 선택 (또는 ./install/install.sh -t gemini)
```

**설치 스크립트가 배포하는 주요 경로:**
- **Gemini (Antigravity)**: `~/.gemini/config/AGENTS.md`, `~/.gemini/config/skills/pc-context-sync/SKILL.md`
- **Claude (Desktop / Code CLI)**: `~/.claude/CLAUDE.md`, `~/.claude/skills/pc-context-sync/SKILL.md`
- **Codex (Cursor 등)**: `~/.codex/AGENTS.md`, `~/.agents/skills/pc-context-sync/SKILL.md`
- **Muse**: `~/.config/muse/AGENTS.md`, `~/.config/muse/skills/pc-context-sync/SKILL.md`
- **OpenCode**: `~/.config/opencode/AGENTS.md`, `~/.config/opencode/skills/pc-context-sync/SKILL.md`

---

## 3. 일상 사용법 (AI 에이전트와 함께 쓰기)

전역 설치를 마쳤다면, 개별 프로젝트에 별도 스크립트를 복사하지 않아도 됩니다.

### ① 작업 시작할 때 (PC 이동 직후)
1. 해당 프로젝트 폴더로 이동해 최신 코드를 받습니다(또는 AI에게 요청):
   ```powershell
   git pull --rebase
   ```
2. Antigravity 등 AI 에이전트에서 새 대화를 시작하면 전역 규칙에 따라 `.context/handoff.md` (또는 `docs/context/handoff.md`)와 `.env.example`을 **자동으로 확인**해 직전 상태와 다음 할 일을 브리핑합니다.
   *(필요 시 `"이전 PC 작업 내용과 .env 상태 확인하고 이어서 진행하자."`처럼 요청해도 됩니다.)*

### ② 작업 마치고 다른 PC로 이동할 때
1. AI 에이전트에게 공식 종료 명령어를 입력합니다:
   > **`핸드오프`**
   *(또는 `"마무리해 줘"`, `"정리하고 푸시해 줘"`라고 요청할 수 있습니다.)*
2. AI가 `pc-context-sync` 스킬을 실행하여:
   - `.gitignore`에 `.env`, `.env.*`(단 `!.env.example` 제외), `*.pem`, `*.key`가 차단되어 있는지 확인
   - `.context/handoff.md`에 현재 PC, 완료 내역, 다음 할 일, 새로 추가된 `.env` 키 이름 기록
   - 민감 파일이 스테이징되지 않았는지 점검 후 `git commit` & `git push` 수행

---

## 4. `.env` (API 키·비밀번호) 관리 규칙

1. **`.env` 파일은 절대 Git에 올리지 않습니다.** (`.gitignore`로 차단)
2. 개발 중 새로운 환경변수(예: `STRIPE_API_KEY`)가 추가되면:
   - 내 PC의 `.env`에 실제 키 값을 넣고,
   - `.env.example`에는 **`STRIPE_API_KEY=your_stripe_api_key_here`** 처럼 키 이름과 예시 값만 추가해 커밋합니다.
3. 다른 PC로 옮겨 작업을 시작하면 AI가 `.env.example`과 로컬 `.env`의 키 이름을 비교해 **누락된 키 이름만** 알려줍니다(실제 시크릿 값은 출력하지 않음). 해당 키 값만 로컬 `.env`에 채워 넣으시면 됩니다.

---

## 5. 문제 해결 (Troubleshooting)

| 증상 | 원인 및 해결 방법 |
| :--- | :--- |
| **`이 시스템에서 스크립트를 실행할 수 없습니다`** | 명령 앞에 `powershell -ExecutionPolicy Bypass -File ...` 을 붙이거나, PowerShell에서 `Set-ExecutionPolicy -Scope CurrentUser RemoteSigned` 를 1회 실행하세요. |
| **`git pull --rebase` 중 충돌(Conflict) 발생** | 같은 파일의 같은 줄을 양쪽 PC에서 수정한 경우입니다. 충돌 파일을 열어 수정 후 `git add <파일>` → `git rebase --continue` 를 실행하세요. 취소하려면 `git rebase --abort` 를 입력합니다. |
| **전역 규칙/스킬이 최신 버전이 아닐 때** | `D:\workspace\vibe-frame-kit_custom`에서 `git pull --rebase` 후 `.\install\install.ps1 -AutoDetect -ConfigureGit`를 다시 실행하면 최신 규칙과 스킬로 갱신됩니다. |
| **다른 PC에서 AI가 이전 대화를 기억 못 할 때** | 작업 종료 시 `.context/handoff.md` (또는 `docs/context/handoff.md`)를 갱신하고 `git push` 했는지 확인하세요. 새 PC에서는 `git pull` 후 해당 파일을 먼저 읽도록 요청하면 맥락이 복원됩니다. |
