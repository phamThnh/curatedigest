<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fn" uri="jakarta.tags.functions" %>
<%
    pageContext.setAttribute("newLineChar", "\n");
%>
<c:set var="ctx" value="${pageContext.request.contextPath}" />
<!DOCTYPE html>
<html lang="vi">
<jsp:include page="head.jsp">
    <jsp:param name="pageTitle" value="${article.title} — CurateDigest Lite" />
</jsp:include>

<body id="readerPage"
      data-article-id="${article.id}"
      data-reader-theme="light"
      class="reader-surface font-sans antialiased min-h-screen flex flex-col transition-colors duration-200">

    <!-- Áp dụng theme đã lưu sớm nhất có thể để tránh nháy màn hình trắng khi tải trang -->
    <script>
        (function () {
            try {
                const savedTheme = localStorage.getItem('curatedigest_reader_theme');
                if (savedTheme === 'light' || savedTheme === 'sepia' || savedTheme === 'dark') {
                    document.body.setAttribute('data-reader-theme', savedTheme);
                }
            } catch (_) {}
        })();
    </script>

    <!-- ==================== READING PROGRESS BAR ==================== -->
    <div class="fixed top-0 left-0 right-0 z-50 h-0.5 bg-transparent pointer-events-none">
        <div id="readingProgressBar" class="h-full w-0 bg-blue-600 transition-[width] duration-75"></div>
    </div>

    <!-- ==================== READER STICKY TOOLBAR ==================== -->
    <header class="reader-toolbar sticky top-0 z-30 border-b backdrop-blur transition-colors duration-200">
        <div class="max-w-5xl mx-auto px-4 sm:px-6 py-2.5 flex flex-wrap items-center justify-between gap-3">

            <!-- Left: Quay lại thư viện -->
            <div class="flex items-center gap-2">
                <a href="${ctx}/"
                   class="reader-btn inline-flex items-center gap-1.5 px-3 py-1.5 text-sm font-medium rounded-lg border transition">
                    <svg class="w-4 h-4" fill="none" stroke="currentColor" stroke-width="2" viewBox="0 0 24 24">
                        <path stroke-linecap="round" stroke-linejoin="round" d="M10 19l-7-7m0 0l7-7m-7 7h18" />
                    </svg>
                    <span>Thư viện</span>
                </a>

                <a href="<c:out value='${article.url}'/>"
                   target="_blank"
                   rel="noopener noreferrer"
                   title="Mở bài viết gốc trên tab mới"
                   class="reader-btn hidden sm:inline-flex items-center gap-1 px-2.5 py-1.5 text-xs font-medium rounded-lg border transition">
                    <span>Bài gốc</span>
                    <svg class="w-3.5 h-3.5" fill="none" stroke="currentColor" stroke-width="2" viewBox="0 0 24 24">
                        <path stroke-linecap="round" stroke-linejoin="round" d="M10 6H6a2 2 0 00-2 2v10a2 2 0 002 2h10a2 2 0 002-2v-4M14 4h6m0 0v6m0-6L10 14" />
                    </svg>
                </a>
            </div>

            <!-- Center: Thanh điều chỉnh Cỡ chữ & Chế độ nền -->
            <div class="flex flex-wrap items-center gap-2">
                <!-- Font Size Controls -->
                <div class="reader-control-group inline-flex items-center rounded-lg border overflow-hidden" role="group" aria-label="Cỡ chữ">
                    <button type="button"
                            id="fontDecreaseBtn"
                            title="Giảm cỡ chữ"
                            class="reader-control-btn px-2.5 py-1.5 text-xs font-semibold transition">
                        A-
                    </button>
                    <button type="button"
                            id="fontResetBtn"
                            title="Đặt lại cỡ chữ mặc định (18px)"
                            class="reader-control-btn px-2 py-1.5 text-xs font-medium border-x min-w-[3rem] text-center transition">
                        <span id="fontSizeLabel">18px</span>
                    </button>
                    <button type="button"
                            id="fontIncreaseBtn"
                            title="Tăng cỡ chữ"
                            class="reader-control-btn px-2.5 py-1.5 text-xs font-semibold transition">
                        A+
                    </button>
                </div>

                <!-- Theme Switcher: Sáng / Sepia / Tối -->
                <div class="reader-control-group inline-flex items-center rounded-lg border p-0.5 gap-0.5" role="group" aria-label="Chế độ nền">
                    <button type="button"
                            data-theme-choice="light"
                            class="reader-theme-btn px-2.5 py-1 text-xs font-medium rounded-md transition">
                        Sáng
                    </button>
                    <button type="button"
                            data-theme-choice="sepia"
                            class="reader-theme-btn px-2.5 py-1 text-xs font-medium rounded-md transition">
                        Sepia
                    </button>
                    <button type="button"
                            data-theme-choice="dark"
                            class="reader-theme-btn px-2.5 py-1 text-xs font-medium rounded-md transition">
                        Tối
                    </button>
                </div>
            </div>

            <!-- Right: Yêu thích & Đánh dấu đã đọc -->
            <div class="flex items-center gap-1.5">
                <button type="button"
                        id="readerFavoriteBtn"
                        data-article-id="${article.id}"
                        data-is-favorite="${article.isFavorite ? 'true' : 'false'}"
                        title="${article.isFavorite ? 'Bỏ yêu thích' : 'Thêm vào yêu thích'}"
                        class="reader-btn p-2 rounded-lg border transition ${article.isFavorite ? 'text-rose-500 border-rose-300' : ''}">
                    <svg class="w-4 h-4" fill="${article.isFavorite ? 'currentColor' : 'none'}" stroke="currentColor" stroke-width="2" viewBox="0 0 24 24">
                        <path stroke-linecap="round" stroke-linejoin="round" d="M4.318 6.318a4.5 4.5 0 000 6.364L12 20.364l7.682-7.682a4.5 4.5 0 00-6.364-6.364L12 7.636l-1.318-1.318a4.5 4.5 0 00-6.364 0z" />
                    </svg>
                </button>

                <button type="button"
                        id="readerArchiveBtn"
                        data-article-id="${article.id}"
                        data-current-status="${article.status}"
                        class="reader-btn inline-flex items-center gap-1.5 px-3 py-1.5 text-xs font-semibold rounded-lg border transition ${article.status == 'ARCHIVED' ? 'text-emerald-600 border-emerald-400' : ''}">
                    <svg class="w-4 h-4" fill="none" stroke="currentColor" stroke-width="2" viewBox="0 0 24 24">
                        <path stroke-linecap="round" stroke-linejoin="round" d="M9 12l2 2 4-4m6 2a9 9 0 11-18 0 9 9 0 0118 0z" />
                    </svg>
                    <span id="readerArchiveBtnText">
                        <c:out value="${article.status == 'ARCHIVED' ? 'Đã đọc' : 'Đánh dấu đã đọc'}" />
                    </span>
                </button>
            </div>

        </div>
    </header>

    <!-- ==================== FLOATING TOAST CONTAINER ==================== -->
    <div id="toastContainer"
         class="fixed top-20 right-4 z-50 flex flex-col gap-2 w-[calc(100vw-2rem)] max-w-sm pointer-events-none"
         aria-live="polite"></div>

    <!-- ==================== MAIN READER CONTENT ==================== -->
    <main class="flex-1 w-full max-w-3xl mx-auto px-4 sm:px-6 py-8 sm:py-12">

        <!-- Article Header Meta -->
        <header class="mb-8 space-y-4">
            <div class="flex flex-wrap items-center gap-2 text-xs">
                <span class="px-2.5 py-1 font-semibold rounded-md bg-blue-600/10 text-blue-600">
                    <c:out value="${not empty article.category ? article.category : 'Chưa phân loại'}" />
                </span>
                <span class="reader-muted">&bull;</span>
                <span class="reader-muted">
                    <c:out value="${not empty article.readingTimeMinutes ? article.readingTimeMinutes : 1}" /> phút đọc
                </span>
                <c:if test="${not empty article.createdAt}">
                    <span class="reader-muted">&bull;</span>
                    <span class="reader-muted">
                        Lưu ngày <c:out value="${fn:substring(article.createdAt, 0, 10)}" />
                    </span>
                </c:if>
            </div>

            <h1 class="text-2xl sm:text-4xl font-bold tracking-tight leading-tight">
                <c:out value="${article.title}" />
            </h1>

            <p class="text-xs reader-muted break-all">
                Nguồn:
                <a href="<c:out value='${article.url}'/>"
                   target="_blank"
                   rel="noopener noreferrer"
                   class="text-blue-500 hover:underline">
                    <c:out value="${article.url}" />
                </a>
            </p>

            <!-- Tags -->
            <c:if test="${not empty article.tags}">
                <div class="flex flex-wrap gap-1.5 pt-1">
                    <c:forEach items="${article.tags}" var="tag">
                        <c:url var="tagUrl" value="/">
                            <c:param name="tag" value="${tag.name}" />
                        </c:url>
                        <a href="${tagUrl}"
                           class="reader-tag px-2.5 py-1 text-xs font-medium rounded-full border transition">
                            #<c:out value="${tag.name}" />
                        </a>
                    </c:forEach>
                </div>
            </c:if>
        </header>

        <!-- AI On-Demand Deep Reading Assistant -->
        <section id="aiDeepReadBox"
                 data-article-id="${article.id}"
                 class="reader-summary-box mb-8 rounded-2xl border p-4 sm:p-5 transition-colors">
            <div class="flex flex-wrap items-center justify-between gap-2 mb-3">
                <div class="flex items-center gap-2">
                    <span class="inline-flex items-center justify-center w-6 h-6 rounded-md bg-blue-600 text-white text-xs font-bold">
                        AI
                    </span>
                    <h2 class="text-sm font-bold tracking-tight">
                        Trợ lý đọc sâu
                    </h2>
                    <span class="text-xs reader-muted hidden sm:inline">
                        — Chọn góc độ muốn AI phân tích
                    </span>
                </div>

                <div id="aiDeepReadActions" class="hidden items-center gap-1.5">
                    <button type="button"
                            id="aiDeepReadRegenBtn"
                            title="Phân tích lại bằng Gemini"
                            class="reader-btn px-2.5 py-1 text-xs font-medium rounded-lg border transition">
                        Tạo lại
                    </button>
                    <button type="button"
                            id="aiDeepReadCloseBtn"
                            title="Thu gọn khung phân tích"
                            class="reader-btn px-2.5 py-1 text-xs font-medium rounded-lg border transition">
                        Thu gọn
                    </button>
                </div>
            </div>

            <!-- 4 Chế độ phân tích On-demand -->
            <div class="flex flex-wrap gap-2">
                <button type="button"
                        data-ai-mode="OUTLINE"
                        class="ai-mode-btn reader-btn px-3 py-1.5 text-xs font-semibold rounded-lg border transition">
                    Tóm tắt từng phần
                </button>
                <button type="button"
                        data-ai-mode="TAKEAWAYS"
                        class="ai-mode-btn reader-btn px-3 py-1.5 text-xs font-semibold rounded-lg border transition">
                    Bài học &amp; Áp dụng
                </button>
                <button type="button"
                        data-ai-mode="ELI5"
                        class="ai-mode-btn reader-btn px-3 py-1.5 text-xs font-semibold rounded-lg border transition">
                    Giải thích dễ hiểu
                </button>
                <button type="button"
                        data-ai-mode="CRITICAL"
                        class="ai-mode-btn reader-btn px-3 py-1.5 text-xs font-semibold rounded-lg border transition">
                    Góc nhìn phản biện
                </button>
            </div>

            <!-- Loading State -->
            <div id="aiDeepReadLoading" class="hidden mt-4 pt-4 border-t reader-border items-center gap-2.5 text-sm reader-muted">
                <span class="spinner"></span>
                <span>Gemini đang đọc bài và phân tích theo yêu cầu của bạn...</span>
            </div>

            <!-- Result Output -->
            <div id="aiDeepReadResult"
                 class="hidden mt-4 pt-4 border-t reader-border text-sm sm:text-base leading-relaxed space-y-2.5">
            </div>
        </section>

        <!-- Optional Thumbnail Cover -->
        <c:if test="${not empty article.thumbnailUrl}">
            <figure class="mb-8 rounded-2xl overflow-hidden border reader-border">
                <img src="<c:out value='${article.thumbnailUrl}'/>"
                     alt="<c:out value='${article.title}'/>"
                     onerror="this.parentElement.remove()"
                     class="w-full max-h-[420px] object-cover" />
            </figure>
        </c:if>

        <!-- Clean Article Body (Font size controlled by JS + localStorage) -->
        <article id="readerArticleBody"
                 class="reader-prose leading-relaxed"
                 style="font-size: 18px;">
            <c:choose>
                <c:when test="${not empty article.cleanContent}">
                    <c:forEach items="${fn:split(article.cleanContent, newLineChar)}" var="paragraph">
                        <c:set var="trimmedPara" value="${fn:trim(paragraph)}" />
                        <c:if test="${not empty trimmedPara}">
                            <p class="mb-5"><c:out value="${trimmedPara}" /></p>
                        </c:if>
                    </c:forEach>
                </c:when>
                <c:otherwise>
                    <div class="reader-summary-box rounded-xl border border-dashed p-6 text-center text-sm reader-muted">
                        Chưa có nội dung văn bản cho bài viết này. Bạn có thể bấm
                        <a href="<c:out value='${article.url}'/>" target="_blank" rel="noopener noreferrer" class="text-blue-500 hover:underline font-medium">
                            mở bài gốc
                        </a>
                        để xem trực tiếp.
                    </div>
                </c:otherwise>
            </c:choose>
        </article>

        <!-- Footer Navigation -->
        <footer class="mt-12 pt-6 border-t reader-border flex flex-wrap items-center justify-between gap-3 text-sm">
            <a href="${ctx}/" class="text-blue-600 hover:underline font-medium">
                &larr; Quay lại danh sách bài viết
            </a>
            <button type="button"
                    onclick="window.scrollTo({ top: 0, behavior: 'smooth' })"
                    class="reader-btn px-3 py-1.5 text-xs font-medium rounded-lg border transition">
                Lên đầu trang &uarr;
            </button>
        </footer>

    </main>

    <!-- ==================== FLOATING CHATBOT (Sẵn sàng cho Ngày 24) ==================== -->
    <div class="fixed bottom-5 right-5 z-40 flex flex-col items-end gap-3"
         data-article-id="${article.id}">
        <div id="chatbotPanel"
             class="hidden w-[calc(100vw-2.5rem)] sm:w-96 bg-white text-slate-800 border border-slate-200 rounded-2xl shadow-xl overflow-hidden flex-col">
            <div class="px-4 py-3 bg-blue-600 text-white flex items-center justify-between">
                <div class="flex items-center gap-2">
                    <span class="inline-flex items-center justify-center w-6 h-6 rounded-md bg-white/20 text-xs font-bold">AI</span>
                    <div>
                        <p class="text-sm font-semibold leading-tight">Hỏi AI về bài viết này</p>
                        <p class="text-[11px] text-blue-100">Giải thích thuật ngữ &amp; đào sâu nội dung</p>
                    </div>
                </div>
                <button type="button" id="chatbotCloseBtn"
                        class="p-1 rounded-lg hover:bg-white/15 transition" aria-label="Đóng khung chat">
                    <svg class="w-4 h-4" fill="none" stroke="currentColor" stroke-width="2" viewBox="0 0 24 24">
                        <path stroke-linecap="round" stroke-linejoin="round" d="M6 18L18 6M6 6l12 12" />
                    </svg>
                </button>
            </div>

            <div id="chatMessages" class="h-80 overflow-y-auto p-4 space-y-3 bg-slate-50 text-sm">
                <div class="bg-white border border-slate-200 text-slate-700 rounded-xl rounded-tl-sm px-3.5 py-2.5 shadow-sm">
                    Bạn có thắc mắc gì về bài viết <strong><c:out value="${article.title}" /></strong> không?
                </div>
            </div>

            <div id="chatTypingIndicator" class="hidden px-4 py-2 bg-slate-50 border-t border-slate-100">
                <div class="inline-flex items-center gap-2 text-xs text-slate-500">
                    <span class="typing-dots"><span></span><span></span><span></span></span>
                    <span>Gemini đang trả lời...</span>
                </div>
            </div>

            <form id="chatForm" class="p-3 bg-white border-t border-slate-200 flex items-center gap-2">
                <input type="text"
                       id="chatInput"
                       required
                       placeholder="Hỏi về thuật ngữ hoặc ý chính trong bài..."
                       class="flex-1 px-3 py-2 text-sm bg-slate-50 border border-slate-200 rounded-lg focus:outline-none focus:ring-2 focus:ring-blue-500/30 focus:border-blue-500 focus:bg-white transition" />
                <button type="submit"
                        id="chatSendBtn"
                        class="px-3 py-2 text-sm font-semibold text-white bg-blue-600 hover:bg-blue-700 disabled:opacity-60 rounded-lg transition shrink-0">
                    Gửi
                </button>
            </form>
        </div>

        <button type="button"
                id="chatbotToggleBtn"
                class="inline-flex items-center gap-2 px-4 py-3 text-sm font-semibold text-white bg-blue-600 hover:bg-blue-700 rounded-full shadow-lg hover:shadow-xl transition">
            <span class="inline-flex items-center justify-center px-1.5 py-0.5 text-[11px] font-bold bg-white/20 rounded">AI</span>
            <span>Hỏi bài viết này</span>
        </button>
    </div>

    <!-- ==================== FLOATING CHATBOT WIDGET ==================== -->
    <jsp:include page="chatbot-widget.jsp">
        <jsp:param name="articleId" value="${article.id}" />
    </jsp:include>

    <!-- ==================== SCRIPTS ==================== -->
    <script>
        window.APP_CONTEXT_PATH = '${ctx}';
    </script>
    <script src="${ctx}/resources/js/app.js"></script>
</body>
</html>