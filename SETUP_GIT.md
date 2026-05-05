# GitHub 업로드 가이드

이 폴더를 그대로 GitHub에 올리는 절차입니다. **이 파일(`SETUP_GIT.md`)은 업로드 후 삭제해도 됩니다.**

---

## 0단계 — 사전 준비 (한 번만)

```bash
# Git 설치 확인
git --version

# 본인 정보 등록 (이미 했다면 생략)
git config --global user.name  "Your Name"
git config --global user.email "you@example.com"
```

---

## 1단계 — GitHub에서 빈 리포지토리 만들기

1. https://github.com/new 접속
2. **Repository name**: 예) `ltv-churn-competition`
3. **Public** 선택
4. ⚠️ **`Add a README file`, `Add .gitignore`, `Add a license` 모두 체크 해제**
   (이 폴더에 이미 있으므로 충돌 방지)
5. **Create repository** 클릭
6. 생성된 리포지토리 URL 복사 (예: `https://github.com/USERNAME/ltv-churn-competition.git`)

---

## 2단계 — 로컬에서 push

압축을 푼 후 해당 폴더에서 터미널 실행:

```bash
cd ltv-churn-competition

# 마지막으로 .gitignore가 잘 동작하는지 확인 (실제 추가될 파일 미리보기)
git init
git add .
git status        # ← 여기서 data/, *.pkl 같은 게 안 보여야 정상

# 첫 커밋
git commit -m "Initial commit: 한국데이터정보과학회 SAS KOREA 제2회 경진대회 참가 코드"

# 원격 저장소 연결 (URL은 본인 것으로)
git branch -M main
git remote add origin https://github.com/USERNAME/ltv-churn-competition.git

# 업로드
git push -u origin main
```

> 처음 push할 때 GitHub 로그인을 요구하면, **Personal Access Token** 또는 **SSH 키** 인증을 사용하세요.
> 비밀번호 인증은 더 이상 지원되지 않습니다.

---

## 3단계 — push 완료 후 확인

- GitHub에서 리포지토리 페이지 새로고침 → 파일들이 올라가 있고 README가 렌더링되어야 함
- `data/` 폴더에는 `README.md`만 보이고 CSV가 보이지 않아야 함 ← 정상

---

## 🔄 이후 변경사항 push하기

```bash
git add .
git commit -m "변경 내용 요약"
git push
```

---

## 🚨 자주 만나는 문제

### 1) `git push` 시 "Authentication failed"
- HTTPS는 이제 비밀번호 대신 **Personal Access Token (PAT)** 필요
- GitHub → Settings → Developer settings → Personal access tokens → "Generate new token (classic)"
- `repo` 권한 체크 → 토큰 발급 후 push 시 비밀번호 자리에 붙여넣기

### 2) `git push` 시 "rejected — non-fast-forward"
- 원격에 README 등이 이미 있을 때 발생
  ```bash
  git pull origin main --rebase --allow-unrelated-histories
  git push -u origin main
  ```

### 3) `.gitignore` 추가했는데도 데이터 파일이 추적됨
- `git add` 전이라면 그냥 다시 `git add .` 하면 됨
- 이미 커밋했다면:
  ```bash
  git rm --cached data/*.csv
  git commit -m "Stop tracking data files"
  ```

### 4) 노트북 출력이 너무 커서 push가 느리거나 거절됨
- 출력을 지우고 다시 커밋:
  ```bash
  pip install nbstripout
  nbstripout notebooks/*.ipynb
  git add notebooks/
  git commit -m "Strip notebook outputs"
  git push
  ```

---

## ✅ 마지막 점검 (push 전에 한 번 더)

- [ ] `data/` 폴더에 CSV가 들어 있지 않다 (있어도 .gitignore에 의해 제외됨 — `git status`로 확인)
- [ ] 노트북 안에 본인 이메일/이름/계정 경로가 남아있지 않다
- [ ] README.md의 "팀명", "회고" 부분을 본인 톤으로 한 번 더 다듬었다
- [ ] 리포지토리 설명(GitHub 페이지 우측 About)도 한 줄 적어주면 좋다
