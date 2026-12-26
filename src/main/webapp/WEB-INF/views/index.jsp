<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fn" uri="jakarta.tags.functions" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<c:set var="ctx" value="${pageContext.request.contextPath}" />
<!DOCTYPE html>
<html lang="vi">
<jsp:include page="head.jsp">
    <jsp:param name="pageTitle" value="Thư viện bài viết — CurateDigest Lite" />
</jsp:include>

<body class="bg-slate-50 font-sans text-slate-800 antialiased min-h-screen flex flex-col">

    <!-- ==================== NAVBAR (STICKY TOP) ==================== -->
    <header class="sticky top-0 z-30 bg-white/95 backdrop-blur border-b border-slate-200">
        <div class="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
            <div class="flex flex-wrap items-center justify-between gap-3 py-3 lg:h-16 lg:py-0">

                <!-- Brand Logo -->
                <div class="flex items-center gap-2.5 shrink-0">
                    <a href="${ctx}/" class="flex items-center gap-2 group">
                        <span class="inline-flex items-center justify-center w-9 h-9 rounded-lg bg-blue-600 text-white shadow-sm group-hover:bg-blue-700 transition">
                            <svg class="w-5 h-5" fill="none" stroke="currentColor" stroke-width="2" viewBox="0 0 24 24">
                                <path stroke-linecap="round" stroke-linejoin="round" d="M12 6.253v13m0-13C10.832 5.477 9.246 5 7.5 5S4.168 5.477 3 6.253v13C4.168 18.477 5.754 18 7.5 18s3.332.477 4.5 1.253m0-13C13.168 5.477 14.754 5 16.5 5c1.747 0 3.332.477 4.5 1.253v13C19.832 18.477 18.247 18 16.5 18c-1.746 0-3.332.477-4.5 1.253" />
                            </svg>
                        </span>
                        <span class="text-lg font-bold tracking-tight text-slate-900">
                            Curate<span class="text-blue-600">Digest</span>
                        </span>
                    </a>
                </div>

                <!-- Navigation Actions -->
                <div class="flex items-center gap-2 order-2 lg:order-3 shrink-0">
                    <a href="${ctx}/digests/generate"
                       id="generateDigestBtn"
                       class="inline-flex items-center gap-1.5 px-3 py-2 text-sm font-medium text-slate-700 bg-slate-100 hover:bg-slate-200 rounded-lg transition">
                        <svg class="w-4 h-4 text-blue-600" fill="none" stroke="currentColor" stroke-width="2" viewBox="0 0 24 24">
                            <path stroke-linecap="round" stroke-linejoin="round" d="M19 20H5a2 2 0 01-2-2V6a2 2 0 012-2h10a2 2 0 012 2v1m2 13a2 2 0 01-2-2V7m2 13a2 2 0 002-2V9a2 2 0 00-2-2h-2m-4-3H9M7 16h6M7 8h6v4H7V8z" />
                        </svg>
                        <span class="hidden sm:inline">Bản tin tuần</span>
                    </a>
                    <a href="${ctx}/digests"
                       class="inline-flex items-center gap-1.5 px-3 py-2 text-sm font-medium text-slate-600 hover:text-slate-900 hover:bg-slate-100 rounded-lg transition">
                        <svg class="w-4 h-4" fill="none" stroke="currentColor" stroke-width="2" viewBox="0 0 24 24">
                            <path stroke-linecap="round" stroke-linejoin="round" d="M12 8v4l3 3m6-3a9 9 0 11-18 0 9 9 0 0118 0z" />
                        </svg>
                        <span class="hidden sm:inline">Lịch sử</span>
                    </a>
                </div>

                <!-- URL Ingest Form -->
                <form id="ingestForm"
                      action="${ctx}/api/articles"
                      method="post"
                      class="w-full lg:flex-1 lg:max-w-2xl order-3 lg:order-2 flex items-center gap-2">
                    <div class="relative flex-1">
                        <span class="pointer-events-none absolute inset-y-0 left-0 flex items-center pl-3 text-slate-400">
                            <svg class="w-4 h-4" fill="none" stroke="currentColor" stroke-width="2" viewBox="0 0 24 24">
                                <path stroke-linecap="round" stroke-linejoin="round" d="M13.828 10.172a4 4 0 00-5.656 0l-4 4a4 4 0 105.656 5.656l1.102-1.101m-.758-4.899a4 4 0 005.656 0l4-4a4 4 0 00-5.656-5.656l-1.1 1.1" />
                            </svg>
                        </span>
                        <input type="url"
                               id="articleUrlInput"
                               name="url"
                               required
                               placeholder="https://dan-link-bai-viet-can-luu.com/..."
                               class="w-full pl-9 pr-3 py-2 text-sm bg-slate-50 border border-slate-300 rounded-lg text-slate-800 placeholder-slate-400 focus:outline-none focus:ring-2 focus:ring-blue-500/30 focus:border-blue-500 focus:bg-white transition" />
                    </div>
                    <button type="submit"
                            id="ingestSubmitBtn"
                            class="inline-flex items-center justify-center gap-2 px-4 py-2 text-sm font-semibold text-white bg-blue-600 hover:bg-blue-700 disabled:opacity-60 disabled:cursor-not-allowed rounded-lg shadow-sm transition shrink-0">
                        <span id="ingestSpinner" class="spinner hidden"></span>
                        <span id="ingestBtnText">+ Lưu &amp; Tóm tắt AI</span>
                    </button>
                    <button type="button"
                            id="openManualModalBtn"
                            title="Dán nội dung thủ công (Facebook, group kín, bài chặn bot)"
                            class="inline-flex items-center justify-center px-3 py-2 text-sm font-medium text-slate-700 bg-slate-100 hover:bg-slate-200 border border-slate-200 rounded-lg transition shrink-0">
                        Dán tay
                    </button>
                </form>

            </div>
        </div>
    </header>

    <!-- ==================== ALERT BANNER ==================== -->
    <div class="max-w-7xl w-full mx-auto px-4 sm:px-6 lg:px-8 pt-4 space-y-2">
        <!-- Server-side Error Banner (từ redirect ?error=... hoặc Model) -->
        <c:set var="errorMsg" value="${not empty param.error ? param.error : error}" />
        <c:if test="${not empty errorMsg}">
            <div class="alert-banner flex items-center justify-between gap-3 px-4 py-3 text-sm text-red-700 bg-red-50 border border-red-200 rounded-lg" role="alert">
                <div class="flex items-center gap-2">
                    <svg class="w-4 h-4 shrink-0 text-red-500" fill="none" stroke="currentColor" stroke-width="2" viewBox="0 0 24 24">
                        <path stroke-linecap="round" stroke-linejoin="round" d="M12 8v4m0 4h.01M21 12a9 9 0 11-18 0 9 9 0 0118 0z" />
                    </svg>
                    <span><c:out value="${errorMsg}" /></span>
                </div>
                <button type="button" onclick="this.closest('.alert-banner').remove()"
                        class="text-red-500 hover:text-red-700 p-1 rounded transition" aria-label="Đóng thông báo">
                    &times;
                </button>
            </div>
        </c:if>

        <!-- Server-side Success Banner -->
        <c:set var="successMsg" value="${not empty param.success ? param.success : success}" />
        <c:if test="${not empty successMsg}">
            <div class="alert-banner flex items-center justify-between gap-3 px-4 py-3 text-sm text-emerald-700 bg-emerald-50 border border-emerald-200 rounded-lg" role="status">
                <div class="flex items-center gap-2">
                    <svg class="w-4 h-4 shrink-0 text-emerald-500" fill="none" stroke="currentColor" stroke-width="2" viewBox="0 0 24 24">
                        <path stroke-linecap="round" stroke-linejoin="round" d="M9 12l2 2 4-4m6 2a9 9 0 11-18 0 9 9 0 0118 0z" />
                    </svg>
                    <span><c:out value="${successMsg}" /></span>
                </div>
                <button type="button" onclick="this.closest('.alert-banner').remove()"
                        class="text-emerald-600 hover:text-emerald-800 p-1 rounded transition" aria-label="Đóng thông báo">
                    &times;
                </button>
            </div>
        </c:if>

        <!-- Client-side AJAX Alert Container -->
        <div id="ajaxAlert" class="hidden items-center justify-between gap-3 px-4 py-3 text-sm rounded-lg border" role="alert">
            <span id="ajaxAlertText"></span>
            <button type="button" onclick="document.getElementById('ajaxAlert').classList.add('hidden')"
                    class="p-1 rounded opacity-75 hover:opacity-100 transition" aria-label="Đóng thông báo">
                &times;
            </button>
        </div>
    </div>

    <!-- ==================== MOBILE QUICK FILTER CHIPS (< 1024px) ==================== -->
    <div class="lg:hidden max-w-7xl w-full mx-auto px-4 sm:px-6 pt-3">
        <div class="flex items-center gap-2 overflow-x-auto pb-2">
            <a href="${ctx}/"
               class="px-3 py-1.5 text-xs font-medium rounded-full border shrink-0 transition ${empty param.status and empty param.category and empty param.tag ? 'bg-blue-600 text-white border-blue-600' : 'bg-white text-slate-600 border-slate-200 hover:bg-slate-100'}">
                Tất cả
            </a>
            <a href="${ctx}/?status=UNREAD"
               class="px-3 py-1.5 text-xs font-medium rounded-full border shrink-0 transition ${param.status == 'UNREAD' ? 'bg-blue-600 text-white border-blue-600' : 'bg-white text-slate-600 border-slate-200 hover:bg-slate-100'}">
                Chưa đọc
            </a>
            <a href="${ctx}/?status=READING"
               class="px-3 py-1.5 text-xs font-medium rounded-full border shrink-0 transition ${param.status == 'READING' ? 'bg-blue-600 text-white border-blue-600' : 'bg-white text-slate-600 border-slate-200 hover:bg-slate-100'}">
                Đang đọc
            </a>
            <a href="${ctx}/?status=ARCHIVED"
               class="px-3 py-1.5 text-xs font-medium rounded-full border shrink-0 transition ${param.status == 'ARCHIVED' ? 'bg-blue-600 text-white border-blue-600' : 'bg-white text-slate-600 border-slate-200 hover:bg-slate-100'}">
                Lưu trữ
            </a>
            <c:forEach items="${categories}" var="cat">
                <c:url var="catUrl" value="/">
                    <c:param name="category" value="${cat}" />
                </c:url>
                <a href="${catUrl}"
                   class="px-3 py-1.5 text-xs font-medium rounded-full border shrink-0 transition ${param.category == cat ? 'bg-blue-600 text-white border-blue-600' : 'bg-white text-slate-600 border-slate-200 hover:bg-slate-100'}">
                    <c:out value="${cat}" />
                </a>
            </c:forEach>
        </div>
    </div>

    <!-- ==================== MAIN WORKSPACE: SIDEBAR + GRID ==================== -->
    <main class="max-w-7xl w-full mx-auto px-4 sm:px-6 lg:px-8 py-5 flex-1 flex flex-col lg:flex-row gap-6">

        <!-- LEFT SIDEBAR (Desktop >= 1024px) -->
        <aside class="hidden lg:block w-64 shrink-0">
            <div class="sticky top-20 bg-white border border-slate-200 rounded-xl p-4 space-y-5">

                <!-- Keyword Search -->
                <form action="${ctx}/" method="get" class="space-y-2">
                    <c:if test="${not empty param.status}">
                        <input type="hidden" name="status" value="<c:out value='${param.status}'/>" />
                    </c:if>
                    <c:if test="${not empty param.category}">
                        <input type="hidden" name="category" value="<c:out value='${param.category}'/>" />
                    </c:if>
                    <c:if test="${not empty param.tag}">
                        <input type="hidden" name="tag" value="<c:out value='${param.tag}'/>" />
                    </c:if>
                    <div class="relative">
                        <span class="pointer-events-none absolute inset-y-0 left-0 flex items-center pl-3 text-slate-400">
                            <svg class="w-4 h-4" fill="none" stroke="currentColor" stroke-width="2" viewBox="0 0 24 24">
                                <path stroke-linecap="round" stroke-linejoin="round" d="M21 21l-6-6m2-5a7 7 0 11-14 0 7 7 0 0114 0z" />
                            </svg>
                        </span>
                        <input type="text"
                               name="q"
                               value="<c:out value='${param.q}'/>"
                               placeholder="Tìm từ khóa..."
                               class="w-full pl-9 pr-3 py-2 text-sm bg-slate-50 border border-slate-200 rounded-lg focus:outline-none focus:ring-2 focus:ring-blue-500/30 focus:border-blue-500 focus:bg-white transition" />
                    </div>
                </form>

                <!-- Status Filter (khớp enum ArticleStatus: UNREAD, READING, ARCHIVED) -->
                <div>
                    <h2 class="text-xs font-semibold uppercase tracking-wider text-slate-400 mb-2">Trạng thái</h2>
                    <ul class="space-y-1 text-sm">
                        <li>
                            <c:url var="allStatusUrl" value="/">
                                <c:if test="${not empty param.q}"><c:param name="q" value="${param.q}" /></c:if>
                                <c:if test="${not empty param.category}"><c:param name="category" value="${param.category}" /></c:if>
                                <c:if test="${not empty param.tag}"><c:param name="tag" value="${param.tag}" /></c:if>
                            </c:url>
                            <a href="${allStatusUrl}"
                               class="flex items-center justify-between px-2.5 py-1.5 rounded-lg transition ${empty param.status ? 'bg-blue-50 text-blue-700 font-medium' : 'text-slate-600 hover:bg-slate-50'}">
                                <span>Tất cả</span>
                                <c:if test="${not empty totalCount}">
                                    <span class="text-xs text-slate-400">${totalCount}</span>
                                </c:if>
                            </a>
                        </li>
                        <li>
                            <c:url var="unreadStatusUrl" value="/">
                                <c:param name="status" value="UNREAD" />
                                <c:if test="${not empty param.q}"><c:param name="q" value="${param.q}" /></c:if>
                                <c:if test="${not empty param.category}"><c:param name="category" value="${param.category}" /></c:if>
                                <c:if test="${not empty param.tag}"><c:param name="tag" value="${param.tag}" /></c:if>
                            </c:url>
                            <a href="${unreadStatusUrl}"
                               class="flex items-center justify-between px-2.5 py-1.5 rounded-lg transition ${param.status == 'UNREAD' ? 'bg-blue-50 text-blue-700 font-medium' : 'text-slate-600 hover:bg-slate-50'}">
                                <span>Chưa đọc</span>
                                <c:if test="${not empty unreadCount}">
                                    <span class="text-xs text-slate-400">${unreadCount}</span>
                                </c:if>
                            </a>
                        </li>
                        <li>
                            <c:url var="readingStatusUrl" value="/">
                                <c:param name="status" value="READING" />
                                <c:if test="${not empty param.q}"><c:param name="q" value="${param.q}" /></c:if>
                                <c:if test="${not empty param.category}"><c:param name="category" value="${param.category}" /></c:if>
                                <c:if test="${not empty param.tag}"><c:param name="tag" value="${param.tag}" /></c:if>
                            </c:url>
                            <a href="${readingStatusUrl}"
                               class="flex items-center justify-between px-2.5 py-1.5 rounded-lg transition ${param.status == 'READING' ? 'bg-blue-50 text-blue-700 font-medium' : 'text-slate-600 hover:bg-slate-50'}">
                                <span>Đang đọc</span>
                                <c:if test="${not empty readingCount}">
                                    <span class="text-xs text-slate-400">${readingCount}</span>
                                </c:if>
                            </a>
                        </li>
                        <li>
                            <c:url var="archivedStatusUrl" value="/">
                                <c:param name="status" value="ARCHIVED" />
                                <c:if test="${not empty param.q}"><c:param name="q" value="${param.q}" /></c:if>
                                <c:if test="${not empty param.category}"><c:param name="category" value="${param.category}" /></c:if>
                                <c:if test="${not empty param.tag}"><c:param name="tag" value="${param.tag}" /></c:if>
                            </c:url>
                            <a href="${archivedStatusUrl}"
                               class="flex items-center justify-between px-2.5 py-1.5 rounded-lg transition ${param.status == 'ARCHIVED' ? 'bg-blue-50 text-blue-700 font-medium' : 'text-slate-600 hover:bg-slate-50'}">
                                <span>Lưu trữ</span>
                                <c:if test="${not empty archivedCount}">
                                    <span class="text-xs text-slate-400">${archivedCount}</span>
                                </c:if>
                            </a>
                        </li>
                    </ul>
                </div>

                <!-- Categories Filter -->
                <div class="border-t border-slate-100 pt-4">
                    <h2 class="text-xs font-semibold uppercase tracking-wider text-slate-400 mb-2">Danh mục</h2>
                    <c:choose>
                        <c:when test="${not empty categories}">
                            <ul class="space-y-1 text-sm">
                                <c:forEach items="${categories}" var="cat">
                                    <c:url var="catFilterUrl" value="/">
                                        <c:param name="category" value="${cat}" />
                                        <c:if test="${not empty param.status}"><c:param name="status" value="${param.status}" /></c:if>
                                        <c:if test="${not empty param.q}"><c:param name="q" value="${param.q}" /></c:if>
                                    </c:url>
                                    <li>
                                        <a href="${catFilterUrl}"
                                           class="flex items-center gap-2 px-2.5 py-1.5 rounded-lg transition ${param.category == cat ? 'bg-blue-50 text-blue-700 font-medium' : 'text-slate-600 hover:bg-slate-50'}">
                                            <span class="w-1.5 h-1.5 rounded-full ${param.category == cat ? 'bg-blue-600' : 'bg-slate-300'}"></span>
                                            <span class="truncate"><c:out value="${cat}" /></span>
                                        </a>
                                    </li>
                                </c:forEach>
                            </ul>
                        </c:when>
                        <c:otherwise>
                            <p class="text-xs text-slate-400 italic">Chưa có danh mục</p>
                        </c:otherwise>
                    </c:choose>
                </div>

                <!-- Popular Tags -->
                <div class="border-t border-slate-100 pt-4">
                    <h2 class="text-xs font-semibold uppercase tracking-wider text-slate-400 mb-2.5">Thẻ phổ biến</h2>
                    <c:choose>
                        <c:when test="${not empty tags}">
                            <div class="flex flex-wrap gap-1.5">
                                <c:forEach items="${tags}" var="tagItem">
                                    <c:set var="tagName" value="${tagItem.name}" />
                                    <c:url var="tagFilterUrl" value="/">
                                        <c:param name="tag" value="${tagName}" />
                                        <c:if test="${not empty param.status}"><c:param name="status" value="${param.status}" /></c:if>
                                    </c:url>
                                    <a href="${tagFilterUrl}"
                                       class="px-2.5 py-1 text-xs font-medium rounded-full border transition ${param.tag == tagName ? 'bg-blue-600 text-white border-blue-600' : 'bg-slate-50 text-slate-600 border-slate-200 hover:border-blue-300 hover:text-blue-600'}">
                                        #<c:out value="${tagName}" />
                                    </a>
                                </c:forEach>
                            </div>
                        </c:when>
                        <c:otherwise>
                            <p class="text-xs text-slate-400 italic">Chưa có thẻ nào</p>
                        </c:otherwise>
                    </c:choose>
                </div>

                <!-- Clear Filters -->
                <div class="border-t border-slate-100 pt-4">
                    <a href="${ctx}/"
                       class="block w-full text-center px-3 py-2 text-xs font-medium text-slate-600 bg-slate-50 hover:bg-slate-100 border border-slate-200 rounded-lg transition">
                        Xóa bộ lọc
                    </a>
                </div>

            </div>
        </aside>

        <!-- RIGHT MAIN CONTENT AREA -->
        <section class="flex-1 min-w-0 flex flex-col">

            <!-- Main Section Header -->
            <div class="flex flex-wrap items-center justify-between gap-3 mb-4">
                <div>
                    <h1 class="text-lg font-bold text-slate-900">
                        <c:choose>
                            <c:when test="${not empty param.category}">
                                Danh mục: <c:out value="${param.category}" />
                            </c:when>
                            <c:when test="${not empty param.tag}">
                                Thẻ: #<c:out value="${param.tag}" />
                            </c:when>
                            <c:when test="${param.status == 'UNREAD'}">
                                Bài viết chưa đọc
                            </c:when>
                            <c:when test="${param.status == 'READING'}">
                                Bài viết đang đọc
                            </c:when>
                            <c:when test="${param.status == 'ARCHIVED'}">
                                Bài viết đã lưu trữ
                            </c:when>
                            <c:otherwise>
                                Tất cả bài viết
                            </c:otherwise>
                        </c:choose>
                        <span class="ml-1.5 text-sm font-normal text-slate-500">
                            (<c:out value="${not empty totalElements ? totalElements : fn:length(articles)}" />)
                        </span>
                    </h1>
                </div>

                <!-- Sort Selector -->
                <form action="${ctx}/" method="get" class="flex items-center gap-2">
                    <c:if test="${not empty param.q}"><input type="hidden" name="q" value="<c:out value='${param.q}'/>" /></c:if>
                    <c:if test="${not empty param.status}"><input type="hidden" name="status" value="<c:out value='${param.status}'/>" /></c:if>
                    <c:if test="${not empty param.category}"><input type="hidden" name="category" value="<c:out value='${param.category}'/>" /></c:if>
                    <c:if test="${not empty param.tag}"><input type="hidden" name="tag" value="<c:out value='${param.tag}'/>" /></c:if>

                    <label for="sortSelect" class="text-xs text-slate-500 hidden sm:inline">Sắp xếp:</label>
                    <select id="sortSelect"
                            name="sort"
                            onchange="this.form.submit()"
                            class="text-sm bg-white border border-slate-200 rounded-lg px-3 py-1.5 text-slate-700 focus:outline-none focus:ring-2 focus:ring-blue-500/30 focus:border-blue-500">
                        <option value="newest" ${empty param.sort or param.sort == 'newest' ? 'selected' : ''}>Mới nhất</option>
                        <option value="oldest" ${param.sort == 'oldest' ? 'selected' : ''}>Cũ nhất</option>
                    </select>
                </form>
            </div>

            <!-- Article Grid -->
            <div id="articleGrid" class="grid grid-cols-1 md:grid-cols-2 xl:grid-cols-3 gap-5">

                <!-- Skeleton Loading Card (mặc định ẩn; bật lên bằng app.js khi đang gọi Gemini AI) -->
                <article id="skeletonCard"
                         class="hidden bg-white rounded-xl border border-dashed border-blue-300 p-5 flex flex-col justify-between gap-4">
                    <div class="space-y-3">
                        <div class="flex items-center justify-between">
                            <span class="inline-flex items-center gap-1.5 px-2.5 py-1 text-xs font-medium rounded-md bg-blue-50 text-blue-600">
                                <span class="spinner"></span>
                                Đang xử lý AI...
                            </span>
                        </div>
                        <div class="h-5 w-4/5 rounded skeleton-shimmer"></div>
                        <div class="h-3.5 w-2/5 rounded skeleton-shimmer"></div>
                        <div class="space-y-2 pt-2">
                            <div class="h-3 w-full rounded skeleton-shimmer"></div>
                            <div class="h-3 w-11/12 rounded skeleton-shimmer"></div>
                            <div class="h-3 w-4/5 rounded skeleton-shimmer"></div>
                        </div>
                    </div>
                    <p class="text-xs text-slate-400">Đang bóc tách nội dung &amp; tóm tắt bằng Gemini...</p>
                </article>

                <!-- Article Cards Loop -->
                <c:choose>
                    <c:when test="${not empty articles}">
                        <c:forEach items="${articles}" var="article">
                            <article data-article-id="${article.id}"
                                     class="article-card bg-white rounded-xl border border-slate-200 p-5 flex flex-col justify-between gap-4 hover:shadow-md hover:border-slate-300 transition">

                                <div class="space-y-3">
                                    <!-- Top Row: Category + ArticleStatus -->
                                    <div class="flex items-center justify-between gap-2">
                                        <span class="inline-flex items-center px-2.5 py-0.5 text-xs font-medium rounded-md bg-blue-50 text-blue-700 border border-blue-100 truncate max-w-[65%]">
                                            <c:out value="${not empty article.category ? article.category : 'Chưa phân loại'}" />
                                        </span>

                                        <c:choose>
                                            <c:when test="${article.status == 'READING'}">
                                                <span class="inline-flex items-center gap-1 text-xs font-medium text-blue-600 shrink-0" title="Đang đọc">
                                                    <span class="w-2 h-2 rounded-full bg-blue-500"></span>
                                                    Đang đọc
                                                </span>
                                            </c:when>
                                            <c:when test="${article.status == 'ARCHIVED'}">
                                                <span class="inline-flex items-center gap-1 text-xs font-medium text-emerald-600 shrink-0" title="Đã lưu trữ">
                                                    <span class="w-2 h-2 rounded-full bg-emerald-500"></span>
                                                    Lưu trữ
                                                </span>
                                            </c:when>
                                            <c:otherwise>
                                                <span class="inline-flex items-center gap-1 text-xs font-medium text-amber-600 shrink-0" title="Chưa đọc">
                                                    <span class="w-2 h-2 rounded-full bg-amber-400"></span>
                                                    Chưa đọc
                                                </span>
                                            </c:otherwise>
                                        </c:choose>
                                    </div>

                                    <!-- Title & Source URL -->
                                    <div>
                                        <h2 class="text-base font-semibold text-slate-900 leading-snug line-clamp-2 hover:text-blue-600 transition">
                                            <a href="${ctx}/read/${article.id}">
                                                <c:out value="${article.title}" />
                                            </a>
                                        </h2>
                                        <p class="mt-1 text-xs text-slate-400 truncate">
                                            <c:out value="${article.url}" />
                                        </p>
                                    </div>

                                    <!-- AI Summary (gọi getSummaryBullets() trong Article.java: tự làm sạch bullet & giới hạn 3 ý) -->
                                    <c:if test="${not empty article.summaryBullets}">
                                        <ul class="space-y-1.5 text-sm text-slate-600 leading-relaxed">
                                            <c:forEach items="${article.summaryBullets}" var="bullet">
                                                <li class="flex items-start gap-2">
                                                    <span class="mt-1.5 w-1.5 h-1.5 rounded-full bg-blue-400 shrink-0"></span>
                                                    <span class="line-clamp-2"><c:out value="${bullet}" /></span>
                                                </li>
                                            </c:forEach>
                                        </ul>
                                    </c:if>

                                    <!-- Tags Pills -->
                                    <c:if test="${not empty article.tags}">
                                        <div class="flex flex-wrap gap-1.5 pt-1">
                                            <c:forEach items="${article.tags}" var="tag">
                                                <c:url var="cardTagUrl" value="/">
                                                    <c:param name="tag" value="${tag.name}" />
                                                </c:url>
                                                <a href="${cardTagUrl}"
                                                   class="px-2 py-0.5 text-xs font-medium text-slate-600 bg-slate-100 hover:bg-blue-50 hover:text-blue-700 rounded-full transition">
                                                    #<c:out value="${tag.name}" />
                                                </a>
                                            </c:forEach>
                                        </div>
                                    </c:if>
                                </div>

                                <!-- Card Footer Actions -->
                                <div class="pt-3 border-t border-slate-100 flex items-center justify-between gap-2">
                                    <a href="${ctx}/read/${article.id}"
                                       class="inline-flex items-center gap-1 px-3 py-1.5 text-xs font-semibold text-blue-700 bg-blue-50 hover:bg-blue-100 rounded-lg transition">
                                        Đọc ngay &rarr;
                                    </a>

                                    <button type="button"
                                            data-delete-id="${article.id}"
                                            class="delete-article-btn px-2.5 py-1.5 text-xs font-medium text-slate-400 hover:text-red-600 hover:bg-red-50 rounded-lg transition">
                                        Xóa
                                    </button>
                                </div>

                            </article>
                        </c:forEach>
                    </c:when>

                    <c:otherwise>
                        <!-- Empty State -->
                        <div id="emptyState"
                             class="col-span-full bg-white border border-dashed border-slate-300 rounded-xl p-10 text-center">
                            <div class="mx-auto w-12 h-12 rounded-full bg-blue-50 text-blue-600 flex items-center justify-center mb-3">
                                <svg class="w-6 h-6" fill="none" stroke="currentColor" stroke-width="2" viewBox="0 0 24 24">
                                    <path stroke-linecap="round" stroke-linejoin="round" d="M12 6v6m0 0v6m0-6h6m-6 0H6" />
                                </svg>
                            </div>
                            <h3 class="text-base font-semibold text-slate-900">Chưa có bài viết nào</h3>
                            <p class="mt-1 text-sm text-slate-500 max-w-md mx-auto">
                                Dán đường dẫn một bài blog hoặc tin tức vào thanh phía trên để lưu vào kho tri thức và tự động tóm tắt bằng Gemini AI.
                            </p>
                        </div>
                    </c:otherwise>
                </c:choose>
            </div>

            <!-- Pagination -->
            <c:if test="${not empty totalPages and totalPages > 1}">
                <nav class="mt-8 flex items-center justify-center gap-2" aria-label="Phân trang">
                    <c:set var="currPage" value="${not empty currentPage ? currentPage : 0}" />

                    <c:url var="prevPageUrl" value="/">
                        <c:param name="page" value="${currPage - 1}" />
                        <c:if test="${not empty param.q}"><c:param name="q" value="${param.q}" /></c:if>
                        <c:if test="${not empty param.status}"><c:param name="status" value="${param.status}" /></c:if>
                        <c:if test="${not empty param.category}"><c:param name="category" value="${param.category}" /></c:if>
                        <c:if test="${not empty param.tag}"><c:param name="tag" value="${param.tag}" /></c:if>
                        <c:if test="${not empty param.sort}"><c:param name="sort" value="${param.sort}" /></c:if>
                    </c:url>

                    <a href="${currPage > 0 ? prevPageUrl : '#'}"
                       class="px-3 py-1.5 text-sm font-medium rounded-lg border transition ${currPage > 0 ? 'bg-white text-slate-700 border-slate-200 hover:bg-slate-50' : 'bg-slate-100 text-slate-400 border-slate-200 pointer-events-none'}">
                        &lsaquo; Trước
                    </a>

                    <span class="px-3 py-1.5 text-sm text-slate-600 font-medium">
                        Trang ${currPage + 1} / ${totalPages}
                    </span>

                    <c:url var="nextPageUrl" value="/">
                        <c:param name="page" value="${currPage + 1}" />
                        <c:if test="${not empty param.q}"><c:param name="q" value="${param.q}" /></c:if>
                        <c:if test="${not empty param.status}"><c:param name="status" value="${param.status}" /></c:if>
                        <c:if test="${not empty param.category}"><c:param name="category" value="${param.category}" /></c:if>
                        <c:if test="${not empty param.tag}"><c:param name="tag" value="${param.tag}" /></c:if>
                        <c:if test="${not empty param.sort}"><c:param name="sort" value="${param.sort}" /></c:if>
                    </c:url>

                    <a href="${currPage + 1 < totalPages ? nextPageUrl : '#'}"
                       class="px-3 py-1.5 text-sm font-medium rounded-lg border transition ${currPage + 1 < totalPages ? 'bg-white text-slate-700 border-slate-200 hover:bg-slate-50' : 'bg-slate-100 text-slate-400 border-slate-200 pointer-events-none'}">
                        Sau &rsaquo;
                    </a>
                </nav>
            </c:if>

        </section>
    </main>

    <!-- ==================== FLOATING KNOWLEDGE CHATBOT ==================== -->
    <div class="fixed bottom-5 right-5 z-40 flex flex-col items-end gap-3">

        <!-- Expandable Chat Window -->
        <div id="chatbotPanel"
             class="hidden w-[calc(100vw-2.5rem)] sm:w-96 bg-white border border-slate-200 rounded-2xl shadow-xl overflow-hidden flex-col">
            <!-- Chat Header -->
            <div class="px-4 py-3 bg-blue-600 text-white flex items-center justify-between">
                <div class="flex items-center gap-2">
                    <span class="inline-flex items-center justify-center w-6 h-6 rounded-md bg-white/20 text-xs font-bold">AI</span>
                    <div>
                        <p class="text-sm font-semibold leading-tight">Hỏi kho tri thức</p>
                        <p class="text-[11px] text-blue-100">Tìm kiếm ngữ nghĩa toàn bộ bài đã lưu</p>
                    </div>
                </div>
                <button type="button" id="chatbotCloseBtn"
                        class="p-1 rounded-lg hover:bg-white/15 transition" aria-label="Đóng khung chat">
                    <svg class="w-4 h-4" fill="none" stroke="currentColor" stroke-width="2" viewBox="0 0 24 24">
                        <path stroke-linecap="round" stroke-linejoin="round" d="M6 18L18 6M6 6l12 12" />
                    </svg>
                </button>
            </div>

            <!-- Chat Messages -->
            <div id="chatMessages" class="h-80 overflow-y-auto p-4 space-y-3 bg-slate-50 text-sm">
                <div class="bg-white border border-slate-200 text-slate-700 rounded-xl rounded-tl-sm px-3.5 py-2.5 shadow-sm">
                    Xin chào! Bạn muốn tìm bài viết nào trong kho lưu trữ? Hãy hỏi theo chủ đề hoặc ý tưởng bạn nhớ.
                </div>
            </div>

            <!-- Typing Indicator -->
            <div id="chatTypingIndicator" class="hidden px-4 py-2 bg-slate-50 border-t border-slate-100">
                <div class="inline-flex items-center gap-2 text-xs text-slate-500">
                    <span class="typing-dots"><span></span><span></span><span></span></span>
                    <span>Gemini đang tìm bài liên quan...</span>
                </div>
            </div>

            <!-- Chat Input -->
            <form id="chatForm" class="p-3 bg-white border-t border-slate-200 flex items-center gap-2">
                <input type="text"
                       id="chatInput"
                       required
                       placeholder="Ví dụ: bài nào nói về Spring RestClient?"
                       class="flex-1 px-3 py-2 text-sm bg-slate-50 border border-slate-200 rounded-lg focus:outline-none focus:ring-2 focus:ring-blue-500/30 focus:border-blue-500 focus:bg-white transition" />
                <button type="submit"
                        id="chatSendBtn"
                        class="px-3 py-2 text-sm font-semibold text-white bg-blue-600 hover:bg-blue-700 disabled:opacity-60 rounded-lg transition shrink-0">
                    Gửi
                </button>
            </form>
        </div>

        <!-- Floating Trigger Button -->
        <button type="button"
                id="chatbotToggleBtn"
                class="inline-flex items-center gap-2 px-4 py-3 text-sm font-semibold text-white bg-blue-600 hover:bg-blue-700 rounded-full shadow-lg hover:shadow-xl transition">
            <span class="inline-flex items-center justify-center px-1.5 py-0.5 text-[11px] font-bold bg-white/20 rounded">AI</span>
            <span>Hỏi kho tri thức</span>
        </button>
    </div>

    <!-- ==================== MANUAL PASTE MODAL ==================== -->
    <div id="manualPasteModal"
         class="fixed inset-0 z-50 hidden items-center justify-center p-4 bg-slate-900/50 backdrop-blur-sm"
         role="dialog"
         aria-modal="true"
         aria-labelledby="manualModalTitle">
        <div class="w-full max-w-2xl bg-white rounded-2xl shadow-2xl border border-slate-200 max-h-[90vh] overflow-y-auto">
            <!-- Header -->
            <div class="px-5 py-4 border-b border-slate-100 flex items-center justify-between">
                <div>
                    <h2 id="manualModalTitle" class="text-base font-bold text-slate-900">
                        Dán nội dung thủ công
                    </h2>
                    <p class="text-xs text-slate-500 mt-0.5">
                        Dùng cho bài Facebook, group kín hoặc trang web chặn trích xuất tự động.
                    </p>
                </div>
                <button type="button"
                        id="closeManualModalBtn"
                        class="p-1.5 text-slate-400 hover:text-slate-700 hover:bg-slate-100 rounded-lg transition"
                        aria-label="Đóng">
                    &times;
                </button>
            </div>

            <!-- Form -->
            <form id="manualIngestForm"
                  action="${ctx}/api/articles"
                  method="post"
                  class="p-5 space-y-4">
                <div>
                    <label for="manualUrlInput" class="block text-xs font-semibold text-slate-700 mb-1">
                        Đường dẫn bài gốc <span class="text-red-500">*</span>
                    </label>
                    <input type="url"
                           id="manualUrlInput"
                           name="url"
                           required
                           maxlength="1000"
                           placeholder="https://www.facebook.com/..."
                           class="w-full px-3 py-2 text-sm bg-slate-50 border border-slate-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-blue-500/30 focus:border-blue-500 focus:bg-white transition" />
                </div>

                <div>
                    <label for="manualTitleInput" class="block text-xs font-semibold text-slate-700 mb-1">
                        Tiêu đề <span class="font-normal text-slate-400">(không bắt buộc — để trống sẽ tự lấy dòng đầu)</span>
                    </label>
                    <input type="text"
                           id="manualTitleInput"
                           name="title"
                           maxlength="500"
                           placeholder="Nhập tiêu đề bài viết..."
                           class="w-full px-3 py-2 text-sm bg-slate-50 border border-slate-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-blue-500/30 focus:border-blue-500 focus:bg-white transition" />
                </div>

                <div>
                    <label for="manualContentInput" class="block text-xs font-semibold text-slate-700 mb-1">
                        Nội dung bài viết <span class="text-red-500">*</span>
                    </label>
                    <textarea id="manualContentInput"
                              name="rawContent"
                              required
                              rows="8"
                              placeholder="Sao chép toàn bộ nội dung bài viết (nhớ bấm 'Xem thêm' trên Facebook trước khi copy) và dán vào đây..."
                              class="w-full px-3 py-2.5 text-sm bg-slate-50 border border-slate-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-blue-500/30 focus:border-blue-500 focus:bg-white transition resize-y"></textarea>
                </div>

                <div class="pt-2 flex items-center justify-end gap-2 border-t border-slate-100">
                    <button type="button"
                            id="cancelManualModalBtn"
                            class="px-4 py-2 text-sm font-medium text-slate-600 hover:bg-slate-100 rounded-lg transition">
                        Hủy
                    </button>
                    <button type="submit"
                            id="manualSubmitBtn"
                            class="inline-flex items-center justify-center gap-2 px-4 py-2 text-sm font-semibold text-white bg-blue-600 hover:bg-blue-700 disabled:opacity-60 disabled:cursor-not-allowed rounded-lg shadow-sm transition">
                        <span id="manualSpinner" class="spinner hidden"></span>
                        <span id="manualBtnText">Lưu &amp; Tóm tắt AI</span>
                    </button>
                </div>
            </form>
        </div>
    </div>

    <!-- ==================== SCRIPTS ==================== -->
    <script>
        window.APP_CONTEXT_PATH = '${ctx}';

        // Bật/tắt khung chat nổi cơ bản ngay cả trước khi nối app.js
        (function () {
            const toggleBtn = document.getElementById('chatbotToggleBtn');
            const closeBtn = document.getElementById('chatbotCloseBtn');
            const panel = document.getElementById('chatbotPanel');
            const chatInput = document.getElementById('chatInput');

            function toggleChat(forceOpen) {
                const shouldOpen = typeof forceOpen === 'boolean' ? forceOpen : panel.classList.contains('hidden');
                panel.classList.toggle('hidden', !shouldOpen);
                panel.classList.toggle('flex', shouldOpen);
                if (shouldOpen && chatInput) {
                    chatInput.focus();
                }
            }

            if (toggleBtn && panel) {
                toggleBtn.addEventListener('click', () => toggleChat());
            }
            if (closeBtn && panel) {
                closeBtn.addEventListener('click', () => toggleChat(false));
            }
        })();

        // Bật/tắt modal Dán nội dung thủ công
        (function () {
            const modal = document.getElementById('manualPasteModal');
            const openBtn = document.getElementById('openManualModalBtn');
            const closeBtn = document.getElementById('closeManualModalBtn');
            const cancelBtn = document.getElementById('cancelManualModalBtn');
            const topUrlInput = document.getElementById('articleUrlInput');
            const manualUrlInput = document.getElementById('manualUrlInput');
            const manualContentInput = document.getElementById('manualContentInput');
            const manualForm = document.getElementById('manualIngestForm');
            const manualSubmitBtn = document.getElementById('manualSubmitBtn');
            const manualSpinner = document.getElementById('manualSpinner');
            const manualBtnText = document.getElementById('manualBtnText');

            if (!modal) return;

            function openManualModal(prefillUrl) {
                const candidateUrl = (typeof prefillUrl === 'string' && prefillUrl.trim())
                    ? prefillUrl.trim()
                    : (topUrlInput ? topUrlInput.value.trim() : '');

                if (candidateUrl && manualUrlInput) {
                    manualUrlInput.value = candidateUrl;
                }

                modal.classList.remove('hidden');
                modal.classList.add('flex');

                if (manualUrlInput && manualUrlInput.value.trim()) {
                    manualContentInput?.focus();
                } else {
                    manualUrlInput?.focus();
                }
            }

            function closeManualModal() {
                modal.classList.add('hidden');
                modal.classList.remove('flex');
            }

            window.openManualPasteModal = openManualModal;

            openBtn?.addEventListener('click', () => openManualModal());
            closeBtn?.addEventListener('click', closeManualModal);
            cancelBtn?.addEventListener('click', closeManualModal);

            modal.addEventListener('click', (e) => {
                if (e.target === modal) closeManualModal();
            });

            document.addEventListener('keydown', (e) => {
                if (e.key === 'Escape' && !modal.classList.contains('hidden')) {
                    closeManualModal();
                }
            });

            manualForm?.addEventListener('submit', () => {
                if (manualSubmitBtn) manualSubmitBtn.disabled = true;
                manualSpinner?.classList.remove('hidden');
                if (manualBtnText) manualBtnText.textContent = 'Đang tóm tắt AI...';
            });
        })();
    </script>
    <script src="${ctx}/resources/js/app.js"></script>
</body>
</html>