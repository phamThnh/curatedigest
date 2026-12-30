<%@ page contentType="text/html;charset=UTF-8" language="java" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<c:set var="widgetArticleId" value="${param.articleId}" />
<c:set var="isArticleMode" value="${not empty widgetArticleId}" />

<div id="chatbotWidget"
     data-article-id="<c:out value='${widgetArticleId}' />"
     class="fixed bottom-5 right-5 z-50 flex flex-col items-end gap-3">

    <!-- Popup Panel -->
    <div id="chatbotPanel"
         class="hidden flex-col w-[360px] max-w-[calc(100vw-2.5rem)] h-[480px] max-h-[calc(100vh-7rem)] bg-white rounded-2xl border border-slate-200 shadow-2xl overflow-hidden">

        <!-- Header -->
        <div class="px-4 py-3 bg-blue-600 text-white flex items-center justify-between gap-2 shrink-0">
            <div class="min-w-0">
                <h3 class="text-sm font-semibold leading-tight truncate">
                    <c:choose>
                        <c:when test="${isArticleMode}">Trợ lý AI • Hỏi bài viết này</c:when>
                        <c:otherwise>Trợ lý AI • Tìm kiếm kho tri thức</c:otherwise>
                    </c:choose>
                </h3>
                <p class="text-[11px] text-blue-100 truncate">
                    <c:choose>
                        <c:when test="${isArticleMode}">Giải thích & hỏi đáp dựa trên nội dung bài</c:when>
                        <c:otherwise>Hỏi theo chủ đề để tìm nhanh bài đã lưu</c:otherwise>
                    </c:choose>
                </p>
            </div>
            <button type="button" id="chatbotCloseBtn"
                    aria-label="Đóng khung chat"
                    class="p-1.5 rounded-lg text-blue-100 hover:text-white hover:bg-blue-700 transition">
                <svg class="w-4 h-4" fill="none" stroke="currentColor" stroke-width="2" viewBox="0 0 24 24">
                    <path stroke-linecap="round" stroke-linejoin="round" d="M6 18L18 6M6 6l12 12" />
                </svg>
            </button>
        </div>

        <!-- Messages -->
        <div id="chatMessages" class="flex-1 overflow-y-auto p-3.5 space-y-3 bg-slate-50">
            <button type="button" id="chatLoadMoreBtn"
                    class="hidden w-full py-1.5 text-xs font-medium text-blue-600 bg-blue-50 hover:bg-blue-100 border border-blue-200 rounded-lg transition">
                Tải thêm tin nhắn cũ
            </button>
            <div id="chatEmptyHint" class="text-center text-xs text-slate-400 py-8 px-3">
                <c:choose>
                    <c:when test="${isArticleMode}">Hãy đặt câu hỏi hoặc yêu cầu giải thích thuật ngữ trong bài viết này.</c:when>
                    <c:otherwise>Hỏi tôi bất cứ điều gì, ví dụ: "Tìm bài viết về Java hoặc System Design".</c:otherwise>
                </c:choose>
            </div>
        </div>

        <!-- Typing indicator -->
        <div id="chatTypingIndicator" class="hidden px-4 py-1.5 text-xs text-slate-500 bg-slate-50 border-t border-slate-100">
            AI đang trả lời...
        </div>

        <!-- Input Form -->
        <form id="chatForm" class="p-3 bg-white border-t border-slate-200 flex items-center gap-2 shrink-0">
            <input type="text" id="chatInput"
                   autocomplete="off"
                   placeholder="Nhập câu hỏi của bạn..."
                   class="flex-1 px-3 py-2 text-sm text-slate-800 bg-slate-50 border border-slate-200 rounded-xl focus:outline-none focus:ring-2 focus:ring-blue-500 focus:border-blue-500" />
            <button type="submit" id="chatSendBtn"
                    class="px-3.5 py-2 text-sm font-semibold text-white bg-blue-600 hover:bg-blue-700 disabled:opacity-50 rounded-xl transition shrink-0">
                Gửi
            </button>
        </form>
    </div>

    <!-- Floating Toggle Button -->
    <button type="button" id="chatbotToggleBtn"
            aria-label="Mở trợ lý AI"
            class="inline-flex items-center gap-2 px-4 py-3 text-sm font-semibold text-white bg-blue-600 hover:bg-blue-700 rounded-full shadow-lg hover:shadow-xl transition">
        <span class="inline-flex items-center justify-center px-1.5 py-0.5 text-[11px] font-bold bg-white/20 rounded">AI</span>
        <span>
            <c:choose>
                <c:when test="${isArticleMode}">Hỏi bài viết</c:when>
                <c:otherwise>Trợ lý AI</c:otherwise>
            </c:choose>
        </span>
    </button>
</div>
