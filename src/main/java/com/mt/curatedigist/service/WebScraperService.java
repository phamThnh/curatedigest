package com.mt.curatedigist.service;

import com.mt.curatedigist.exception.ScrapingFailedException;
import lombok.extern.slf4j.Slf4j;
import org.jsoup.Jsoup;
import org.jsoup.nodes.Document;
import org.jsoup.nodes.Element;
import org.jsoup.select.Elements;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;

import java.net.URI;
import java.net.URISyntaxException;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

@Service
@Slf4j
public class WebScraperService {

    private static final String BROWSER_USER_AGENT =
            "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36";

    private static final String BLOCK_SELECTOR = "h1, h2, h3, h4, p, li, blockquote, pre";

    private static final String NOISE_SELECTOR =
            "script, style, noscript, iframe, nav, header, footer, aside, form, button, svg, " +
                    ".advertisement, .ads, .related-news, .box-tinlienquan, .comment-box";

    private static final String SPECIFIC_BODY_SELECTOR =
            "[itemprop=articleBody], .detail-content, .fck_detail, .article-content, .post-content, .entry-content";

    private static final int MIN_MAIN_ELEMENT_CHARS = 150;

    private static final String WEB_BLOCKED_MSG =
            "Trang web chặn trích xuất tự động. Hãy sao chép nội dung bài viết và dùng chế độ Dán văn bản thủ công.";

    @Value("${scraper.connect-timeout-ms:${gemini.api.connect-timeout-ms:10000}}")
    private int connectTimeOutMs = 10000;

    public Map<String, String> scrapeUrl(String url) {
        if (url == null || url.isBlank()) {
            throw new ScrapingFailedException("URL không được để trống");
        }

        String cleanURL = url.trim();
        URI uri;
        try {
            uri = new URI(cleanURL);
            String scheme = uri.getScheme();
            if (scheme == null
                    || (!scheme.equalsIgnoreCase("http") && !scheme.equalsIgnoreCase("https"))
                    || uri.getHost() == null) {
                throw new ScrapingFailedException("URL không hợp lệ (chỉ hỗ trợ http/https): " + cleanURL);
            }
        } catch (URISyntaxException e) {
            throw new ScrapingFailedException("URL không hợp lệ: " + cleanURL);
        }

        boolean isFacebook = isFacebookHost(uri.getHost());

        try {
            Document document = Jsoup.connect(cleanURL)
                    .userAgent(BROWSER_USER_AGENT)
                    .header("Accept-Language", "vi-VN,vi;q=0.9,en-US;q=0.8,en;q=0.7")
                    .timeout(connectTimeOutMs)
                    .followRedirects(true)
                    .get();

            return parseDocument(document, cleanURL, isFacebook);

        } catch (ScrapingFailedException e) {
            throw e;
        } catch (Exception e) {
            log.warn("Không thể scrape URL [{}]: {}", cleanURL, e.getMessage());
            if (isFacebook) {
                throw new ScrapingFailedException(WEB_BLOCKED_MSG);
            }
            throw new ScrapingFailedException("Không thể truy cập hoặc trích xuất nội dung từ URL: " + cleanURL);
        }
    }

    // Package-private để WebScraperServiceTest kiểm thử trực tiếp bằng HTML mẫu không cần mạng
    Map<String, String> parseDocument(Document document, String cleanURL, boolean isFacebook) {
        // 1. Lấy title (ưu tiên og:title, fallback sang <title> và cleanURL)
        String title = extractMetaText(document, "meta[property=og:title]");
        if (title.isEmpty()) {
            title = document.title() != null ? document.title().trim() : "";
        }
        if (title.isEmpty()) {
            title = cleanURL;
        }
        title = truncate(title, 500);

        // 2. Lấy thumbnailUrl (dùng absUrl để chuyển link tương đối thành tuyệt đối)
        String thumbnailUrl = extractMetaUrl(document, "meta[property=og:image]");
        if (thumbnailUrl.isEmpty()) {
            thumbnailUrl = extractMetaUrl(document, "meta[name=twitter:image]");
        }
        thumbnailUrl = truncate(thumbnailUrl, 1000);

        // 3. Trích xuất nội dung chính giữ nguyên cấu trúc đoạn văn
        String cleanContent = extractCleanContent(document);

        // 4. Xử lý Facebook login wall hoặc trang chặn bot không trích xuất được văn bản
        if (isFacebook) {
            String ogDesc = extractMetaText(document, "meta[property=og:description]");
            if (looksLikeLoginWall(cleanContent) && !looksLikeLoginWall(ogDesc)) {
                cleanContent = ogDesc;
            }
            if (looksLikeLoginWall(cleanContent)) {
                throw new ScrapingFailedException(WEB_BLOCKED_MSG);
            }
        } else if (cleanContent.isBlank()) {
            throw new ScrapingFailedException(WEB_BLOCKED_MSG);
        }

        Map<String, String> result = new HashMap<>();
        result.put("title", title);
        result.put("thumbnailUrl", thumbnailUrl);
        result.put("cleanContent", cleanContent);
        return result;
    }

    // Package-private để dễ viết Unit Test lọc thẻ nhiễu và giữ cấu trúc đoạn văn
    String extractCleanContent(Document doc) {
        // Loại bỏ các thành phần rác không thuộc nội dung bài viết
        doc.select(NOISE_SELECTOR).remove();

        Element mainElement = findBestContentElement(doc);
        if (mainElement == null) {
            return "";
        }

        // Lọc các khối văn bản có cấu trúc để giữ ngắt đoạn rõ ràng
        Elements blocks = mainElement.select(BLOCK_SELECTOR);
        List<String> paragraphs = new ArrayList<>();

        for (Element el : blocks) {
            // Bỏ qua thẻ bọc ngoài nếu bên trong đã có thẻ khối con (tránh lặp chữ kiểu <blockquote><p>...</p></blockquote>)
            if (el.select(BLOCK_SELECTOR).size() > 1) {
                continue;
            }

            String tag = el.tagName().toLowerCase();
            // Với <pre> (đoạn code), dùng wholeText() để giữ nguyên xuống dòng và thụt lề
            String text = "pre".equals(tag)
                    ? el.wholeText().trim()
                    : el.text().replaceAll("\\s+", " ").trim();

            if (text.isEmpty()) {
                continue;
            }

            if ("li".equals(tag)) {
                paragraphs.add("• " + text);
            } else {
                paragraphs.add(text);
            }
        }

        // Nếu trang không dùng thẻ ngữ nghĩa (chỉ dùng <div>), fallback về text thuần
        if (paragraphs.isEmpty()) {
            return mainElement.text().replaceAll("\\s+", " ").trim();
        }

        return String.join("\n\n", paragraphs);
    }

    private Element findBestContentElement(Document doc) {
        // Tầng 1: Ưu tiên các vùng thân bài đặc thù (báo Việt, blog chuẩn schema)
        Element bestSpecific = findLongestElement(doc.select(SPECIFIC_BODY_SELECTOR), MIN_MAIN_ELEMENT_CHARS);
        if (bestSpecific != null) {
            return bestSpecific;
        }

        // Tầng 2: Chọn thẻ <article> dài nhất (tránh bắt nhầm thẻ tin liên quan ngắn)
        Element bestArticle = findLongestElement(doc.select("article"), MIN_MAIN_ELEMENT_CHARS);
        if (bestArticle != null) {
            return bestArticle;
        }

        // Tầng 3: Fallback sang <main>, rồi tới <article> bất kỳ (cho bài ngắn), cuối cùng là <body>
        Element main = doc.selectFirst("main");
        if (main != null && main.text().trim().length() >= MIN_MAIN_ELEMENT_CHARS) {
            return main;
        }

        Element anyArticle = findLongestElement(doc.select("article"), 1);
        if (anyArticle != null) {
            return anyArticle;
        }

        return main != null ? main : doc.body();
    }

    private Element findLongestElement(Elements candidates, int minChars) {
        Element best = null;
        int maxLen = minChars - 1;
        for (Element candidate : candidates) {
            int len = candidate.text().replaceAll("\\s+", " ").trim().length();
            if (len > maxLen) {
                maxLen = len;
                best = candidate;
            }
        }
        return best;
    }

    private String extractMetaText(Document doc, String cssQuery) {
        Element meta = doc.selectFirst(cssQuery);
        return meta != null ? meta.attr("content").trim() : "";
    }

    private String extractMetaUrl(Document doc, String cssQuery) {
        Element meta = doc.selectFirst(cssQuery);
        if (meta == null) return "";
        String absUrl = meta.absUrl("content");
        return !absUrl.isEmpty() ? absUrl.trim() : meta.attr("content").trim();
    }

    private String truncate(String value, int maxLength) {
        if (value == null || value.length() <= maxLength) {
            return value;
        }
        return value.substring(0, maxLength);
    }

    private boolean isFacebookHost(String host) {
        if (host == null) return false;
        String h = host.toLowerCase();
        return h.equals("facebook.com") || h.endsWith(".facebook.com")
                || h.equals("fb.com") || h.endsWith(".fb.com")
                || h.equals("fb.watch") || h.endsWith(".fb.watch");
    }

    private boolean looksLikeLoginWall(String text) {
        if (text == null || text.isBlank()) return true;
        String lower = text.toLowerCase();
        return lower.contains("log in or sign up")
                || lower.contains("log into facebook")
                || lower.contains("you must log in")
                || lower.contains("đăng nhập facebook")
                || lower.contains("đăng nhập hoặc đăng ký");
    }
}