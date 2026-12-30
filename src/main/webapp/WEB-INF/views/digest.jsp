<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fn" uri="jakarta.tags.functions" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<c:set var="ctx" value="${pageContext.request.contextPath}" />
<c:set var="isListMode" value="${viewMode eq 'LIST'}" />
<c:choose>
    <c:when test="${isListMode}">
        <c:set var="resolvedPageTitle" value="Bản tin tuần — CurateDigest Lite" />
    </c:when>
    <c:when test="${not empty digest and not empty digest.title}">
        <c:set var="resolvedPageTitle" value="${digest.title} — CurateDigest Lite" />
    </c:when>
    <c:otherwise>
        <c:set var="resolvedPageTitle" value="Tạp chí chọn lọc — CurateDigest Lite" />
    </c:otherwise>
</c:choose>
<!DOCTYPE html>
<html lang="vi">
<jsp:include page="head.jsp">
    <jsp:param name="pageTitle" value="${resolvedPageTitle}" />
</jsp:include>

<body class="bg-slate-50 font-sans text-slate-800 antialiased min-h-screen flex flex-col">

    <!-- ==================== FLOATING TOAST CONTAINER ==================== -->
    <div id="toastContainer"
         class="fixed top-20 right-4 z-50 flex flex-col gap-2 w-[calc(100vw-2rem)] max-w-sm pointer-events-none"
         aria-live="polite"></div>

    <c:choose>
        <%-- ===================================================================== --%>
        <%-- CHẾ ĐỘ 1: QUẢN LÝ & TẠO BẢN TIN (/digests — viewMode == 'LIST')       --%>
        <%-- ===================================================================== --%>
        <c:when test="${isListMode}">

            <!-- Navbar -->
            <header class="sticky top-0 z-30 bg-white/95 backdrop-blur border-b border-slate-200">
                <div class="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 h-16 flex items-center justify-between gap-4">
                    <a href="${ctx}/" class="flex items-center gap-2 group shrink-0">
                        <span class="inline-flex items-center justify-center w-9 h-9 rounded-lg bg-blue-600 text-white shadow-sm group-hover:bg-blue-700 transition">
                            <svg class="w-5 h-5" fill="none" stroke="currentColor" stroke-width="2" viewBox="0 0 24 24">
                                <path stroke-linecap="round" stroke-linejoin="round" d="M12 6.253v13m0-13C10.832 5.477 9.246 5 7.5 5S4.168 5.477 3 6.253v13C4.168 18.477 5.754 18 7.5 18s3.332.477 4.5 1.253m0-13C13.168 5.477 14.754 5 16.5 5c1.747 0 3.332.477 4.5 1.253v13C19.832 18.477 18.247 18 16.5 18c-1.746 0-3.332.477-4.5 1.253" />
                            </svg>
                        </span>
                        <span class="text-lg font-bold tracking-tight text-slate-900">
                            Curate<span class="text-blue-600">Digest</span>
                        </span>
                    </a>

                    <nav class="flex items-center gap-2">
                        <a href="${ctx}/"
                           class="inline-flex items-center gap-1.5 px-3 py-2 text-sm font-medium text-slate-600 hover:text-slate-900 hover:bg-slate-100 rounded-lg transition">
                            &larr; Thư viện bài viết
                        </a>
                        <a href="${ctx}/?tab=cleanup"
                           class="hidden sm:inline-flex items-center gap-1.5 px-3 py-2 text-sm font-medium text-slate-600 hover:text-slate-900 hover:bg-slate-100 rounded-lg transition">
                            Dọn dẹp kho
                        </a>
                    </nav>
                </div>
            </header>

            <!-- Main Workspace -->
            <main id="digestManagePage" class="max-w-7xl w-full mx-auto px-4 sm:px-6 lg:px-8 py-7 flex-1 space-y-8">

                <!-- Page Hero + Nút Tạo nhanh 5 bài chưa đọc -->
                <section class="bg-white rounded-2xl border border-slate-200 p-6 flex flex-col md:flex-row md:items-center justify-between gap-4 shadow-sm">
                    <div>
                        <div class="flex items-center gap-2">
                            <h1 class="text-2xl font-bold text-slate-900">Bản tin tuần &amp; Tạp chí chia sẻ</h1>
                            <span class="px-2.5 py-0.5 text-xs font-semibold rounded-full bg-blue-50 text-blue-700 border border-blue-100">
                                Weekly Digest
                            </span>
                        </div>
                        <p class="mt-1 text-sm text-slate-500 max-w-2xl">
                            Đóng gói các bài viết hay trong kho tri thức thành một trang tạp chí điện tử gọn đẹp để tự ôn tập cuối tuần hoặc gửi link công khai <code class="px-1.5 py-0.5 rounded bg-slate-100 text-slate-700 text-xs">/p/{slug}</code> cho bạn bè.
                        </p>
                    </div>

                    <div class="flex items-center gap-2 shrink-0">
                        <button type="button"
                                id="quickDigest5Btn"
                                <c:if test="${empty unreadArticles}">disabled</c:if>
                                class="inline-flex items-center justify-center gap-2 px-4 py-2.5 text-sm font-semibold text-white bg-blue-600 hover:bg-blue-700 disabled:bg-slate-300 disabled:cursor-not-allowed rounded-xl shadow-sm transition">
                            <span id="quickDigestSpinner" class="spinner hidden"></span>
                            <svg class="w-4 h-4" fill="none" stroke="currentColor" stroke-width="2" viewBox="0 0 24 24">
                                <path stroke-linecap="round" stroke-linejoin="round" d="M13 10V3L4 14h7v7l9-11h-7z" />
                            </svg>
                            <span id="quickDigestBtnText">Tạo nhanh 5 bài chưa đọc</span>
                        </button>
                    </div>
                </section>

                <!-- 2-Column Layout: Form Tạo Bản Tin (Trái) + Danh Sách Bản Tin Đã Tạo (Phải) -->
                <div class="grid grid-cols-1 lg:grid-cols-12 gap-6 items-start">

                    <!-- CỘT TRÁI: TẠO BẢN TIN TÙY CHỌN -->
                    <section class="lg:col-span-5 bg-white rounded-2xl border border-slate-200 overflow-hidden shadow-sm">
                        <div class="px-5 py-4 border-b border-slate-100 bg-slate-50/70">
                            <h2 class="text-base font-bold text-slate-900">Tạo bản tin mới</h2>
                            <p class="text-xs text-slate-500 mt-0.5">
                                Đặt tiêu đề và chọn các bài chưa đọc bạn muốn đưa vào số tạp chí này.
                            </p>
                        </div>

                        <form id="createDigestForm" class="p-5 space-y-4">
                            <div>
                                <label for="digestTitleInput" class="block text-xs font-semibold text-slate-700 mb-1.5">
                                    Tiêu đề bản tin
                                </label>
                                <input type="text"
                                       id="digestTitleInput"
                                       name="title"
                                       maxlength="255"
                                       placeholder="VD: Tổng hợp công nghệ &amp; AI tuần này..."
                                       class="w-full px-3.5 py-2.5 text-sm bg-slate-50 border border-slate-300 rounded-xl focus:outline-none focus:ring-2 focus:ring-blue-500/30 focus:border-blue-500 focus:bg-white transition" />
                                <p class="mt-1 text-[11px] text-slate-400">
                                    Để trống nếu muốn hệ thống tự đặt tiêu đề theo tuần hiện tại.
                                </p>
                            </div>

                            <!-- Danh sách bài viết chưa đọc để tick chọn -->
                            <div>
                                <div class="flex items-center justify-between gap-2 mb-2">
                                    <span class="text-xs font-semibold text-slate-700">
                                        Bài viết chưa đọc (<c:out value="${fn:length(unreadArticles)}" />)
                                    </span>
                                    <c:if test="${not empty unreadArticles}">
                                        <div class="flex items-center gap-2 text-xs">
                                            <button type="button"
                                                    id="selectTop5UnreadBtn"
                                                    class="text-blue-600 hover:text-blue-700 font-medium">
                                                Chọn 5 bài đầu
                                            </button>
                                            <span class="text-slate-300">|</span>
                                            <button type="button"
                                                    id="clearDigestSelectionBtn"
                                                    class="text-slate-500 hover:text-slate-700">
                                                Bỏ chọn
                                            </button>
                                        </div>
                                    </c:if>
                                </div>

                                <c:choose>
                                    <c:when test="${not empty unreadArticles}">
                                        <div id="unreadArticlesPicker"
                                             class="max-h-96 overflow-y-auto divide-y divide-slate-100 border border-slate-200 rounded-xl bg-slate-50/40">
                                            <c:forEach items="${unreadArticles}" var="art">
                                                <label class="flex items-start gap-3 p-3 hover:bg-blue-50/40 cursor-pointer transition">
                                                    <input type="checkbox"
                                                           value="${art.id}"
                                                           class="digest-article-checkbox mt-1 w-4 h-4 rounded border-slate-300 text-blue-600 focus:ring-blue-500 shrink-0" />
                                                    <div class="min-w-0 flex-1">
                                                        <p class="text-sm font-medium text-slate-800 line-clamp-2 leading-snug">
                                                            <c:out value="${art.title}" />
                                                        </p>
                                                        <div class="mt-1 flex flex-wrap items-center gap-2 text-[11px] text-slate-400">
                                                            <span class="px-1.5 py-0.5 rounded bg-white border border-slate-200 text-slate-600 font-medium">
                                                                <c:out value="${not empty art.category ? art.category : 'Chưa phân loại'}" />
                                                            </span>
                                                            <span><c:out value="${not empty art.readingTimeMinutes ? art.readingTimeMinutes : 1}" /> phút đọc</span>
                                                        </div>
                                                    </div>
                                                </label>
                                            </c:forEach>
                                        </div>
                                    </c:when>
                                    <c:otherwise>
                                        <div class="p-6 text-center border border-dashed border-slate-300 rounded-xl bg-slate-50">
                                            <p class="text-sm text-slate-500">
                                                Hiện không còn bài viết <strong>Chưa đọc</strong> nào trong kho.
                                            </p>
                                            <a href="${ctx}/" class="inline-block mt-2 text-xs font-semibold text-blue-600 hover:underline">
                                                + Lưu thêm bài viết mới &rarr;
                                            </a>
                                        </div>
                                    </c:otherwise>
                                </c:choose>
                            </div>

                            <div class="pt-2 flex items-center justify-between gap-3 border-t border-slate-100">
                                <span class="text-xs text-slate-500">
                                    Đã chọn: <strong id="selectedDigestArticleCount" class="text-blue-600">0</strong> bài
                                </span>
                                <button type="submit"
                                        id="createDigestSubmitBtn"
                                        disabled
                                        class="inline-flex items-center justify-center gap-2 px-4 py-2.5 text-sm font-semibold text-white bg-slate-900 hover:bg-slate-800 disabled:bg-slate-300 disabled:cursor-not-allowed rounded-xl transition">
                                    <span id="createDigestSpinner" class="spinner hidden"></span>
                                    <span id="createDigestBtnText">Xuất bản bản tin</span>
                                </button>
                            </div>
                        </form>
                    </section>

                    <!-- CỘT PHẢI: DANH SÁCH BẢN TIN ĐÃ XUẤT BẢN -->
                    <section class="lg:col-span-7 space-y-4">
                        <div class="flex items-center justify-between">
                            <h2 class="text-base font-bold text-slate-900">
                                Danh sách bản tin đã tạo
                                <span class="ml-1 text-sm font-normal text-slate-500">
                                    (<span id="digestTotalCount"><c:out value="${fn:length(digests)}" /></span>)
                                </span>
                            </h2>
                        </div>

                        <div id="digestListContainer" class="space-y-4">
                            <c:choose>
                                <c:when test="${not empty digests}">
                                    <c:forEach items="${digests}" var="item">
                                        <article class="digest-card bg-white rounded-2xl border border-slate-200 p-5 shadow-sm hover:shadow-md hover:border-slate-300 transition space-y-4"
                                                 data-digest-id="${item.id}">
                                            <div class="flex items-start justify-between gap-4">
                                                <div class="min-w-0 flex-1 space-y-1.5">
                                                    <div class="flex flex-wrap items-center gap-2 text-xs">
                                                        <span class="px-2 py-0.5 font-semibold rounded-md bg-blue-50 text-blue-700 border border-blue-100">
                                                            <c:out value="${fn:length(item.articles)}" /> bài viết
                                                        </span>
                                                        <c:if test="${not empty item.createdAt}">
                                                            <span class="text-slate-400">
                                                                Tạo ngày <c:out value="${fn:substring(item.createdAt, 0, 10)}" />
                                                            </span>
                                                        </c:if>
                                                    </div>

                                                    <h3 class="text-lg font-bold text-slate-900 leading-snug">
                                                        <a href="${ctx}/p/${item.publicSlug}"
                                                           target="_blank"
                                                           rel="noopener noreferrer"
                                                           class="hover:text-blue-600 transition">
                                                            <c:out value="${item.title}" />
                                                        </a>
                                                    </h3>

                                                    <p class="text-xs font-mono text-slate-400 truncate">
                                                        /p/<c:out value="${item.publicSlug}" />
                                                    </p>
                                                </div>
                                            </div>

                                            <!-- Preview nhanh tối đa 3 tiêu đề bài bên trong -->
                                            <c:if test="${not empty item.articles}">
                                                <ul class="space-y-1.5 pt-1 border-t border-slate-100 text-xs text-slate-600">
                                                    <c:forEach items="${item.articles}" var="art" end="2" varStatus="st">
                                                        <li class="flex items-start gap-2">
                                                            <span class="font-semibold text-blue-500 shrink-0">0${st.index + 1}.</span>
                                                            <span class="line-clamp-1"><c:out value="${art.title}" /></span>
                                                        </li>
                                                    </c:forEach>
                                                    <c:if test="${fn:length(item.articles) > 3}">
                                                        <li class="text-slate-400 pl-6">
                                                            + <c:out value="${fn:length(item.articles) - 3}" /> bài viết khác...
                                                        </li>
                                                    </c:if>
                                                </ul>
                                            </c:if>

                                            <!-- Actions: Xem tạp chí, Copy link chia sẻ, Xóa -->
                                            <div class="pt-3 border-t border-slate-100 flex flex-wrap items-center justify-between gap-2">
                                                <div class="flex flex-wrap items-center gap-2">
                                                    <a href="${ctx}/p/${item.publicSlug}"
                                                       target="_blank"
                                                       rel="noopener noreferrer"
                                                       class="inline-flex items-center gap-1.5 px-3 py-1.5 text-xs font-semibold text-blue-700 bg-blue-50 hover:bg-blue-100 rounded-lg transition">
                                                        <svg class="w-3.5 h-3.5" fill="none" stroke="currentColor" stroke-width="2" viewBox="0 0 24 24">
                                                            <path stroke-linecap="round" stroke-linejoin="round" d="M10 6H6a2 2 0 00-2 2v10a2 2 0 002 2h10a2 2 0 002-2v-4M14 4h6m0 0v6m0-6L10 14" />
                                                        </svg>
                                                        Mở tạp chí
                                                    </a>

                                                    <button type="button"
                                                            data-copy-slug="${item.publicSlug}"
                                                            class="copy-digest-link-btn inline-flex items-center gap-1.5 px-3 py-1.5 text-xs font-semibold text-slate-700 bg-slate-100 hover:bg-slate-200 rounded-lg transition">
                                                        <svg class="w-3.5 h-3.5" fill="none" stroke="currentColor" stroke-width="2" viewBox="0 0 24 24">
                                                            <path stroke-linecap="round" stroke-linejoin="round" d="M8 16H6a2 2 0 01-2-2V6a2 2 0 012-2h8a2 2 0 012 2v2m-6 12h8a2 2 0 002-2v-8a2 2 0 00-2-2h-8a2 2 0 00-2 2v8a2 2 0 002 2z" />
                                                        </svg>
                                                        <span class="copy-btn-label">Copy link chia sẻ</span>
                                                    </button>
                                                </div>

                                                <button type="button"
                                                        data-delete-digest-id="${item.id}"
                                                        class="delete-digest-btn inline-flex items-center gap-1 px-2.5 py-1.5 text-xs font-medium text-slate-500 hover:text-red-600 hover:bg-red-50 rounded-lg transition">
                                                    <svg class="w-3.5 h-3.5" fill="none" stroke="currentColor" stroke-width="2" viewBox="0 0 24 24">
                                                        <path stroke-linecap="round" stroke-linejoin="round" d="M19 7l-.867 12.142A2 2 0 0116.138 21H7.862a2 2 0 01-1.995-1.858L5 7m5 4v6m4-6v6m1-10V4a1 1 0 00-1-1h-4a1 1 0 00-1 1v3M4 7h16" />
                                                    </svg>
                                                    Xóa
                                                </button>
                                            </div>
                                        </article>
                                    </c:forEach>
                                </c:when>
                                <c:otherwise>
                                    <div id="digestEmptyState"
                                         class="bg-white rounded-2xl border border-dashed border-slate-300 p-10 text-center">
                                        <div class="mx-auto w-12 h-12 rounded-full bg-blue-50 text-blue-600 flex items-center justify-center mb-3">
                                            <svg class="w-6 h-6" fill="none" stroke="currentColor" stroke-width="2" viewBox="0 0 24 24">
                                                <path stroke-linecap="round" stroke-linejoin="round" d="M19 20H5a2 2 0 01-2-2V6a2 2 0 012-2h10a2 2 0 012 2v1m2 13a2 2 0 01-2-2V7m2 13a2 2 0 002-2V9a2 2 0 00-2-2h-2m-4-3H9M7 16h6M7 8h6v4H7V8z" />
                                            </svg>
                                        </div>
                                        <h3 class="text-base font-semibold text-slate-900">Chưa có bản tin nào được xuất bản</h3>
                                        <p class="mt-1 text-sm text-slate-500 max-w-md mx-auto">
                                            Bấm <strong>Tạo nhanh 5 bài chưa đọc</strong> ở góc trên hoặc tự chọn bài ở cột bên trái để xuất bản số tạp chí đầu tiên.
                                        </p>
                                    </div>
                                </c:otherwise>
                            </c:choose>
                        </div>
                    </section>
                </div>
            </main>
        </c:when>

        <%-- ===================================================================== --%>
        <%-- CHẾ ĐỘ 2: TẠP CHÍ ĐIỆN TỬ CÔNG KHAI (/p/{slug})                       --%>
        <%-- ===================================================================== --%>
        <c:otherwise>

            <!-- Top Editorial Bar -->
            <header class="sticky top-0 z-30 bg-white/90 backdrop-blur border-b border-slate-200/80">
                <div class="max-w-4xl mx-auto px-4 sm:px-6 h-14 flex items-center justify-between gap-3">
                    <a href="${ctx}/" class="flex items-center gap-2 group">
                        <span class="inline-flex items-center justify-center w-8 h-8 rounded-lg bg-slate-900 text-white text-xs font-bold group-hover:bg-blue-600 transition">
                            CD
                        </span>
                        <span class="text-sm font-bold tracking-tight text-slate-900">
                            Curate<span class="text-blue-600">Digest</span>
                            <span class="hidden sm:inline font-normal text-slate-400"> / Magazine</span>
                        </span>
                    </a>

                    <div class="flex items-center gap-2">
                        <c:if test="${not empty digest}">
                            <button type="button"
                                    data-copy-slug="${digest.publicSlug}"
                                    class="copy-digest-link-btn inline-flex items-center gap-1.5 px-3 py-1.5 text-xs font-semibold text-slate-700 bg-slate-100 hover:bg-slate-200 rounded-lg transition">
                                <svg class="w-3.5 h-3.5" fill="none" stroke="currentColor" stroke-width="2" viewBox="0 0 24 24">
                                    <path stroke-linecap="round" stroke-linejoin="round" d="M8.684 13.342C8.886 12.938 9 12.482 9 12c0-.482-.114-.938-.316-1.342m0 2.684a3 3 0 110-2.684m0 2.684l6.632 3.316m-6.632-6l6.632-3.316m0 0a3 3 0 105.367-2.684 3 3 0 00-5.367 2.684zm0 9.316a3 3 0 105.368 2.684 3 3 0 00-5.368-2.684z" />
                                </svg>
                                <span class="copy-btn-label">Copy link chia sẻ</span>
                            </button>
                        </c:if>
                        <a href="${ctx}/digests"
                           class="px-3 py-1.5 text-xs font-medium text-slate-600 hover:text-slate-900 hover:bg-slate-100 rounded-lg transition">
                            Quản lý bản tin
                        </a>
                    </div>
                </div>
            </header>

            <main class="max-w-4xl w-full mx-auto px-4 sm:px-6 py-10 flex-1">
                <c:choose>
                    <c:when test="${not empty digest}">

                        <!-- Tính tổng thời gian đọc của số tạp chí -->
                        <c:set var="totalReadMinutes" value="0" />
                        <c:forEach items="${digest.articles}" var="a">
                            <c:set var="totalReadMinutes" value="${totalReadMinutes + (not empty a.readingTimeMinutes ? a.readingTimeMinutes : 1)}" />
                        </c:forEach>

                        <!-- Magazine Cover / Masthead -->
                        <header class="text-center pb-10 mb-10 border-b border-slate-200 space-y-4">
                            <div class="inline-flex items-center gap-2 px-3 py-1 rounded-full bg-blue-50 border border-blue-100 text-xs font-semibold tracking-wider uppercase text-blue-700">
                                <span>Tạp chí tri thức tuyển chọn</span>
                                <c:if test="${not empty digest.createdAt}">
                                    <span>&bull;</span>
                                    <span><c:out value="${fn:substring(digest.createdAt, 0, 10)}" /></span>
                                </c:if>
                            </div>

                            <h1 class="text-3xl sm:text-4xl lg:text-5xl font-extrabold tracking-tight text-slate-900 leading-tight max-w-3xl mx-auto">
                                <c:out value="${digest.title}" />
                            </h1>

                            <div class="flex flex-wrap items-center justify-center gap-4 text-sm text-slate-500 pt-1">
                                <span class="inline-flex items-center gap-1.5">
                                    <svg class="w-4 h-4 text-blue-500" fill="none" stroke="currentColor" stroke-width="2" viewBox="0 0 24 24">
                                        <path stroke-linecap="round" stroke-linejoin="round" d="M19 20H5a2 2 0 01-2-2V6a2 2 0 012-2h10a2 2 0 012 2v1m2 13a2 2 0 01-2-2V7m2 13a2 2 0 002-2V9a2 2 0 00-2-2h-2m-4-3H9M7 16h6M7 8h6v4H7V8z" />
                                    </svg>
                                    <strong class="text-slate-700"><c:out value="${fn:length(digest.articles)}" /></strong> bài viết chọn lọc
                                </span>
                                <span class="text-slate-300">&bull;</span>
                                <span class="inline-flex items-center gap-1.5">
                                    <svg class="w-4 h-4 text-blue-500" fill="none" stroke="currentColor" stroke-width="2" viewBox="0 0 24 24">
                                        <path stroke-linecap="round" stroke-linejoin="round" d="M12 8v4l3 3m6-3a9 9 0 11-18 0 9 9 0 0118 0z" />
                                    </svg>
                                    Khoảng <strong class="text-slate-700"><c:out value="${totalReadMinutes}" /> phút</strong> đọc toàn số
                                </span>
                            </div>
                        </header>

                        <!-- Danh sách bài viết trong tạp chí (${digest.articles}) -->
                        <c:choose>
                            <c:when test="${not empty digest.articles}">
                                <div class="space-y-8">
                                    <c:forEach items="${digest.articles}" var="article" varStatus="status">
                                        <article class="bg-white rounded-2xl border border-slate-200 overflow-hidden shadow-sm hover:shadow-md transition">
                                            <div class="grid grid-cols-1 ${not empty article.thumbnailUrl ? 'md:grid-cols-12' : ''}">

                                                <!-- Ảnh bìa bài viết (nếu có) -->
                                                <c:if test="${not empty article.thumbnailUrl}">
                                                    <div class="md:col-span-5 bg-slate-100 overflow-hidden">
                                                        <a href="<c:out value='${article.url}'/>"
                                                           target="_blank"
                                                           rel="noopener noreferrer"
                                                           class="block h-56 md:h-full w-full">
                                                            <img src="<c:out value='${article.thumbnailUrl}'/>"
                                                                 alt="<c:out value='${article.title}'/>"
                                                                 loading="lazy"
                                                                 onerror="this.closest('.md\\:col-span-5').remove()"
                                                                 class="w-full h-full object-cover hover:scale-105 transition duration-500" />
                                                        </a>
                                                    </div>
                                                </c:if>

                                                <!-- Nội dung tóm tắt chuẩn tạp chí -->
                                                <div class="${not empty article.thumbnailUrl ? 'md:col-span-7' : ''} p-6 sm:p-7 flex flex-col justify-between gap-4">
                                                    <div class="space-y-3.5">
                                                        <!-- Số thứ tự + Category + Thời gian đọc -->
                                                        <div class="flex flex-wrap items-center justify-between gap-2">
                                                            <div class="flex items-center gap-2">
                                                                <span class="inline-flex items-center justify-center w-7 h-7 rounded-lg bg-slate-900 text-white text-xs font-bold">
                                                                    <c:choose>
                                                                        <c:when test="${status.count < 10}">0${status.count}</c:when>
                                                                        <c:otherwise>${status.count}</c:otherwise>
                                                                    </c:choose>
                                                                </span>
                                                                <span class="px-2.5 py-0.5 text-xs font-semibold rounded-md bg-blue-50 text-blue-700 border border-blue-100">
                                                                    <c:out value="${not empty article.category ? article.category : 'Chọn lọc'}" />
                                                                </span>
                                                            </div>
                                                            <span class="text-xs text-slate-400">
                                                                <c:out value="${not empty article.readingTimeMinutes ? article.readingTimeMinutes : 1}" /> phút đọc
                                                            </span>
                                                        </div>

                                                        <!-- Tiêu đề bài viết -->
                                                        <h2 class="text-xl sm:text-2xl font-bold text-slate-900 leading-snug hover:text-blue-600 transition">
                                                            <a href="<c:out value='${article.url}'/>"
                                                               target="_blank"
                                                               rel="noopener noreferrer">
                                                                <c:out value="${article.title}" />
                                                            </a>
                                                        </h2>

                                                        <!-- 3 gạch đầu dòng tóm tắt AI -->
                                                        <c:if test="${not empty article.summaryBullets}">
                                                            <div class="bg-slate-50 rounded-xl p-4 border border-slate-100 space-y-2">
                                                                <p class="text-[11px] font-bold uppercase tracking-wider text-blue-600">
                                                                    Điểm nhấn cốt lõi
                                                                </p>
                                                                <ul class="space-y-2 text-sm text-slate-700 leading-relaxed">
                                                                    <c:forEach items="${article.summaryBullets}" var="bullet">
                                                                        <li class="flex items-start gap-2.5">
                                                                            <span class="mt-2 w-1.5 h-1.5 rounded-full bg-blue-500 shrink-0"></span>
                                                                            <span><c:out value="${bullet}" /></span>
                                                                        </li>
                                                                    </c:forEach>
                                                                </ul>
                                                            </div>
                                                        </c:if>

                                                        <!-- Tags -->
                                                        <c:if test="${not empty article.tags}">
                                                            <div class="flex flex-wrap gap-1.5 pt-1">
                                                                <c:forEach items="${article.tags}" var="tag">
                                                                    <span class="px-2.5 py-0.5 text-xs font-medium text-slate-600 bg-slate-100 rounded-full">
                                                                        #<c:out value="${tag.name}" />
                                                                    </span>
                                                                </c:forEach>
                                                            </div>
                                                        </c:if>
                                                    </div>

                                                    <!-- Liên kết đọc -->
                                                    <div class="pt-3 border-t border-slate-100 flex flex-wrap items-center justify-between gap-2">
                                                        <a href="<c:out value='${article.url}'/>"
                                                           target="_blank"
                                                           rel="noopener noreferrer"
                                                           class="inline-flex items-center gap-1.5 text-sm font-semibold text-blue-600 hover:text-blue-700">
                                                            Đọc bài gốc
                                                            <svg class="w-4 h-4" fill="none" stroke="currentColor" stroke-width="2" viewBox="0 0 24 24">
                                                                <path stroke-linecap="round" stroke-linejoin="round" d="M10 6H6a2 2 0 00-2 2v10a2 2 0 002 2h10a2 2 0 002-2v-4M14 4h6m0 0v6m0-6L10 14" />
                                                            </svg>
                                                        </a>

                                                        <a href="${ctx}/read/${article.id}"
                                                           class="inline-flex items-center gap-1 px-3 py-1.5 text-xs font-medium text-slate-600 bg-slate-100 hover:bg-slate-200 rounded-lg transition">
                                                            Đọc trong Reader Mode &rarr;
                                                        </a>
                                                    </div>
                                                </div>
                                            </div>
                                        </article>
                                    </c:forEach>
                                </div>
                            </c:when>
                            <c:otherwise>
                                <div class="bg-white rounded-2xl border border-dashed border-slate-300 p-10 text-center text-sm text-slate-500">
                                    Số tạp chí này hiện chưa có bài viết nào.
                                </div>
                            </c:otherwise>
                        </c:choose>

                        <!-- Magazine Footer -->
                        <footer class="mt-14 pt-8 border-t border-slate-200 text-center space-y-2">
                            <p class="text-sm font-semibold text-slate-700">CurateDigest Lite</p>
                            <p class="text-xs text-slate-400">
                                Biên tập &amp; tóm tắt từ kho tri thức cá nhân với sự hỗ trợ của Gemini AI.
                            </p>
                        </footer>
                    </c:when>

                    <c:otherwise>
                        <div class="bg-white rounded-2xl border border-slate-200 p-12 text-center space-y-3 shadow-sm">
                            <h1 class="text-xl font-bold text-slate-900">Không tìm thấy bản tin</h1>
                            <p class="text-sm text-slate-500">
                                Đường dẫn tạp chí này không tồn tại hoặc đã bị xóa.
                            </p>
                            <a href="${ctx}/digests"
                               class="inline-flex items-center gap-1.5 px-4 py-2 text-sm font-semibold text-white bg-blue-600 hover:bg-blue-700 rounded-lg transition">
                                &larr; Quay lại danh sách bản tin
                            </a>
                        </div>
                    </c:otherwise>
                </c:choose>
            </main>
        </c:otherwise>
    </c:choose>

    <!-- ==================== FLOATING CHATBOT WIDGET ==================== -->
    <jsp:include page="chatbot-widget.jsp" />

    <!-- ==================== SCRIPTS ==================== -->
    <script>
        window.APP_CONTEXT_PATH = '${ctx}';
    </script>
    <script src="${ctx}/resources/js/app.js"></script>
</body>
</html>