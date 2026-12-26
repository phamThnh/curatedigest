package com.mt.curatedigist.entity;

import jakarta.persistence.*;
import lombok.*;

import java.time.LocalDateTime;

@Entity
@Table(name = "chat_messages")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class ChatMessage {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "article_id", nullable = false)
    private Article article;

    //Phân biệt người gửi: "USER" (câu hỏi của bạn)
    //hoặc "ASSISTANT" (câu trả lời của AI).
    @Enumerated(EnumType.STRING)
    @Column(name = "role", nullable = false)
    private Role role;

    //Nội dung chi tiết của tin nhắn. Dùng kiểu TEXT vì
    // câu trả lời của AI thường dài hơn giới hạn 255 ký tự của VARCHAR.
    @Column(nullable = false, columnDefinition = "TEXT")
    private String content;

    //Thời điểm gửi tin nhắn, dùng để sắp xếp đúng
    //thứ tự hội thoại khi lấy 20 tin gần nhất.
    @Column(name = "created_at",nullable = false, updatable = false)
    private LocalDateTime createdAt;

    @PrePersist
    protected void onCreate() {
        if(this.createdAt == null) this.createdAt = LocalDateTime.now();
    }
}
