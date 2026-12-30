package com.mt.curatedigist.controller;

import com.mt.curatedigist.entity.Article;
import com.mt.curatedigist.entity.ArticleStatus;
import com.mt.curatedigist.service.ArticleService;
import org.springframework.data.domain.Page;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.servlet.mvc.support.RedirectAttributes;

import java.util.HashMap;
import java.util.List;
import java.util.Map;

@Controller
public class ArticleController {
    private static final int DEFAULT_PAGE_SIZE = 9;
    private final ArticleService articleService;

    public ArticleController(ArticleService  articleService) {
        this.articleService = articleService;
    }
    @GetMapping({"/", "/articles"})
    public String showDashboard(@RequestParam(required = false) String status,
                                @RequestParam(required = false) String tag,
                                @RequestParam(required = false) Boolean favorite,
                                @RequestParam(required = false) String category,
                                @RequestParam(required = false) String q,
                                @RequestParam(required = false) String tab,
                                @RequestParam(defaultValue = "newest") String sort,
                                @RequestParam(defaultValue = "0") int page,
                                @RequestParam(defaultValue = "9") int size,
                                Model model) {

        boolean isCleanupTab = tab != null && "cleanup".equalsIgnoreCase(tab.trim());

        if (isCleanupTab) {
            model.addAttribute("deadArticles", articleService.getDeadLinkArticles());
            model.addAttribute("staleArticles", articleService.getStaleArticles());
            model.addAttribute("articles", List.of());
            model.addAttribute("currentPage", 0);
            model.addAttribute("totalPages", 0);
            model.addAttribute("totalElements", 0L);
        } else {
            int safePage = Math.max(page, 0);
            int safeSize = (size < 1 || size > 50) ? DEFAULT_PAGE_SIZE : size;
            Page<Article> articlePage = articleService.getFilteredArticles(status, tag, favorite, category, q, sort, safePage, safeSize);

            // Nếu ?page vượt quá tổng số trang (vd: sau khi xóa bài cuối trang), lùi về trang cuối hợp lệ
            if (articlePage.getTotalPages() > 0 && safePage >= articlePage.getTotalPages()) {
                safePage = articlePage.getTotalPages() - 1;
                articlePage = articleService.getFilteredArticles(status, tag, favorite, category, q, sort, safePage, safeSize);
            }

            model.addAttribute("articles", articlePage.getContent());
            model.addAttribute("currentPage", articlePage.getNumber());
            model.addAttribute("totalPages", articlePage.getTotalPages());
            model.addAttribute("totalElements", articlePage.getTotalElements());
        }

        Map<String, Long> stats = articleService.getStatusStats();
        model.addAttribute("tags", articleService.getAllTags());
        model.addAttribute("categories", articleService.getAllCategories());

        model.addAttribute("totalCount", stats.getOrDefault("total", 0L));
        model.addAttribute("unreadCount", stats.getOrDefault("unread", 0L));
        model.addAttribute("readingCount", stats.getOrDefault("reading", 0L));
        model.addAttribute("archivedCount", stats.getOrDefault("archived", 0L));

        model.addAttribute("activeTab", isCleanupTab ? "cleanup" : tab);
        return "index";
    }

    //Gọi articleService.openArticleForReading(id) và trả về reader.jsp
    @GetMapping("/read/{id}")
    public String viewReader(@PathVariable Long id, Model model) {
        if(id == null) throw new IllegalArgumentException("Id truyền vào không hợp lệ");
        Article article = articleService.openArticleForReading(id);
        model.addAttribute("article",article);
        return "reader";
    }

    //Fallback cho form HTML truyền thống(hoạt động ngay cả khi chưa nối AJAX app.js),
    // lưu xong redirect về / kèm flash message success/error
    @PostMapping("/api/articles")
    public String saveArticleFromForm(@RequestParam("url") String url,
                                      @RequestParam(value = "title", required = false) String title,
                                      @RequestParam(value = "rawContent", required = false) String rawContent,
                                      RedirectAttributes redirectAttributes) {
        try {
            if (rawContent != null && !rawContent.isBlank()) {
                articleService.saveFromManualInput(url, title, rawContent);
            } else {
                articleService.saveNewArticle(url);
            }
            redirectAttributes.addFlashAttribute("success","Đã lưu bài viết và tóm tắt thành công!");
        } catch (Exception e) {
            redirectAttributes.addFlashAttribute("error",e.getMessage());
        }
        return "redirect:/";
    }
    //Nhận url (và tùy chọn title, rawContent).
    // Nếu có rawContent thì gọi articleService.saveFromManualInput(...),
    // ngược lại gọi articleService.saveNewArticle(url)
    // và trả về JSON bài viết vừa lưu.
    @PostMapping("/api/articles/save")
    @ResponseBody
    public ResponseEntity<?> saveArticle(@RequestBody Map<String, String> payload) {
        String url = payload.get("url");
        String title = payload.get("title");
        String rawContent = payload.get("rawContent");

        Article saved = (rawContent != null && !rawContent.isBlank())
                ? articleService.saveFromManualInput(url,title,rawContent)
                : articleService.saveNewArticle(url);

        return ResponseEntity.status(HttpStatus.OK).body(saved);
    }

    // Gọi articleService.assistDeepReading(id, mode) và trả về
    // JSON {"mode", "content"} cho Trợ lý đọc sâu On-demand.
    @PostMapping("/api/articles/{id}/ai-assist")
    @ResponseBody
    public ResponseEntity<Map<String,String>> assistDeepReading(@PathVariable Long id,
                                                                @RequestBody Map<String, String> payload) {
        if(id == null) throw new IllegalArgumentException("ID bài viết không hợp lệ");
        Map<String, String> map = new HashMap<>();
        String rawMode = payload != null ? payload.get("mode") : null;
        String mode = (rawMode != null && !rawMode.isBlank()) ? rawMode.trim().toUpperCase() : "OUTLINE";

        String content = articleService.assistDeepReading(id,mode);
        map.put("mode",mode);
        map.put("content",content);
        return ResponseEntity.status(HttpStatus.OK).body(map);
    }
    // Cập nhật trạng thái đọc.
    @PatchMapping("/api/articles/{id}/status")
    @ResponseBody
    public ResponseEntity<Void> updateStatus(@PathVariable Long id,
                                             @RequestBody Map<String, String> payload) {
        String rawStatus = payload.get("status");
        if(rawStatus == null || rawStatus.isBlank())
            throw new IllegalArgumentException("Trạng thái bài viết không được để trống");
        ArticleStatus status;
        try {
            status = ArticleStatus.valueOf(rawStatus.trim().toUpperCase());
        } catch (IllegalArgumentException e) {
            throw new IllegalArgumentException("Trạng thái bài viết không hợp lệ: " + rawStatus);
        }
        articleService.updateStatus(id,status);
        return ResponseEntity.noContent().build();
    }

    //Bật/tắt yêu thích
    @PatchMapping("/api/articles/{id}/favorite")
    @ResponseBody
    public ResponseEntity<Map<String,Boolean>> toggleFavorite(@PathVariable Long id) {
        return ResponseEntity.ok(Map.of("isFavorite",articleService.toggleFavorite(id)));
    }

    @DeleteMapping("/api/articles/{id}")
    @ResponseBody
    public ResponseEntity<Void> deleteArticle(@PathVariable Long id) {
        articleService.deleteArticle(id);
        return ResponseEntity.noContent().build();
    }

    //Kích hoạt quét link chết thủ công và trả về kết quả thống kê.
    @PostMapping("/api/articles/scan-dead-links")
    @ResponseBody
    public ResponseEntity<Map<String, Integer>> scanDeadLinks() {
        Map<String ,Integer> map = articleService.scanDeadLinks();
        return ResponseEntity.status(HttpStatus.OK).body(map);
    }

    //Xóa hàng loạt bài viết đã chọn.
    @DeleteMapping("/api/articles/batch")
    @ResponseBody
    public ResponseEntity<Void> deleteBatch(@RequestBody List<Long> ids) {
        articleService.deleteArticlesBatch(ids);
        return ResponseEntity.noContent().build();
    }
}
