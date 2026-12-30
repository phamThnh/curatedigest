package com.mt.curatedigist.service;

import com.mt.curatedigist.entity.Article;
import com.mt.curatedigist.entity.ArticleStatus;
import com.mt.curatedigist.entity.Digest;
import com.mt.curatedigist.exception.ResourceNotFoundException;
import com.mt.curatedigist.repository.ArticleRepository;
import com.mt.curatedigist.repository.DigestRepository;
import org.hibernate.Hibernate;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.text.Normalizer;
import java.util.Collections;
import java.util.List;
import java.util.Locale;
import java.util.UUID;
import java.util.concurrent.ThreadLocalRandom;
import java.util.regex.Pattern;

@Service
public class DigestService {
    private static final int MAX_SLUG_BASE_LENGTH = 100;
    private static final Pattern NON_ALPHANUMERIC = Pattern.compile("[^a-z0-9\\s_-]");
    private static final Pattern MULTI_DASH = Pattern.compile("[\\s_-]+");
    private static final Pattern EDGE_DASH = Pattern.compile("^-+|-+$");

    private final DigestRepository digestRepository;
    private final ArticleRepository articleRepository;
    private final GeminiAiService aiService;

    public DigestService(DigestRepository digestRepository, ArticleRepository articleRepository, GeminiAiService aiService) {
        this.digestRepository = digestRepository;
        this.articleRepository = articleRepository;
        this.aiService = aiService;
    }

    //Lấy danh sách Article (nếu articleIds rỗng thì
    // gọi findTop5ByStatusOrderByCreatedAtDesc(ArticleStatus.UNREAD),
    // ngược lại gọi findAllById(articleIds)),
    // gọi aiService.generateDigestIntro(),
    // tạo slug duy nhất bằng toSlug(),
    // gán digest.setArticles(selectedArticles) và lưu Digest.
    @Transactional
    public Digest createWeeklyDigest(String title, List<Long> articleIds) {
        List<Article> articles = null;
        if(articleIds == null) articles = articleRepository.findTop5ByStatusOrderByCreatedAtDesc(ArticleStatus.UNREAD);
        else articles = articleRepository.findAllByIdInWithTags(articleIds);

        if (articles == null) throw new ResourceNotFoundException("Không tìm thấy bài viết để tạo bản tin");

        Digest digest = new Digest();
        //lấy danh sách title của article
        List<String> titles = articles.stream().map(Article::getTitle).toList();

        String digestIntro = aiService.generateDigestIntro(titles);
        if(digestIntro == null || digestIntro.isBlank()) digestIntro = "Bản tin không có đoạn giới thiệu";

        String cleanTitle = (title != null && !title.isBlank()) ? title : "Bản tin không có tiêu đề";
        digest.setIntroNote(digestIntro);
        digest.setTitle(cleanTitle);
        digest.setArticles(articles);
        digest.setPublicSlug(toSlug(cleanTitle));

        return digestRepository.save(digest);
    }

    //Gọi digestRepository.findAllWithArticles()
    public List<Digest> getAllDigests() {
        List<Digest> digests = digestRepository.findAllWithArticles();
        if(digests.isEmpty()) return Collections.EMPTY_LIST;
        return digests;
    }

    //Gọi digestRepository.findByPublicSlugWithArticles(slug),
    // ném ResourceNotFoundException nếu không tồn tại.
    @Transactional(readOnly = true)
    public Digest getByPublicSlug(String slug) {
        Digest digest = digestRepository.findByPublicSlugWithArticles(slug)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Không tìm thấy bản tin"));

        if (digest.getArticles() != null) {
            digest.getArticles().forEach(article -> Hibernate.initialize(article.getTags()));
        }
        return digest;
    }

    //Xóa bản tin
    @Transactional
    public void deleteDigest(Long id) {
        if(id == null) throw new IllegalArgumentException("Id không hợp lệ");
        digestRepository.deleteById(id);
    }

    //Chuyển tiêu đề tiếng Việt có dấu sang chữ thường không dấu,
    // nối bằng - và thêm 4 ký tự ngẫu nhiên để tránh trùng lặp.
    private String toSlug(String input) {
        if (input == null || input.isBlank()) {
            return "ban-tin-khong-co-tieu-de-" + random4Chars();
        }

        String temp = input.trim()
                .toLowerCase(Locale.ROOT)
                .replace('đ', 'd');

        temp = Normalizer.normalize(temp, Normalizer.Form.NFD)
                .replaceAll("\\p{InCombiningDiacriticalMarks}+", "");

        temp = NON_ALPHANUMERIC.matcher(temp).replaceAll("");
        temp = MULTI_DASH.matcher(temp).replaceAll("-");
        temp = EDGE_DASH.matcher(temp).replaceAll("");

        // Cắt tối đa 100 ký tự để khi ghép thêm "-xxxx" vẫn luôn <= 120 ký tự của cột PUBLIC_SLUG
        if (temp.length() > MAX_SLUG_BASE_LENGTH) {
            temp = temp.substring(0, MAX_SLUG_BASE_LENGTH);
            temp = EDGE_DASH.matcher(temp).replaceAll("");
        }

        if (temp.isEmpty()) {
            return "ban-tin-khong-co-tieu-de-" + random4Chars();
        }

        return temp;
    }
    private static String random4Chars() {
        return UUID.randomUUID().toString().substring(0,4);
    }
}
