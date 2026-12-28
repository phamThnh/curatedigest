package com.mt.curatedigist.repository;

import com.mt.curatedigist.entity.Article;
import com.mt.curatedigist.entity.ArticleStatus;
import com.mt.curatedigist.entity.LinkHealthStatus;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.time.LocalDateTime;
import java.util.List;
import java.util.Optional;

@Repository
public interface ArticleRepository extends JpaRepository<Article, Long> {
    //Lấy toàn bộ bài viết kèm tags
    @Query("SELECT DISTINCT a FROM Article a LEFT JOIN FETCH a.tags ORDER BY a.createdAt DESC")
    List<Article> findAllWithTags();

    //Lấy chi tiết 1 bài viết kèm tags.
    @Query("SELECT DISTINCT a FROM Article a LEFT JOIN FETCH a.tags WHERE a.id = :id")
    Optional<Article> findByIdWithTags(@Param("id") Long id);

    //Lọc bài viết theo trạng thái.
    @Query("SELECT DISTINCT a FROM Article a LEFT JOIN FETCH a.tags WHERE a.status = :status ORDER BY a.createdAt DESC")
    List<Article> findByStatusWithTags(@Param("status") ArticleStatus status);

    //Lọc bài viết yêu thích.
    @Query("SELECT DISTINCT a FROM Article a LEFT JOIN FETCH a.tags WHERE a.isFavorite = true ORDER BY a.createdAt DESC")
    List<Article> findFavoritesWithTags();

    //Lọc bài viết theo tên thẻ
    @Query("SELECT DISTINCT a FROM Article a LEFT JOIN FETCH a.tags WHERE EXISTS (SELECT 1 FROM a.tags t WHERE LOWER(t.name) = LOWER(:tagName)) ORDER BY a.createdAt DESC")
    List<Article> findByTagNameWithTags(@Param("tagName") String tagName);

    //Tìm kiếm nhanh theo từ khóa
    @Query("SELECT DISTINCT a FROM Article a LEFT JOIN FETCH a.tags WHERE LOWER(a.title) LIKE LOWER(CONCAT('%',:kw,'%')) OR LOWER(a.aiSummary) LIKE LOWER(CONCAT('%',:kw,'%')) ORDER BY a.createdAt DESC")
    List<Article> searchByKeyword(@Param("kw") String keyword);

    //Lấy danh sách bài viết bị link chết/lỗi.
    @Query("SELECT a FROM Article a LEFT JOIN FETCH a.tags WHERE a.linkHealth <> :linkHealth ORDER BY a.createdAt DESC")
    List<Article> findByLinkHealthNot(@Param("linkHealth") LinkHealthStatus linkHealth);

    //Tìm các bài viết lưu quá 6 tháng chưa mở đọc.
    @Query("SELECT a FROM Article a LEFT JOIN FETCH a.tags WHERE a.status = com.mt.curatedigist.entity.ArticleStatus.UNREAD AND a.createdAt < :cutoffDate AND a.lastOpenedAt IS NULL ORDER BY a.createdAt DESC")
    List<Article> findStaleArticles(@Param("cutoffDate") LocalDateTime cutoffDate);

    //Lấy nhanh 5 bài chưa đọc mới nhất để tạo Bản tin tuần tự động
    List<Article> findTop5ByStatusOrderByCreatedAtDesc(@Param("status") ArticleStatus status);

    @Query("SELECT DISTINCT a FROM Article LEFT JOIN FETCH a.tags WHERE" +
            "(:status IS NULL OR a.status = :status)" +
            "AND (:favorite IS NULL OR a.favorite = :favorite)" +
            "AND (:tag IS NULL OR EXISTS (SELECT 1 FROM a.tags t WHERE LOWER(t.name) = :tag))" +
            "AND (kwPattern IS NULL OR LOWER(a.title) LIKE :kwPattern OR LOWER(a.aiSummary) = :kwPattern)" +
            "ORDER BY a.createdAt DESC")
    List<Article> filterArticles(
            @Param("status") ArticleStatus status,
            @Param("tag") String tag,
            @Param("favorite") Boolean favorite,
            @Param("kwPattern") String kwPattern
    );
}
