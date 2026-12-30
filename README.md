# CurateDigest Lite

Hệ thống lưu trữ, tóm tắt bài viết bằng AI (Google Gemini), đọc tập trung (Reader Mode), dọn dẹp link chết/bài bám bụi, tạo bản tin tuần (Weekly Digest) và trợ lý Chatbot AI hỏi đáp theo bài viết hoặc toàn kho tri thức.

- **Stack:** Spring Boot 3.3.5, Java 21, Spring Data JPA (chuẩn BCNF), JSP + JSTL + Tailwind CSS CDN, Jsoup 1.18.3, H2 / MySQL 8.x, Google Gemini API (`gemini-3.5-flash-lite`).

## 1. Cấu hình môi trường

Sao chép `.env.example` thành `.env` và điền `GEMINI_API_KEY`:

```powershell
Copy-Item .env.example .env
```

Biến môi trường chính:
- `GEMINI_API_KEY`: API key của Google Gemini.
- `GEMINI_API_URL`: endpoint mặc định `https://generativelanguage.googleapis.com/v1beta/models/gemini-3.5-flash-lite:generateContent`.

## 2. Chạy ứng dụng (H2 mặc định)

```powershell
.\mvnw.cmd spring-boot:run
```

Truy cập:
- Trang chủ: `http://localhost:8080/`
- Quản lý bản tin: `http://localhost:8080/digests`
- H2 Console: `http://localhost:8080/h2-console` (JDBC URL: `jdbc:h2:file:./data/curatedigest`)

## 3. Chuyển sang MySQL 8.x

Cấu hình `spring.datasource` trong `src/main/resources/application.yml` hoặc truyền qua biến môi trường (`SPRING_DATASOURCE_URL`, `SPRING_DATASOURCE_USERNAME`, `SPRING_DATASOURCE_PASSWORD`).

## 4. Chạy kiểm thử

```powershell
.\mvnw.cmd test
```
