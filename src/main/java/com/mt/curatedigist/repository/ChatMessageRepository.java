package com.mt.curatedigist.repository;

import com.mt.curatedigist.entity.ChatMessage;
import org.springframework.data.domain.Pageable;
import org.springframework.data.domain.Slice;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;



@Repository
public interface ChatMessageRepository extends JpaRepository<ChatMessage,Long> {
    //Lấy lịch sử chat phân trang (mới nhất trước, dùng PageRequest.of(page, 20)) của 1 bài viết cụ thể.
    @Query("SELECT c FROM ChatMessage c WHERE c.article.id = :articleId ORDER BY c.createdAt DESC")
    Slice<ChatMessage> findByArticle_IdOrderByCreatedAtDesc(@Param("articleId") Long articleId, Pageable pageable);

    //Lấy lịch sử chat phân trang (mới nhất trước, dùng PageRequest.of(page, 20)) của phiên chat toàn kho tri thức.
    @Query("SELECT c FROM ChatMessage c WHERE c.article IS NULL ORDER BY c.createdAt DESC")
    Slice<ChatMessage> findByArticleIsNullOrderByCreatedAtDesc(Pageable pageable);
}
