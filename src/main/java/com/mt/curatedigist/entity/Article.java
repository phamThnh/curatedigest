package com.mt.curatedigist.entity;
import jakarta.persistence.*;
import lombok.*;

import java.time.LocalDateTime;
import java.util.*;

@Entity
@Table(name = "articles")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class Article {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "url", nullable = false, length = 1000)
    private String url;

    @Column(name = "title", nullable = false, length = 500)
    private String title;

    @Column(name = "thumbnail_url", length = 1000)
    private String thumbnailUrl;

    @Lob
    @Column(name = "clean_content")
    private String cleanContent;

    @Column(name = "ai_summary", columnDefinition = "TEXT")
    private String aiSummary;

    @Column(name = "category", length = 100)
    private String category;

    @Column(name = "reading_time_minutes")
    private Integer readingTimeMinutes;

    @Column(name = "status", nullable = false, length = 20)
    @Enumerated(EnumType.STRING)
    private ArticleStatus status;

    @Column(name = "is_favorite", nullable = false)
    private Boolean isFavorite;

    @Column(name = "link_health", nullable = false, length = 20)
    @Enumerated(EnumType.STRING)
    private LinkHealthStatus linkHealth;

    @Column(name = "last_http_status")
    private Integer lastHttpStatus;

    @Column(name = "last_checked_at")
    private LocalDateTime lastCheckedAt;

    @Column(name = "last_opened_at")
    private LocalDateTime lastOpenedAt;

    @Column(name = "created_at", nullable = false, updatable = false)
    private LocalDateTime createdAt;

    @ManyToMany(fetch = FetchType.LAZY)
    @JoinTable(name = "article_tags",
            joinColumns = @JoinColumn(name = "article_id"),
            inverseJoinColumns = @JoinColumn(name = "tag_id"))
    @Builder.Default
    private Set<Tag> tags = new HashSet<>();

    @PrePersist
    protected void onCreate() {
        if (readingTimeMinutes == null) readingTimeMinutes = 1;
        if (status == null) status = ArticleStatus.UNREAD;
        if (isFavorite == null) isFavorite = false;
        if (linkHealth == null) linkHealth = LinkHealthStatus.ALIVE;
        if (createdAt == null) createdAt = LocalDateTime.now();
    }

    //Tách chuỗi aiSummary theo \n thành danh sách
    //3 gạch đầu dòng để hiển thị trên JSP.
    public List<String> getSummaryBullets() {
        if(aiSummary == null) return Collections.EMPTY_LIST;

        //b1. tách chuỗi thành 3 gạch dòng theo /n hoặc /r/n
        //b2. bỏ space đầu và cuối
        //b3. bỏ dòng trống
        //b4. bỏ gạch dòng
        return Arrays.stream(aiSummary.split("\\r?\\n"))
                .map(String::trim)
                .filter(s->!s.isEmpty())
                .map(s->s.replaceFirst("^[+*•-]\\s*",""))
                .limit(3)
                .toList();
    }

}
