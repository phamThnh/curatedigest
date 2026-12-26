package com.mt.curatedigist.entity;

import jakarta.persistence.*;
import lombok.*;

import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;

@Entity
@Table(name = "digests")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class Digest {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    //Tiêu đề bản tin
    @Column(name = "title",length = 500)
    private String title;

    //Đoạn mở đầu (3–4 câu) do Gemini AI sinh ra để kết nối chủ đề
    //giữa các bài viết trong bản tin.
    @Column(name = "introNote", columnDefinition = "TEXT")
    private String introNote;

    //Chuỗi đường dẫn thân thiện, duy nhất (unique = true)
    //dùng để truy cập công khai tại /p/{slug} mà không lộ ID nội bộ.
    @Column(name = "publicSlug", unique = true)
    private String publicSlug;

    //Danh sách các bài viết nằm trong bản tin.
    @ManyToMany(fetch = FetchType.LAZY)
    @JoinTable(name = "digest_articles",
                joinColumns = @JoinColumn(name = "digest_id"),
                inverseJoinColumns = @JoinColumn(name = "article_id"))
    @Builder.Default
    private List<Article> articles = new ArrayList<>();

    @Column(name = "created_at", nullable = false, updatable = false)
    private LocalDateTime createdAt;

    @PrePersist
    protected void onCreate() {
        if(this.createdAt == null) this.createdAt = LocalDateTime.now();
    }
}
