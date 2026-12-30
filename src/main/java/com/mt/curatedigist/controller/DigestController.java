package com.mt.curatedigist.controller;

import com.mt.curatedigist.entity.Article;
import com.mt.curatedigist.entity.Digest;
import com.mt.curatedigist.service.ArticleService;
import com.mt.curatedigist.service.DigestService;
import org.springframework.http.ResponseEntity;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.*;

import java.util.ArrayList;
import java.util.Collection;
import java.util.List;
import java.util.Map;

@Controller
public class DigestController {
    private final DigestService digestService;
    private final ArticleService articleService;

    public DigestController(DigestService digestService, ArticleService articleService) {
        this.digestService = digestService;
        this.articleService = articleService;
    }

    @GetMapping("/digests")
    public String showDigestList(Model model) {
        List<Article> articles = articleService
                .getFilteredArticles("UNREAD", null, null, null, null, "newest", 0, 100)
                .getContent();

        model.addAttribute("digests", digestService.getAllDigests());
        model.addAttribute("unreadArticles", articles);
        model.addAttribute("viewMode", "LIST");
        return "digest";
    }

    @GetMapping("/p/{slug}")
    public String viewPublicDigest(@PathVariable String slug, Model model) {
        Digest digest = digestService.getByPublicSlug(slug);
        model.addAttribute("digest", digest); // sửa từ "digests" -> "digest"
        model.addAttribute("viewMode", "PUBLIC");
        return "digest";
    }

    @PostMapping("/api/digests/create")
    @ResponseBody
    public ResponseEntity<Map<String,String>> createDigest(@RequestBody Map<String, Object> payload) {
        Object rawTitle = payload != null ? payload.get("title") : null;
        String title = rawTitle != null ? rawTitle.toString().trim() : "";

        List<Long> articleIds = new ArrayList<>();
        Object obj = payload != null ? payload.get("articleIds") : null;

        if (obj instanceof Collection<?> collection) {
            for (Object item : collection) {
                if (item instanceof Number number) {
                    articleIds.add(number.longValue());
                } else if (item instanceof String str && !str.isBlank()) {
                    try {
                        articleIds.add(Long.parseLong(str.trim()));
                    } catch (NumberFormatException ignored) {
                    }
                }
            }
        }

        Digest digest = digestService.createWeeklyDigest(title, articleIds);
        return ResponseEntity.ok(Map.of(
                "publicSlug", digest.getPublicSlug(),
                "title", digest.getTitle()
        ));
    }

    @DeleteMapping("/api/digests/{id}")
    @ResponseBody
    public ResponseEntity<Void> deleteDigest(@PathVariable Long id) {
        digestService.deleteDigest(id);
        return ResponseEntity.noContent().build();
    }
}