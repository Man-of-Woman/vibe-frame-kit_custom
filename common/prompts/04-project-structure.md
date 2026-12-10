# 04. 프로젝트 구조 생성 프롬프트

아래 내용을 채운 뒤 {{AGENT_NAME}}에 그대로 붙여넣어 사용하세요.

```text
아래 MVP 계획서를 바탕으로 AI 서비스 개발 프로젝트의 기본 폴더 구조를 제안하고 생성해줘.

## MVP 계획서
여기에 MVP 계획서를 붙여넣어줘.

## 사용할 기술 스택
- Backend:
- AI API:
- Agent Workflow:
- Vector DB:
- Frontend:
- 기타:

## 구조 생성 기준
- Python과 FastAPI 기반 백엔드 구조를 기본으로 해줘.
- LangChain 또는 LangGraph로 확장 가능한 구조를 고려해줘.
- OpenAI API 또는 {{AGENT_NAME}} API를 환경 변수로 연동할 수 있게 해줘.
- FAISS 또는 ChromaDB 확장 가능 위치를 고려해줘.
- React, Next, Nuxt 프론트엔드를 나중에 붙일 수 있게 해줘.
- 실제 API Key나 비밀번호는 절대 작성하지 말고 `.env.example`만 만들어줘.

## 요청 사항
다음 항목을 포함해줘.

- 생성할 폴더 구조
- 각 폴더와 파일의 역할
- `.env.example` 예시
- `requirements.txt` 초안
- README 초기 내용
- 실행 방법

기존 파일이 있다면 먼저 확인하고, 기존 코드를 임의로 삭제하지 말아줘.
```


