package com.mt.curatedigist.repository;

import com.mt.curatedigist.entity.Digest;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Optional;

@Repository
public interface DigestRepository extends JpaRepository<Digest,Long> {
    //Lấy danh sách bản tin đã tạo
    @Query("SELECT DISTINCT d FROM Digest d LEFT JOIN FETCH d.articles ORDER BY d.createdAt DESC")
    List<Digest> findAllWithArticles();

    //Tìm bản tin công khai theo đường dẫn slug kèm danh sách bài viết.
    @Query("SELECT DISTINCT d FROM Digest d LEFT JOIN FETCH d.articles WHERE d.publicSlug = :slug ORDER BY d.createdAt DESC")
    Optional<Digest> findByPublicSlugWithArticles(@Param("slug") String slug);

    //Kiểm tra trùng slug trước khi lưu.
    @Query("SELECT COUNT(d) > 0 FROM Digest d WHERE d.publicSlug = :publicSlug")
    boolean existsByPublicSlug(@Param("publicSlug") String publicSlug);

}
