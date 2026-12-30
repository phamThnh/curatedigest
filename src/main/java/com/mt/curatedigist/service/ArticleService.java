package com.mt.curatedigist.service;

import com.mt.curatedigist.dto.AiEnrichmentResult;
import com.mt.curatedigist.entity.*;
import com.mt.curatedigist.exception.AiServiceException;
import com.mt.curatedigist.exception.ResourceNotFoundException;
import com.mt.curatedigist.exception.ScrapingFailedException;
import com.mt.curatedigist.repository.ArticleRepository;
import com.mt.curatedigist.repository.ChatMessageRepository;
import com.mt.curatedigist.repository.TagRepository;
import com.mt.curatedigist.util.PromptTemplates;
import org.springframework.data.domain.*;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.io.IOException;
import java.net.*;
import java.time.LocalDateTime;
import java.util.*;
import java.util.function.Function;
import java.util.stream.Collectors;

@Service
public class ArticleService {
    private final ArticleRepository articleRepository;
    private final TagRepository tagRepository;
    private final ChatMessageRepository chatMessageRepository;
    private final WebScraperService scraperService;
    private final GeminiAiService aiService;

    public ArticleService(ArticleRepository articleRepository,
                          TagRepository tagRepository,
                          ChatMessageRepository chatMessageRepository,
                          WebScraperService scraperService,
                          GeminiAiService aiService) {
        this.articleRepository = articleRepository;
        this.tagRepository = tagRepository;
        this.chatMessageRepository = chatMessageRepository;
        this.scraperService = scraperService;
        this.aiService = aiService;
    }

    // Scrape bằng Jsoup rồi gọi enrichAndSaveArticle(...)
    @Transactional
    public Article saveNewArticle(String url) {
        Map<String, String> map = scraperService.scrapeUrl(url);
        if (map == null) {
            throw new ScrapingFailedException("Không thể truy cập hoặc trích xuất nội dung từ URL: " + url);
        }
        String title = map.get("title");
        String thumbnailUrl = map.get("thumbnailUrl");
        String cleanContent = map.get("cleanContent");

        return enrichAndSaveArticle(url.trim(), title, thumbnailUrl, cleanContent);
    }

    // Lưu từ chế độ Dán tay (bỏ qua Jsoup)
    @Transactional
    public Article saveFromManualInput(String url, String title, String rawContent) {
        if (url == null || url.isBlank()) {
            throw new IllegalArgumentException("Đường dẫn bài gốc không được để trống.");
        }
        String cleanUrl = url.trim();
        validateHttpUrl(cleanUrl);

        if (rawContent == null || rawContent.isBlank()) {
            throw new IllegalArgumentException("Nội dung không được để trống.");
        }

        // Gán lại kết quả sau khi chuẩn hóa xuống dòng
        String cleanContent = rawContent.trim()
                .replace("\r\n", "\n")
                .replace("\r", "\n")
                .replaceAll("\\n{3,}", "\n\n")
                .trim();

        // Ưu tiên title do người dùng nhập; nếu trống thì lấy dòng đầu tiên
        String finalTitle;
        if (title != null && !title.isBlank()) {
            finalTitle = title.trim();
        } else {
            String firstLine = cleanContent.lines()
                    .map(String::trim)
                    .filter(s -> !s.isEmpty())
                    .findFirst()
                    .orElse("Bài viết không có tiêu đề");

            finalTitle = firstLine.length() > 120
                    ? firstLine.substring(0, 117).trim() + "..."
                    : firstLine;
        }

        return enrichAndSaveArticle(cleanUrl, finalTitle, null, cleanContent);
    }

    // Lọc danh sách bài viết theo bộ lọc người dùng chọn trên trang chủ
    @Transactional(readOnly = true)
    public Page<Article> getFilteredArticles(String status, String tag,
                                             Boolean favorite, String category,
                                             String keyword, String sort,
                                             int page, int size) {
        //tạo sort
        Sort.Direction direction = "oldest".equalsIgnoreCase(sort) ? Sort.Direction.ASC : Sort.Direction.DESC;
        Pageable pageable = PageRequest.of(page,size,Sort.by(direction,"createdAt"));

        //kiểm tra status
        ArticleStatus articleStatus = null;
        if(status != null && !status.isBlank()) {
            try {
                articleStatus = ArticleStatus.valueOf(status);
            } catch (IllegalArgumentException e) {
                return Page.empty(pageable);
            }
        }
        String cleanTag = null;
        if (tag != null && !tag.isBlank()) {
            String normalizedTag = tag.trim().replaceFirst("^#+", "").toLowerCase();
            if (!normalizedTag.isEmpty()) {
                cleanTag = normalizedTag;
            }
        }

        String cleanCategory = (category != null && !category.isBlank())
                ? category.trim().toLowerCase()
                : null;
        Boolean cleanFavorite = Boolean.TRUE.equals(favorite) ? Boolean.TRUE : null;

        String kwPattern = null;
        if (keyword != null && !keyword.isBlank()) {
            kwPattern = "%" + keyword.trim().toLowerCase() + "%";
        }
        //B1: phân trang và lấy danh sách ID
        Page<Long> idPage = articleRepository.findFilteredArticleIds(articleStatus,cleanTag,cleanFavorite,cleanCategory,kwPattern,pageable);
        List<Long> ids = idPage.getContent();
        if (ids.isEmpty()) {
            return new PageImpl<>(List.of(), pageable, idPage.getTotalElements());
        }
        //B2: lấy danh sách bài viết dựa vào id và giữ nguyên sắp xếp
        Map<Long, Article> articleMap = articleRepository.findAllByIdInWithTags(ids)
                .stream().collect(Collectors.toMap(Article::getId, Function.identity(),(a,b)->a));
        List<Article> articles = ids.stream().map(articleMap::get)
                .filter(Objects::nonNull).toList();

        return new PageImpl<>(articles,pageable,idPage.getTotalElements());
    }

    //Lấy danh sách danh mục phân biệt để hiển thị trên Sidebar và Mobile Filter
    @Transactional(readOnly = true)
    public List<String> getAllCategories() {
        List<String> categories = articleRepository.findAllDistinctCategories();
        if(categories.isEmpty()) return Collections.emptyList();
        return categories;
    }

    //Tìm bài viết theo id và gọi aiService.assistDeepReading(...)
    // theo chế độ được chọn (OUTLINE, TAKEAWAYS, ELI5, CRITICAL).
    @Transactional(readOnly = true)
    public String assistDeepReading(Long id, String mode) {
        if (id == null) {
            throw new IllegalArgumentException("Id bài viết không hợp lệ.");
        }
        String cleanMode = (mode != null && !mode.isBlank()) ? mode.trim().toUpperCase() : "OUTLINE";
        Article article = articleRepository.findByIdWithTags(id).orElseThrow(()->
                new IllegalArgumentException("Bài viết không tồn tại"));

        return aiService.assistDeepReading(article.getTitle(),article.getCleanContent(),mode);
    }

    @Transactional(readOnly = true)
    public Map<String, Long> getStatusStats() {
        Map<String,Long> map = new HashMap<>();
        map.put("total",articleRepository.count());
        map.put("unread",articleRepository.countByStatus(ArticleStatus.UNREAD));
        map.put("reading",articleRepository.countByStatus(ArticleStatus.READING));
        map.put("archived",articleRepository.countByStatus(ArticleStatus.ARCHIVED));
        return map;
    }

    @Transactional(readOnly = true)
    public List<Tag> getAllTags() {
        List<Tag> tags = tagRepository.findAllByOrderByNameAsc();
        return tags != null ? tags : Collections.emptyList();
    }

    // Mở bài đọc: cập nhật lastOpenedAt và chuyển UNREAD -> READING
    @Transactional
    public Article openArticleForReading(Long id) {
        Article article = articleRepository.findByIdWithTags(id)
                .orElseThrow(() -> new ResourceNotFoundException("Bài viết không tồn tại"));
        article.setLastOpenedAt(LocalDateTime.now());
        if (ArticleStatus.UNREAD.equals(article.getStatus())) {
            article.setStatus(ArticleStatus.READING);
        }
        return articleRepository.save(article);
    }

    // Đổi trạng thái đọc
    @Transactional
    public void updateStatus(Long id, ArticleStatus newStatus) {
        if (id == null) throw new IllegalArgumentException("Id không tồn tại");
        if (newStatus == null) throw new IllegalArgumentException("Trạng thái bài viết không hợp lệ");
        Article article = articleRepository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("Bài viết không tồn tại"));
        article.setStatus(newStatus);
        articleRepository.save(article);
    }

    // Đảo trạng thái Yêu thích
    @Transactional
    public boolean toggleFavorite(Long id) {
        if (id == null) throw new IllegalArgumentException("Id không tồn tại");
        Article article = articleRepository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("Bài viết không tồn tại"));

        boolean updated = !Boolean.TRUE.equals(article.getIsFavorite());
        article.setIsFavorite(updated);
        articleRepository.save(article);
        return updated;
    }

    // Xóa 1 bài viết (FK ON DELETE CASCADE tự dọn liên kết)
    @Transactional
    public void deleteArticle(Long id) {
        if (id == null) throw new IllegalArgumentException("Id không tồn tại");
        if (!articleRepository.existsById(id)) {
            throw new ResourceNotFoundException("Bài viết không tồn tại");
        }
        articleRepository.deleteById(id);
    }

    // Hàm dùng chung: gọi aiService.enrichArticle(), tính thời gian đọc, gắn tags và lưu DB
    private Article enrichAndSaveArticle(String url, String title, String thumbnailUrl, String cleanContent) {
        String safeUrl = truncate(url != null ? url.trim() : "", 1000);
        String safeTitle = truncate(
                (title != null && !title.isBlank()) ? title.trim() : safeUrl,
                500
        );
        String safeThumbnailUrl = (thumbnailUrl != null && !thumbnailUrl.isBlank())
                ? truncate(thumbnailUrl.trim(), 1000)
                : null;
        String safeContent = cleanContent != null ? cleanContent.trim() : "";

        AiEnrichmentResult result = aiService.enrichArticle(safeTitle, safeContent);
        if (result == null) {
            throw new AiServiceException("Dữ liệu AI trả về không hợp lệ");
        }

        String summary = formatSummary(result.getSummary());
        String category = truncate(
                (result.getCategory() != null && !result.getCategory().isBlank())
                        ? result.getCategory().trim()
                        : "Chưa phân loại",
                100
        );
        List<String> tags = result.getTag();

        int readingTimeMinutes = calculateReadingMinutes(safeContent);
        Article article = Article.builder()
                .url(safeUrl)
                .title(safeTitle)
                .thumbnailUrl(safeThumbnailUrl)
                .cleanContent(safeContent)
                .aiSummary(summary)
                .category(category)
                .readingTimeMinutes(readingTimeMinutes)
                .status(ArticleStatus.UNREAD)
                .isFavorite(false)
                .linkHealth(LinkHealthStatus.ALIVE)
                .lastHttpStatus(200)
                .tags(findOrCreateTags(tags))
                .build();

        return articleRepository.save(article);
    }

    // Tìm Tag theo tên, nếu chưa có thì tạo mới
    private Set<Tag> findOrCreateTags(List<String> tagNames) {
        Set<Tag> resolvedTags = new LinkedHashSet<>();
        if (tagNames == null || tagNames.isEmpty()) {
            return resolvedTags;
        }

        Set<String> normalizedTagNames = tagNames.stream()
                .map(this::normalizeTagName)
                .filter(s -> !s.isEmpty())
                .collect(Collectors.toCollection(LinkedHashSet::new));

        for (String name : normalizedTagNames) {
            Tag tag = tagRepository.findByNameIgnoreCase(name)
                    .orElseGet(() -> tagRepository.save(Tag.builder().name(name).build()));
            resolvedTags.add(tag);
        }
        return resolvedTags;
    }

    // Chuẩn hóa tagName (tối đa 50 ký tự khớp cột DB)
    private String normalizeTagName(String tagName) {
        if (tagName == null) return "";
        String cleaned = tagName.trim()
                .replaceFirst("^#+", "")
                .toLowerCase()
                .replaceAll("\\s+", "-");
        return truncate(cleaned, 50);
    }

    // Format List<String> summary thành chuỗi summary để lưu vào Article
    private String formatSummary(List<String> aiSummary) {
        if (aiSummary == null || aiSummary.isEmpty()) return "";
        return aiSummary.stream()
                .filter(s -> s != null && !s.isBlank())
                .map(String::trim)
                .limit(3)
                .collect(Collectors.joining("\n"));
    }

    // Đếm số từ và chia cho 200.0 (tối thiểu 1 phút)
    private int calculateReadingMinutes(String text) {
        if (text == null || text.isBlank()) return 1;
        int count = text.trim().split("\\s+").length;
        return Math.max(1, (int) Math.ceil(count / 200.0));
    }

    private void validateHttpUrl(String cleanUrl) {
        try {
            URI uri = new URI(cleanUrl);
            String scheme = uri.getScheme();
            if (scheme == null
                    || (!scheme.equalsIgnoreCase("http") && !scheme.equalsIgnoreCase("https"))
                    || uri.getHost() == null) {
                throw new IllegalArgumentException("URL không hợp lệ (chỉ hỗ trợ http/https): " + cleanUrl);
            }
        } catch (URISyntaxException e) {
            throw new IllegalArgumentException("URL không hợp lệ: " + cleanUrl);
        }
    }

    private String truncate(String value, int maxLength) {
        if (value == null || value.length() <= maxLength) return value;
        return value.substring(0, maxLength);
    }

    //=========PHÂN HỆ DỌN DẸP
    public LinkHealthStatus checkSingleUrlHealth(String url) {
        if (url == null || url.isBlank()) {
            return LinkHealthStatus.UNREACHABLE;
        }

        String cleanUrl = url.trim();
        HttpURLConnection conn = null;
        try {
            URI uri = URI.create(cleanUrl);
            String scheme = uri.getScheme();
            if (scheme == null || (!scheme.equalsIgnoreCase("http") && !scheme.equalsIgnoreCase("https"))) {
                return LinkHealthStatus.UNREACHABLE;
            }

            URL targetUrl = uri.toURL();
            conn = (HttpURLConnection) targetUrl.openConnection();
            conn.setRequestMethod("HEAD");
            conn.setInstanceFollowRedirects(true);
            conn.setConnectTimeout(5000);
            conn.setReadTimeout(5000);
            conn.setRequestProperty("User-Agent",
                    "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36");

            int code = conn.getResponseCode();

            // Một số trang chặn HEAD (405) dù mở GET vẫn sống
            if (code == HttpURLConnection.HTTP_BAD_METHOD) {
                conn.disconnect();
                conn = (HttpURLConnection) targetUrl.openConnection();
                conn.setRequestMethod("GET");
                conn.setInstanceFollowRedirects(true);
                conn.setConnectTimeout(5000);
                conn.setReadTimeout(5000);
                conn.setRequestProperty("User-Agent",
                        "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36");
                code = conn.getResponseCode();
            }

            if (code == HttpURLConnection.HTTP_NOT_FOUND || code == HttpURLConnection.HTTP_GONE) {
                return LinkHealthStatus.DEAD_404;
            }
            if (code >= 500) {
                return LinkHealthStatus.UNREACHABLE;
            }
            return LinkHealthStatus.ALIVE;

        } catch (Exception e) {
            // Bao gồm IllegalArgumentException (URI lỗi), MalformedURLException, IOException/SocketTimeoutException
            return LinkHealthStatus.UNREACHABLE;
        } finally {
            if (conn != null) {
                conn.disconnect();
            }
        }
    }

    //Quét toàn bộ bài viết trong DB, cập nhật linkHealth, lastHttpStatus,
    // lastCheckedAt và trả về thống kê (totalScanned, aliveCount, deadCount).
    public Map<String, Integer> scanDeadLinks() {
        List<Article> articles = articleRepository.findAll();
        int alive = 0;
        int dead = 0;
        LocalDateTime now = LocalDateTime.now();

        for (Article a : articles) {
            LinkHealthStatus health = checkSingleUrlHealth(a.getUrl());
            a.setLinkHealth(health);
            a.setLastCheckedAt(now);

            if (health == LinkHealthStatus.ALIVE) {
                a.setLastHttpStatus(200);
                alive++;
            } else {
                a.setLastHttpStatus(health == LinkHealthStatus.DEAD_404 ? 404 : 0);
                dead++;
            }
        }

        if (!articles.isEmpty()) {
            articleRepository.saveAll(articles);
        }

        return Map.of(
                "totalScanned", articles.size(),
                "aliveCount", alive,
                "deadCount", dead
        );
    }

    //Lấy danh sách bài viết có linkHealth != LinkHealthStatus.ALIVE.
    @Transactional(readOnly = true)
    public List<Article> getDeadLinkArticles() {
        List<Article> articles = articleRepository.findByLinkHealthNot(LinkHealthStatus.ALIVE);
        if(articles == null) return Collections.EMPTY_LIST;
        return articles;
    }

    //Tính mốc LocalDateTime.now().minusMonths(6)
    //và gọi articleRepository.findStaleArticles().
    public List<Article> getStaleArticles() {
        LocalDateTime expired = LocalDateTime.now().minusMonths(6);
        List<Article> articles = articleRepository.findStaleArticles(expired);
        if(articles == null) return Collections.EMPTY_LIST;
        return articles;
    }

    //Xóa hàng loạt bài viết theo danh sách ID.
    @Transactional
    public void deleteArticlesBatch(List<Long> ids) {
        if (ids == null) throw new IllegalArgumentException("Id không hợp lệ");
        articleRepository.deleteAllByIdInBatch(ids);
    }

    //Tìm Article nếu articleId != null (nếu null thì để article = null);
    // lưu câu hỏi (role = "USER") vào chatMessageRepository;
    // gọi PromptTemplates.buildArticleChatPrompt()
    // hoặc PromptTemplates.buildKnowledgeSearchPrompt();
    // gọi aiService.askChatbot(),
    // lưu câu trả lời (role = "ASSISTANT") vào DB và trả về kết quả.
    @Transactional
    public String askAiAssistant(String question, Long articleId) {
        if (question == null || question.isBlank()) {
            throw new IllegalArgumentException("Nội dung câu hỏi không hợp lệ");
        }
        String cleanQuestion = question.trim();

        // 1. Tìm bài viết nếu người dùng đang hỏi trong một bài cụ thể
        Article article = null;
        if (articleId != null) {
            article = articleRepository.findByIdWithTags(articleId)
                    .orElseThrow(() -> new ResourceNotFoundException("Bài viết không tồn tại"));
        }

        // 2. Lưu câu hỏi của người dùng (đổi Role.USER -> "USER" nếu ChatMessage.role là String)
        ChatMessage userMessage = new ChatMessage();
        userMessage.setRole(Role.USER);
        userMessage.setArticle(article);
        userMessage.setContent(cleanQuestion);
        chatMessageRepository.save(userMessage);

        // 3. Build prompt tương ứng với 2 chế độ
        String prompt;
        if (article != null) {
            String content = article.getCleanContent();
            if ((content == null || content.isBlank())
                    && article.getSummaryBullets() != null && !article.getSummaryBullets().isEmpty()) {
                content = String.join("\n- ", article.getSummaryBullets());
            }
            prompt = PromptTemplates.buildArticleChatPrompt(article.getTitle(), content, cleanQuestion);
        } else {
            List<Article> recentArticles = articleRepository
                    .findAll(PageRequest.of(0, 50, Sort.by(Sort.Direction.DESC, "id")))
                    .getContent();
            String articlesContext = buildArticlesContext(recentArticles);
            prompt = PromptTemplates.buildKnowledgeSearchPrompt(articlesContext, cleanQuestion);
        }

        // 4. Gọi Gemini lấy câu trả lời
        String aiAnswer = aiService.askChatbot(prompt);
        if (aiAnswer == null || aiAnswer.isBlank()) {
            aiAnswer = "Xin lỗi, hiện chưa thể tạo câu trả lời. Bạn vui lòng thử lại sau.";
        }

        // 5. Lưu câu trả lời của trợ lý vào DB (đổi Role.ASSISTANT -> "ASSISTANT" nếu role là String)
        ChatMessage assistantMessage = new ChatMessage();
        assistantMessage.setRole(Role.ASSISTANT);
        assistantMessage.setArticle(article);
        assistantMessage.setContent(aiAnswer);
        chatMessageRepository.save(assistantMessage);

        return aiAnswer;
    }

    private String buildArticlesContext(List<Article> articles) {
        if (articles == null || articles.isEmpty()) {
            return "";
        }

        StringBuilder sb = new StringBuilder();
        for (Article art : articles) {
            sb.append("- ID: ").append(art.getId())
                    .append(" | Link: /read/").append(art.getId())
                    .append(" | Tiêu đề: ")
                    .append(art.getTitle() != null && !art.getTitle().isBlank() ? art.getTitle().trim() : "Không có tiêu đề");

            if (art.getCategory() != null && !art.getCategory().isBlank()) {
                sb.append(" | Chủ đề: ").append(art.getCategory().trim());
            }

            if (art.getTags() != null && !art.getTags().isEmpty()) {
                String tagList = art.getTags().stream()
                        .map(tag -> tag.getName())
                        .filter(name -> name != null && !name.isBlank())
                        .collect(Collectors.joining(", "));
                if (!tagList.isEmpty()) {
                    sb.append(" | Tags: ").append(tagList);
                }
            }

            if (art.getSummaryBullets() != null && !art.getSummaryBullets().isEmpty()) {
                sb.append(" | Tóm tắt: ").append(String.join("; ", art.getSummaryBullets()));
            }

            sb.append("\n");
        }
        return sb.toString();
    }

    @Transactional(readOnly = true)
    public Map<String, Long> getDashboardStats() {
        Map<String, Long> stats = getStatusStats();
        stats.put("deadLinks", (long) getDeadLinkArticles().size());
        stats.put("staleArticles", (long) getStaleArticles().size());
        return stats;
    }

    //Tạo Pageable pageable = PageRequest.of(page, 20); nếu articleId != null gọi findByArticle_IdOrderByCreatedAtDesc(articleId, pageable), ngược lại gọi findByArticleIsNullOrderByCreatedAtDesc(pageable).
    @Transactional(readOnly = true)
    public Slice<ChatMessage> getChatHistory(Long articleId, int page) {
        int safePage = Math.max(page, 0);
        Pageable pageable = PageRequest.of(safePage, 20);

        if (articleId != null) {
            return chatMessageRepository.findByArticle_IdOrderByCreatedAtDesc(articleId, pageable);
        }
        return chatMessageRepository.findByArticleIsNullOrderByCreatedAtDesc(pageable);
    }
}