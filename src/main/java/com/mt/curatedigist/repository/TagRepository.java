package com.mt.curatedigist.repository;

import com.mt.curatedigist.entity.Tag;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Optional;

@Repository
public interface TagRepository extends JpaRepository<Tag, Long> {
    //Tìm thẻ theo tên để tránh tạo trùng lặp
    @Query("SELECT t FROM Tag t WHERE LOWER(t.name) = LOWER(:name)")
    Optional<Tag> findByNameIgnoreCase(@Param("name") String name);

    //Lấy toàn bộ danh sách thẻ theo thứ tự bảng chữ cái hiển thị lên Sidebar.
    @Query("SELECT t FROM Tag t ORDER BY t.name ASC")
    List<Tag> findAllByOrderByNameAsc();
}
