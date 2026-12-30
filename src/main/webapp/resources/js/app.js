(function () {
    'use strict';

    const CTX = window.APP_CONTEXT_PATH || '';

    // ==================== HELPERS ====================

    function escapeHtml(value) {
        if (value === null || value === undefined) return '';
        return String(value)
            .replace(/&/g, '&amp;')
            .replace(/</g, '&lt;')
            .replace(/>/g, '&gt;')
            .replace(/"/g, '&quot;')
            .replace(/'/g, '&#39;');
    }

    function isSafeHttpUrl(url) {
        if (!url || typeof url !== 'string') return false;
        const trimmed = url.trim();
        return /^https?:\/\//i.test(trimmed);
    }

    function readStorage(key, fallback = '') {
        try {
            const val = localStorage.getItem(key);
            return val !== null ? val : fallback;
        } catch (_) {
            return fallback;
        }
    }

    function writeStorage(key, value) {
        try {
            localStorage.setItem(key, String(value));
        } catch (_) {
            // Bỏ qua nếu trình duyệt chặn localStorage (VD: chế độ ẩn danh nghiêm ngặt)
        }
    }

    function showToast(message, type = 'info') {
        const container = document.getElementById('toastContainer');
        if (!container) return;

        const styles = {
            success: 'bg-emerald-50 text-emerald-800 border-emerald-200',
            error: 'bg-red-50 text-red-800 border-red-200',
            warning: 'bg-amber-50 text-amber-800 border-amber-200',
            info: 'bg-blue-50 text-blue-800 border-blue-200'
        };

        const toast = document.createElement('div');
        toast.className = `pointer-events-auto flex items-start justify-between gap-3 px-4 py-3 text-sm rounded-xl border shadow-lg transition-all duration-300 ${styles[type] || styles.info}`;
        toast.setAttribute('role', 'alert');
        toast.innerHTML = `
            <span class="leading-snug">${escapeHtml(message)}</span>
            <button type="button" class="shrink-0 opacity-70 hover:opacity-100 font-bold leading-none" aria-label="Đóng">&times;</button>
        `;

        const dismiss = () => {
            toast.classList.add('opacity-0', 'translate-x-2');
            setTimeout(() => toast.remove(), 250);
        };

        toast.querySelector('button').addEventListener('click', dismiss);
        container.appendChild(toast);
        setTimeout(dismiss, type === 'error' ? 6000 : 4000);
    }

    async function extractErrorMessage(response, fallbackMsg) {
        try {
            const data = await response.json();
            if (data && (data.error || data.message)) {
                return data.error || data.message;
            }
        } catch (_) {
            // Bỏ qua nếu response không phải JSON
        }
        return fallbackMsg || `Có lỗi xảy ra (HTTP ${response.status}).`;
    }

    function adjustCounter(elementId, delta) {
        const el = document.getElementById(elementId);
        if (!el) return;
        const current = parseInt(el.textContent, 10);
        if (!Number.isNaN(current)) {
            el.textContent = String(Math.max(0, current + delta));
        }
    }

    function getStatusBadgeMarkup(status) {
        switch (status) {
            case 'READING':
                return {
                    classes: 'article-status-badge inline-flex items-center gap-1 text-xs font-medium text-blue-600',
                    title: 'Đang đọc',
                    html: '<span class="w-2 h-2 rounded-full bg-blue-500"></span>Đang đọc'
                };
            case 'ARCHIVED':
                return {
                    classes: 'article-status-badge inline-flex items-center gap-1 text-xs font-medium text-emerald-600',
                    title: 'Đã đọc / Lưu trữ',
                    html: '<span class="w-2 h-2 rounded-full bg-emerald-500"></span>Đã đọc'
                };
            default:
                return {
                    classes: 'article-status-badge inline-flex items-center gap-1 text-xs font-medium text-amber-600',
                    title: 'Chưa đọc',
                    html: '<span class="w-2 h-2 rounded-full bg-amber-400"></span>Chưa đọc'
                };
        }
    }

    function createArticleCardElement(article) {
        const id = article.id;
        const title = article.title || article.url || 'Bài viết mới';
        const url = article.url || '';
        const category = (article.category && article.category.trim()) ? article.category : 'Chưa phân loại';
        const readingMinutes = article.readingTimeMinutes || 1;
        const status = article.status || 'UNREAD';
        const isFav = Boolean(article.isFavorite ?? article.favorite);
        const badge = getStatusBadgeMarkup(status);

        let bullets = Array.isArray(article.summaryBullets) ? article.summaryBullets : [];
        if (bullets.length === 0 && typeof article.aiSummary === 'string' && article.aiSummary.trim()) {
            bullets = article.aiSummary
                .split('\n')
                .map(line => line.trim().replace(/^[-•*]\s*/, ''))
                .filter(Boolean)
                .slice(0, 3);
        }

        const tags = Array.isArray(article.tags) ? article.tags : [];

        const thumbnailHtml = isSafeHttpUrl(article.thumbnailUrl)
            ? `<a href="${CTX}/read/${encodeURIComponent(id)}" class="block aspect-[16/9] bg-slate-100 overflow-hidden border-b border-slate-100">
                   <img src="${escapeHtml(article.thumbnailUrl)}"
                        alt="${escapeHtml(title)}"
                        loading="lazy"
                        onerror="this.parentElement.remove()"
                        class="w-full h-full object-cover hover:scale-105 transition duration-300" />
               </a>`
            : '';

        const summaryHtml = bullets.length > 0
            ? `<ul class="space-y-1.5 text-sm text-slate-600 leading-relaxed">
                   ${bullets.map(b => `
                       <li class="flex items-start gap-2">
                           <span class="mt-1.5 w-1.5 h-1.5 rounded-full bg-blue-400 shrink-0"></span>
                           <span class="line-clamp-2">${escapeHtml(b)}</span>
                       </li>
                   `).join('')}
               </ul>`
            : '';

        const tagsHtml = tags.length > 0
            ? `<div class="flex flex-wrap gap-1.5 pt-1">
                   ${tags.map(t => {
                const tagName = typeof t === 'string' ? t : (t.name || '');
                if (!tagName) return '';
                return `<a href="${CTX}/?tag=${encodeURIComponent(tagName)}"
                                  class="px-2 py-0.5 text-xs font-medium text-slate-600 bg-slate-100 hover:bg-blue-50 hover:text-blue-700 rounded-full transition">
                                   #${escapeHtml(tagName)}
                               </a>`;
            }).join('')}
               </div>`
            : '';

        const card = document.createElement('article');
        card.setAttribute('data-article-id', id);
        card.setAttribute('data-status', status);
        card.className = 'article-card bg-white rounded-xl border border-blue-200 overflow-hidden flex flex-col justify-between shadow-sm hover:shadow-md hover:border-slate-300 transition';

        card.innerHTML = `
            <div>
                ${thumbnailHtml}
                <div class="p-5 space-y-3">
                    <div class="flex items-center justify-between gap-2">
                        <span class="inline-flex items-center px-2.5 py-0.5 text-xs font-medium rounded-md bg-blue-50 text-blue-700 border border-blue-100 truncate max-w-[55%]">
                            ${escapeHtml(category)}
                        </span>
                        <div class="flex items-center gap-2 shrink-0">
                            <span class="text-[11px] text-slate-400" title="Thời gian đọc ước tính">${escapeHtml(readingMinutes)} phút</span>
                            <span class="${badge.classes}" title="${badge.title}">${badge.html}</span>
                        </div>
                    </div>

                    <div>
                        <h2 class="text-base font-semibold text-slate-900 leading-snug line-clamp-2 hover:text-blue-600 transition">
                            <a href="${CTX}/read/${encodeURIComponent(id)}">${escapeHtml(title)}</a>
                        </h2>
                        <p class="mt-1 text-xs text-slate-400 truncate">${escapeHtml(url)}</p>
                    </div>

                    ${summaryHtml}
                    ${tagsHtml}
                </div>
            </div>

            <div class="px-5 py-3 border-t border-slate-100 bg-slate-50/50 flex items-center justify-between gap-2">
                <a href="${CTX}/read/${encodeURIComponent(id)}"
                   class="inline-flex items-center gap-1 px-3 py-1.5 text-xs font-semibold text-blue-700 bg-blue-50 hover:bg-blue-100 rounded-lg transition">
                    Đọc ngay &rarr;
                </a>

                <div class="flex items-center gap-1">
                    <button type="button"
                            data-favorite-id="${escapeHtml(id)}"
                            data-is-favorite="${isFav ? 'true' : 'false'}"
                            title="${isFav ? 'Bỏ yêu thích' : 'Thêm vào yêu thích'}"
                            class="favorite-article-btn p-1.5 rounded-lg transition ${isFav ? 'text-rose-500 bg-rose-50 hover:bg-rose-100' : 'text-slate-400 hover:text-rose-500 hover:bg-rose-50'}">
                        <svg class="w-4 h-4" fill="${isFav ? 'currentColor' : 'none'}" stroke="currentColor" stroke-width="2" viewBox="0 0 24 24">
                            <path stroke-linecap="round" stroke-linejoin="round" d="M4.318 6.318a4.5 4.5 0 000 6.364L12 20.364l7.682-7.682a4.5 4.5 0 00-6.364-6.364L12 7.636l-1.318-1.318a4.5 4.5 0 00-6.364 0z" />
                        </svg>
                    </button>

                    <button type="button"
                            data-status-id="${escapeHtml(id)}"
                            data-current-status="${escapeHtml(status)}"
                            title="${status === 'ARCHIVED' ? 'Đánh dấu chưa đọc' : 'Đánh dấu đã đọc'}"
                            class="status-article-btn p-1.5 rounded-lg transition ${status === 'ARCHIVED' ? 'text-emerald-600 bg-emerald-50 hover:bg-emerald-100' : 'text-slate-400 hover:text-emerald-600 hover:bg-emerald-50'}">
                        <svg class="w-4 h-4" fill="none" stroke="currentColor" stroke-width="2" viewBox="0 0 24 24">
                            <path stroke-linecap="round" stroke-linejoin="round" d="M9 12l2 2 4-4m6 2a9 9 0 11-18 0 9 9 0 0118 0z" />
                        </svg>
                    </button>

                    <button type="button"
                            data-delete-id="${escapeHtml(id)}"
                            title="Xóa bài viết"
                            class="delete-article-btn p-1.5 text-slate-400 hover:text-red-600 hover:bg-red-50 rounded-lg transition">
                        <svg class="w-4 h-4" fill="none" stroke="currentColor" stroke-width="2" viewBox="0 0 24 24">
                            <path stroke-linecap="round" stroke-linejoin="round" d="M19 7l-.867 12.142A2 2 0 0116.138 21H7.862a2 2 0 01-1.995-1.858L5 7m5 4v6m4-6v6m1-10V4a1 1 0 00-1-1h-4a1 1 0 00-1 1v3M4 7h16" />
                        </svg>
                    </button>
                </div>
            </div>
        `;

        return card;
    }

    function prependArticleToGrid(article) {
        const grid = document.getElementById('articleGrid');
        if (grid) {
            const emptyState = document.getElementById('emptyState');
            if (emptyState) emptyState.remove();

            const skeleton = document.getElementById('skeletonCard');
            const newCard = createArticleCardElement(article);

            if (skeleton && skeleton.parentNode === grid) {
                skeleton.insertAdjacentElement('afterend', newCard);
            } else {
                grid.prepend(newCard);
            }
            adjustCounter('visibleTotalCount', 1);
        }

        adjustCounter('statTotalCount', 1);
        adjustCounter('statUnreadCount', 1);
    }

    function renderEmptyStateIfNeeded() {
        const grid = document.getElementById('articleGrid');
        if (!grid) return;
        if (grid.querySelectorAll('.article-card').length > 0) return;

        const empty = document.createElement('div');
        empty.id = 'emptyState';
        empty.className = 'col-span-full bg-white border border-dashed border-slate-300 rounded-xl p-10 text-center';
        empty.innerHTML = `
            <h3 class="text-base font-semibold text-slate-900">Chưa có bài viết nào</h3>
            <p class="mt-1 text-sm text-slate-500 max-w-md mx-auto">
                Dán đường dẫn một bài blog vào thanh phía trên hoặc dùng nút <strong>Dán tay</strong> cho bài viết Facebook để lưu và tóm tắt bằng Gemini AI.
            </p>
        `;
        grid.appendChild(empty);
    }

    // ==================== MANUAL PASTE MODAL ====================

    const modal = document.getElementById('manualPasteModal');
    const openManualBtn = document.getElementById('openManualModalBtn');
    const closeManualBtn = document.getElementById('closeManualModalBtn');
    const cancelManualBtn = document.getElementById('cancelManualModalBtn');
    const topUrlInput = document.getElementById('articleUrlInput');
    const manualUrlInput = document.getElementById('manualUrlInput');
    const manualTitleInput = document.getElementById('manualTitleInput');
    const manualContentInput = document.getElementById('manualContentInput');

    function openManualModal(prefillUrl) {
        if (!modal) return;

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
        if (!modal) return;
        modal.classList.add('hidden');
        modal.classList.remove('flex');
    }

    window.openManualPasteModal = openManualModal;

    openManualBtn?.addEventListener('click', () => openManualModal());
    closeManualBtn?.addEventListener('click', closeManualModal);
    cancelManualBtn?.addEventListener('click', closeManualModal);

    modal?.addEventListener('click', (e) => {
        if (e.target === modal) closeManualModal();
    });

    document.addEventListener('keydown', (e) => {
        if (e.key === 'Escape' && modal && !modal.classList.contains('hidden')) {
            closeManualModal();
        }
    });

    // ==================== SAVE ARTICLE: AUTO URL (POST /api/articles/save) ====================

    const ingestForm = document.getElementById('ingestForm');
    const ingestSubmitBtn = document.getElementById('ingestSubmitBtn');
    const ingestSpinner = document.getElementById('ingestSpinner');
    const ingestBtnText = document.getElementById('ingestBtnText');
    const skeletonCard = document.getElementById('skeletonCard');

    ingestForm?.addEventListener('submit', async (e) => {
        e.preventDefault();

        const url = topUrlInput ? topUrlInput.value.trim() : '';
        if (!url) {
            showToast('Vui lòng nhập đường dẫn bài viết.', 'warning');
            return;
        }

        if (ingestSubmitBtn) ingestSubmitBtn.disabled = true;
        ingestSpinner?.classList.remove('hidden');
        if (ingestBtnText) ingestBtnText.textContent = 'Đang tóm tắt AI...';
        skeletonCard?.classList.remove('hidden');

        try {
            const response = await fetch(`${CTX}/api/articles/save`, {
                method: 'POST',
                headers: {
                    'Content-Type': 'application/json',
                    'Accept': 'application/json'
                },
                body: JSON.stringify({ url })
            });

            if (!response.ok) {
                const errMsg = await extractErrorMessage(response, 'Không thể lưu bài viết từ đường dẫn này.');
                showToast(errMsg, 'error');

                // Nếu lỗi chặn Facebook hoặc trang chặn bot -> tự mở modal Dán tay điền sẵn URL
                if (/facebook|chặn trích xuất|dán văn bản thủ công/i.test(errMsg)) {
                    openManualModal(url);
                }
                return;
            }

            const savedArticle = await response.json();
            prependArticleToGrid(savedArticle);
            if (topUrlInput) topUrlInput.value = '';
            showToast('Đã lưu bài viết và tóm tắt bằng Gemini AI!', 'success');
        } catch (err) {
            showToast('Lỗi kết nối tới máy chủ. Vui lòng thử lại.', 'error');
        } finally {
            skeletonCard?.classList.add('hidden');
            if (ingestSubmitBtn) ingestSubmitBtn.disabled = false;
            ingestSpinner?.classList.add('hidden');
            if (ingestBtnText) ingestBtnText.textContent = '+ Lưu & Tóm tắt AI';
        }
    });

    // ==================== SAVE ARTICLE: MANUAL PASTE (POST /api/articles/save) ====================

    const manualIngestForm = document.getElementById('manualIngestForm');
    const manualSubmitBtn = document.getElementById('manualSubmitBtn');
    const manualSpinner = document.getElementById('manualSpinner');
    const manualBtnText = document.getElementById('manualBtnText');

    manualIngestForm?.addEventListener('submit', async (e) => {
        e.preventDefault();

        const url = manualUrlInput ? manualUrlInput.value.trim() : '';
        const title = manualTitleInput ? manualTitleInput.value.trim() : '';
        const rawContent = manualContentInput ? manualContentInput.value.trim() : '';

        if (!url || !rawContent) {
            showToast('Vui lòng nhập đầy đủ đường dẫn bài gốc và nội dung bài viết.', 'warning');
            return;
        }

        if (manualSubmitBtn) manualSubmitBtn.disabled = true;
        manualSpinner?.classList.remove('hidden');
        if (manualBtnText) manualBtnText.textContent = 'Đang tóm tắt AI...';
        skeletonCard?.classList.remove('hidden');

        try {
            const response = await fetch(`${CTX}/api/articles/save`, {
                method: 'POST',
                headers: {
                    'Content-Type': 'application/json',
                    'Accept': 'application/json'
                },
                body: JSON.stringify({ url, title, rawContent })
            });

            if (!response.ok) {
                const errMsg = await extractErrorMessage(response, 'Không thể lưu nội dung thủ công.');
                showToast(errMsg, 'error');
                return;
            }

            const savedArticle = await response.json();
            prependArticleToGrid(savedArticle);
            manualIngestForm.reset();
            if (topUrlInput && topUrlInput.value.trim() === url) {
                topUrlInput.value = '';
            }
            closeManualModal();
            showToast('Đã lưu bài dán tay và tóm tắt bằng Gemini AI!', 'success');
        } catch (err) {
            showToast('Lỗi kết nối tới máy chủ. Vui lòng thử lại.', 'error');
        } finally {
            skeletonCard?.classList.add('hidden');
            if (manualSubmitBtn) manualSubmitBtn.disabled = false;
            manualSpinner?.classList.add('hidden');
            if (manualBtnText) manualBtnText.textContent = 'Lưu & Tóm tắt AI';
        }
    });

    // ==================== QUICK ACTIONS ON CARDS (EVENT DELEGATION) ====================

    const articleGrid = document.getElementById('articleGrid');

    articleGrid?.addEventListener('click', async (e) => {
        // 1. Toggle Yêu thích (PATCH /api/articles/{id}/favorite)
        const favBtn = e.target.closest('.favorite-article-btn');
        if (favBtn) {
            const id = favBtn.dataset.favoriteId;
            if (!id) return;

            favBtn.disabled = true;
            try {
                const res = await fetch(`${CTX}/api/articles/${encodeURIComponent(id)}/favorite`, {
                    method: 'PATCH',
                    headers: { 'Accept': 'application/json' }
                });
                if (!res.ok) {
                    showToast(await extractErrorMessage(res, 'Không thể cập nhật yêu thích.'), 'error');
                    return;
                }
                const data = await res.json();
                const isFav = Boolean(data.isFavorite ?? data.favorite);
                favBtn.dataset.isFavorite = String(isFav);
                favBtn.title = isFav ? 'Bỏ yêu thích' : 'Thêm vào yêu thích';
                favBtn.className = `favorite-article-btn p-1.5 rounded-lg transition ${
                    isFav
                        ? 'text-rose-500 bg-rose-50 hover:bg-rose-100'
                        : 'text-slate-400 hover:text-rose-500 hover:bg-rose-50'
                }`;
                const svg = favBtn.querySelector('svg');
                if (svg) svg.setAttribute('fill', isFav ? 'currentColor' : 'none');
                showToast(isFav ? 'Đã thêm vào Yêu thích.' : 'Đã bỏ khỏi Yêu thích.', 'info');
            } catch (_) {
                showToast('Lỗi kết nối khi cập nhật yêu thích.', 'error');
            } finally {
                favBtn.disabled = false;
            }
            return;
        }

        // 2. Đánh dấu đã đọc / chưa đọc (PATCH /api/articles/{id}/status)
        const statusBtn = e.target.closest('.status-article-btn');
        if (statusBtn) {
            const id = statusBtn.dataset.statusId;
            if (!id) return;

            const oldStatus = statusBtn.dataset.currentStatus || 'UNREAD';
            const nextStatus = oldStatus === 'ARCHIVED' ? 'UNREAD' : 'ARCHIVED';

            statusBtn.disabled = true;
            try {
                const res = await fetch(`${CTX}/api/articles/${encodeURIComponent(id)}/status`, {
                    method: 'PATCH',
                    headers: {
                        'Content-Type': 'application/json',
                        'Accept': 'application/json'
                    },
                    body: JSON.stringify({ status: nextStatus })
                });
                if (!res.ok) {
                    showToast(await extractErrorMessage(res, 'Không thể đổi trạng thái bài viết.'), 'error');
                    return;
                }

                statusBtn.dataset.currentStatus = nextStatus;
                statusBtn.title = nextStatus === 'ARCHIVED' ? 'Đánh dấu chưa đọc' : 'Đánh dấu đã đọc';
                statusBtn.className = `status-article-btn p-1.5 rounded-lg transition ${
                    nextStatus === 'ARCHIVED'
                        ? 'text-emerald-600 bg-emerald-50 hover:bg-emerald-100'
                        : 'text-slate-400 hover:text-emerald-600 hover:bg-emerald-50'
                }`;

                const card = statusBtn.closest('.article-card');
                if (card) {
                    card.dataset.status = nextStatus;
                    const badgeEl = card.querySelector('.article-status-badge');
                    if (badgeEl) {
                        const badge = getStatusBadgeMarkup(nextStatus);
                        badgeEl.className = badge.classes;
                        badgeEl.title = badge.title;
                        badgeEl.innerHTML = badge.html;
                    }
                }

                // Cập nhật số đếm sidebar
                const statusCounterMap = {
                    UNREAD: 'statUnreadCount',
                    READING: 'statReadingCount',
                    ARCHIVED: 'statArchivedCount'
                };
                if (statusCounterMap[oldStatus]) adjustCounter(statusCounterMap[oldStatus], -1);
                if (statusCounterMap[nextStatus]) adjustCounter(statusCounterMap[nextStatus], 1);

                showToast(
                    nextStatus === 'ARCHIVED' ? 'Đã đánh dấu bài viết là Đã đọc.' : 'Đã chuyển lại thành Chưa đọc.',
                    'success'
                );
            } catch (_) {
                showToast('Lỗi kết nối khi cập nhật trạng thái.', 'error');
            } finally {
                statusBtn.disabled = false;
            }
            return;
        }

        // 3. Xóa bài viết (DELETE /api/articles/{id})
        const deleteBtn = e.target.closest('.delete-article-btn');
        if (deleteBtn) {
            const id = deleteBtn.dataset.deleteId;
            if (!id) return;

            if (!window.confirm('Bạn có chắc muốn xóa bài viết này khỏi kho lưu trữ?')) {
                return;
            }

            deleteBtn.disabled = true;
            try {
                const res = await fetch(`${CTX}/api/articles/${encodeURIComponent(id)}`, {
                    method: 'DELETE',
                    headers: { 'Accept': 'application/json' }
                });
                if (!res.ok) {
                    showToast(await extractErrorMessage(res, 'Không thể xóa bài viết.'), 'error');
                    deleteBtn.disabled = false;
                    return;
                }

                const card = deleteBtn.closest('.article-card');
                const cardStatus = card?.dataset.status;
                if (card) {
                    card.classList.add('opacity-0', 'scale-95');
                    setTimeout(() => {
                        card.remove();
                        renderEmptyStateIfNeeded();
                    }, 200);
                }

                adjustCounter('visibleTotalCount', -1);
                adjustCounter('statTotalCount', -1);
                if (cardStatus === 'UNREAD') adjustCounter('statUnreadCount', -1);
                if (cardStatus === 'READING') adjustCounter('statReadingCount', -1);
                if (cardStatus === 'ARCHIVED') adjustCounter('statArchivedCount', -1);

                showToast('Đã xóa bài viết.', 'success');
            } catch (_) {
                showToast('Lỗi kết nối khi xóa bài viết.', 'error');
                deleteBtn.disabled = false;
            }
        }
    });

    // ==================== CLEANUP TAB (NGÀY 17) ====================

    const cleanupTabPanel = document.getElementById('cleanupTabPanel');
    if (cleanupTabPanel) {
        const SCAN_TOAST_KEY = 'curatedigest_last_scan_toast';

        // Hiện lại thông báo kết quả quét sau khi reload trang
        try {
            const lastScanMsg = sessionStorage.getItem(SCAN_TOAST_KEY);
            if (lastScanMsg) {
                sessionStorage.removeItem(SCAN_TOAST_KEY);
                showToast(lastScanMsg, 'success');
            }
        } catch (_) {}

        const scanBtn = document.getElementById('scanDeadLinksBtn');
        const scanSpinner = document.getElementById('scanDeadLinksSpinner');
        const scanBtnText = document.getElementById('scanDeadLinksBtnText');

        const selectAllCheckbox = document.getElementById('selectAllCleanupCheckbox');
        const groupSelectCheckboxes = cleanupTabPanel.querySelectorAll('.cleanup-group-select');
        const selectedCountEl = document.getElementById('selectedCleanupCount');
        const deleteBatchBtn = document.getElementById('deleteBatchBtn');
        const deleteBatchBtnText = document.getElementById('deleteBatchBtnText');

        function getAllItemCheckboxes() {
            return Array.from(cleanupTabPanel.querySelectorAll('.cleanup-checkbox'));
        }

        function getSelectedArticleIds() {
            const ids = new Set();
            getAllItemCheckboxes().forEach((cb) => {
                if (cb.checked) {
                    const id = Number(cb.value);
                    if (!Number.isNaN(id)) ids.add(id);
                }
            });
            return Array.from(ids);
        }

        function refreshSelectionUI() {
            const checkboxes = getAllItemCheckboxes();
            const selectedIds = getSelectedArticleIds();

            if (selectedCountEl) {
                selectedCountEl.textContent = String(selectedIds.length);
            }

            if (deleteBatchBtn) {
                deleteBatchBtn.disabled = selectedIds.length === 0;
            }
            if (deleteBatchBtnText) {
                deleteBatchBtnText.textContent = selectedIds.length > 0
                    ? `Xóa hàng loạt (${selectedIds.length})`
                    : 'Xóa hàng loạt';
            }

            if (selectAllCheckbox) {
                selectAllCheckbox.disabled = checkboxes.length === 0;
                selectAllCheckbox.checked = checkboxes.length > 0 && checkboxes.every((cb) => cb.checked);
            }

            // Đồng bộ checkbox "Chọn mục này" của từng nhóm (dead / stale)
            groupSelectCheckboxes.forEach((groupCb) => {
                const group = groupCb.dataset.selectGroup;
                const groupBoxes = checkboxes.filter((cb) => cb.dataset.group === group);
                groupCb.disabled = groupBoxes.length === 0;
                groupCb.checked = groupBoxes.length > 0 && groupBoxes.every((cb) => cb.checked);
            });
        }

        function updateGroupCountsAndEmptyStates() {
            const groups = [
                {
                    group: 'dead',
                    listId: 'deadArticlesList',
                    countId: 'deadArticlesCount',
                    emptyText: 'Không còn link chết nào trong danh sách.'
                },
                {
                    group: 'stale',
                    listId: 'staleArticlesList',
                    countId: 'staleArticlesCount',
                    emptyText: 'Tuyệt vời! Không còn bài viết nào bị bám bụi quá 6 tháng.'
                }
            ];

            groups.forEach(({ group, listId, countId, emptyText }) => {
                const listEl = document.getElementById(listId);
                const countEl = document.getElementById(countId);
                if (!listEl) return;

                const remaining = listEl.querySelectorAll(`.cleanup-item[data-cleanup-group="${group}"]`).length;
                if (countEl) countEl.textContent = String(remaining);

                if (remaining === 0 && !listEl.querySelector('.cleanup-empty')) {
                    const empty = document.createElement('div');
                    empty.className = 'cleanup-empty px-5 py-8 text-center text-sm text-slate-500';
                    empty.textContent = emptyText;
                    listEl.appendChild(empty);
                }
            });
        }

        // 1. Tick chọn từng bài / chọn theo nhóm (đồng bộ nếu bài xuất hiện ở cả 2 danh sách)
        cleanupTabPanel.addEventListener('change', (e) => {
            const itemCb = e.target.closest('.cleanup-checkbox');
            if (itemCb) {
                const id = itemCb.value;
                getAllItemCheckboxes().forEach((cb) => {
                    if (cb.value === id) cb.checked = itemCb.checked;
                });
                refreshSelectionUI();
                return;
            }

            const groupCb = e.target.closest('.cleanup-group-select');
            if (groupCb) {
                const group = groupCb.dataset.selectGroup;
                const checked = groupCb.checked;
                const affectedIds = new Set();
                getAllItemCheckboxes().forEach((cb) => {
                    if (cb.dataset.group === group) {
                        cb.checked = checked;
                        affectedIds.add(cb.value);
                    }
                });
                getAllItemCheckboxes().forEach((cb) => {
                    if (affectedIds.has(cb.value)) cb.checked = checked;
                });
                refreshSelectionUI();
            }
        });

        selectAllCheckbox?.addEventListener('change', () => {
            const checked = selectAllCheckbox.checked;
            getAllItemCheckboxes().forEach((cb) => {
                cb.checked = checked;
            });
            refreshSelectionUI();
        });

        refreshSelectionUI();

        // 2. Quét link chết ngay (POST /api/articles/scan-dead-links)
        scanBtn?.addEventListener('click', async () => {
            scanBtn.disabled = true;
            scanSpinner?.classList.remove('hidden');
            if (scanBtnText) scanBtnText.textContent = 'Đang quét link...';

            try {
                const res = await fetch(`${CTX}/api/articles/scan-dead-links`, {
                    method: 'POST',
                    headers: { 'Accept': 'application/json' }
                });

                if (!res.ok) {
                    showToast(await extractErrorMessage(res, 'Không thể quét link chết lúc này.'), 'error');
                    return;
                }

                const stats = await res.json();
                const total = stats.totalScanned ?? 0;
                const alive = stats.aliveCount ?? 0;
                const dead = stats.deadCount ?? 0;
                const summaryMsg = `Đã quét xong ${total} bài: ${alive} sống, ${dead} link lỗi/chết.`;

                try {
                    sessionStorage.setItem(SCAN_TOAST_KEY, summaryMsg);
                } catch (_) {}

                window.location.href = `${CTX}/?tab=cleanup`;
            } catch (_) {
                showToast('Lỗi kết nối khi quét link chết.', 'error');
            } finally {
                scanBtn.disabled = false;
                scanSpinner?.classList.add('hidden');
                if (scanBtnText) scanBtnText.textContent = 'Quét link chết ngay';
            }
        });

        // 3. Xóa hàng loạt bài đã chọn (DELETE /api/articles/batch)
        deleteBatchBtn?.addEventListener('click', async () => {
            const ids = getSelectedArticleIds();
            if (ids.length === 0) return;

            if (!window.confirm(`Bạn có chắc muốn xóa vĩnh viễn ${ids.length} bài viết đã chọn khỏi kho lưu trữ?`)) {
                return;
            }

            deleteBatchBtn.disabled = true;
            if (deleteBatchBtnText) deleteBatchBtnText.textContent = 'Đang xóa...';

            try {
                const res = await fetch(`${CTX}/api/articles/batch`, {
                    method: 'DELETE',
                    headers: {
                        'Content-Type': 'application/json',
                        'Accept': 'application/json'
                    },
                    body: JSON.stringify(ids)
                });

                if (!res.ok) {
                    showToast(await extractErrorMessage(res, 'Không thể xóa hàng loạt bài viết.'), 'error');
                    refreshSelectionUI();
                    return;
                }

                // Cập nhật số đếm sidebar (mỗi ID chỉ trừ 1 lần dù hiện ở cả 2 danh sách)
                ids.forEach((id) => {
                    const rows = cleanupTabPanel.querySelectorAll(`.cleanup-item[data-cleanup-article-id="${id}"]`);
                    const status = rows[0]?.dataset.status;
                    adjustCounter('statTotalCount', -1);
                    if (status === 'UNREAD') adjustCounter('statUnreadCount', -1);
                    if (status === 'READING') adjustCounter('statReadingCount', -1);
                    if (status === 'ARCHIVED') adjustCounter('statArchivedCount', -1);

                    rows.forEach((row) => row.remove());
                });

                updateGroupCountsAndEmptyStates();
                refreshSelectionUI();
                showToast(`Đã xóa thành công ${ids.length} bài viết.`, 'success');
            } catch (_) {
                showToast('Lỗi kết nối khi xóa hàng loạt bài viết.', 'error');
                refreshSelectionUI();
            }
        });
    }

    // ==================== READER MODE & ON-DEMAND AI ASSISTANT ====================

    const readerPage = document.getElementById('readerPage');
    if (readerPage) {
        const STORAGE_THEME_KEY = 'curatedigest_reader_theme';
        const STORAGE_FONT_KEY = 'curatedigest_reader_font_size';

        // 1. Điều chỉnh cỡ chữ (14px -> 26px, mặc định 18px)
        const articleBody = document.getElementById('readerArticleBody');
        const fontSizeLabel = document.getElementById('fontSizeLabel');
        const fontDecreaseBtn = document.getElementById('fontDecreaseBtn');
        const fontResetBtn = document.getElementById('fontResetBtn');
        const fontIncreaseBtn = document.getElementById('fontIncreaseBtn');

        const MIN_FONT = 14;
        const MAX_FONT = 26;
        const DEFAULT_FONT = 18;
        let currentFontSize = parseInt(readStorage(STORAGE_FONT_KEY, DEFAULT_FONT), 10);
        if (Number.isNaN(currentFontSize) || currentFontSize < MIN_FONT || currentFontSize > MAX_FONT) {
            currentFontSize = DEFAULT_FONT;
        }

        function applyFontSize(size) {
            currentFontSize = Math.min(MAX_FONT, Math.max(MIN_FONT, size));
            if (articleBody) articleBody.style.fontSize = `${currentFontSize}px`;
            if (fontSizeLabel) fontSizeLabel.textContent = `${currentFontSize}px`;
            writeStorage(STORAGE_FONT_KEY, currentFontSize);
        }

        applyFontSize(currentFontSize);
        fontDecreaseBtn?.addEventListener('click', () => applyFontSize(currentFontSize - 2));
        fontIncreaseBtn?.addEventListener('click', () => applyFontSize(currentFontSize + 2));
        fontResetBtn?.addEventListener('click', () => applyFontSize(DEFAULT_FONT));

        // 2. Đổi chế độ nền Sáng / Sepia / Tối
        const themeButtons = document.querySelectorAll('.reader-theme-btn');

        function applyTheme(theme) {
            const validTheme = (theme === 'sepia' || theme === 'dark') ? theme : 'light';
            readerPage.setAttribute('data-reader-theme', validTheme);
            themeButtons.forEach((btn) => {
                btn.classList.toggle('is-active', btn.dataset.themeChoice === validTheme);
            });
            writeStorage(STORAGE_THEME_KEY, validTheme);
        }

        applyTheme(readStorage(STORAGE_THEME_KEY, 'light'));
        themeButtons.forEach((btn) => {
            btn.addEventListener('click', () => applyTheme(btn.dataset.themeChoice));
        });

        // 3. Thanh tiến độ đọc (Reading Progress Bar)
        const progressBar = document.getElementById('readingProgressBar');
        function updateReadingProgress() {
            if (!progressBar) return;
            const docHeight = document.documentElement.scrollHeight - window.innerHeight;
            if (docHeight <= 0) {
                progressBar.style.width = '100%';
                return;
            }
            const pct = Math.min(100, Math.max(0, (window.scrollY / docHeight) * 100));
            progressBar.style.width = `${pct.toFixed(1)}%`;
        }
        window.addEventListener('scroll', updateReadingProgress, { passive: true });
        window.addEventListener('resize', updateReadingProgress, { passive: true });
        updateReadingProgress();

        // 4. Nút Yêu thích nhanh trong Reader Mode
        const readerFavBtn = document.getElementById('readerFavoriteBtn');
        readerFavBtn?.addEventListener('click', async () => {
            const id = readerFavBtn.dataset.articleId;
            if (!id) return;

            readerFavBtn.disabled = true;
            try {
                const res = await fetch(`${CTX}/api/articles/${encodeURIComponent(id)}/favorite`, {
                    method: 'PATCH',
                    headers: { 'Accept': 'application/json' }
                });
                if (!res.ok) {
                    showToast(await extractErrorMessage(res, 'Không thể cập nhật yêu thích.'), 'error');
                    return;
                }
                const data = await res.json();
                const isFav = Boolean(data.isFavorite ?? data.favorite);
                readerFavBtn.dataset.isFavorite = String(isFav);
                readerFavBtn.title = isFav ? 'Bỏ yêu thích' : 'Thêm vào yêu thích';
                readerFavBtn.classList.toggle('text-rose-500', isFav);
                readerFavBtn.classList.toggle('border-rose-300', isFav);
                const svg = readerFavBtn.querySelector('svg');
                if (svg) svg.setAttribute('fill', isFav ? 'currentColor' : 'none');
                showToast(isFav ? 'Đã thêm vào Yêu thích.' : 'Đã bỏ khỏi Yêu thích.', 'success');
            } catch (_) {
                showToast('Lỗi kết nối khi cập nhật yêu thích.', 'error');
            } finally {
                readerFavBtn.disabled = false;
            }
        });

        // 5. Nút Đánh dấu đã đọc nhanh (ARCHIVED <-> READING)
        const readerArchiveBtn = document.getElementById('readerArchiveBtn');
        const readerArchiveBtnText = document.getElementById('readerArchiveBtnText');
        readerArchiveBtn?.addEventListener('click', async () => {
            const id = readerArchiveBtn.dataset.articleId;
            if (!id) return;

            const currentStatus = readerArchiveBtn.dataset.currentStatus || 'READING';
            const nextStatus = currentStatus === 'ARCHIVED' ? 'READING' : 'ARCHIVED';

            readerArchiveBtn.disabled = true;
            try {
                const res = await fetch(`${CTX}/api/articles/${encodeURIComponent(id)}/status`, {
                    method: 'PATCH',
                    headers: {
                        'Content-Type': 'application/json',
                        'Accept': 'application/json'
                    },
                    body: JSON.stringify({ status: nextStatus })
                });
                if (!res.ok) {
                    showToast(await extractErrorMessage(res, 'Không thể cập nhật trạng thái bài viết.'), 'error');
                    return;
                }

                const isArchived = nextStatus === 'ARCHIVED';
                readerArchiveBtn.dataset.currentStatus = nextStatus;
                readerArchiveBtn.classList.toggle('text-emerald-600', isArchived);
                readerArchiveBtn.classList.toggle('border-emerald-400', isArchived);
                if (readerArchiveBtnText) {
                    readerArchiveBtnText.textContent = isArchived ? 'Đã đọc' : 'Đánh dấu đã đọc';
                }
                showToast(
                    isArchived ? 'Đã đánh dấu hoàn thành bài viết.' : 'Đã chuyển lại sang Đang đọc.',
                    'success'
                );
            } catch (_) {
                showToast('Lỗi kết nối khi cập nhật trạng thái.', 'error');
            } finally {
                readerArchiveBtn.disabled = false;
            }
        });

        // 6. Trợ lý đọc sâu On-demand (POST /api/articles/{id}/ai-assist + cache localStorage)
        const aiBox = document.getElementById('aiDeepReadBox');
        if (aiBox) {
            const articleId = aiBox.dataset.articleId;
            const modeButtons = aiBox.querySelectorAll('.ai-mode-btn');
            const loadingEl = document.getElementById('aiDeepReadLoading');
            const resultEl = document.getElementById('aiDeepReadResult');
            const actionsEl = document.getElementById('aiDeepReadActions');
            const regenBtn = document.getElementById('aiDeepReadRegenBtn');
            const closeBtn = document.getElementById('aiDeepReadCloseBtn');

            let activeMode = null;

            function getCacheKey(mode) {
                return `curatedigest_ai_assist_${articleId}_${mode}`;
            }

            // Render Markdown cơ bản an toàn (escapeHtml trước khi chuyển thẻ)
            function formatAiMarkdown(rawText) {
                const escaped = escapeHtml(rawText || '');
                const lines = escaped.split(/\r?\n/);
                const htmlParts = [];
                let listType = null; // 'ul' | 'ol' | null

                function closeListIfOpen() {
                    if (listType) {
                        htmlParts.push(`</${listType}>`);
                        listType = null;
                    }
                }

                function applyInlineFormatting(text) {
                    return text
                        .replace(/\*\*(.+?)\*\*/g, '<strong class="font-semibold">$1</strong>')
                        .replace(/\*([^*\n]+)\*/g, '<em class="italic">$1</em>')
                        .replace(/`([^`]+)`/g, '<code class="px-1.5 py-0.5 rounded bg-blue-600/10 text-xs font-mono">$1</code>');
                }

                for (const rawLine of lines) {
                    const line = rawLine.trim();
                    if (!line) {
                        closeListIfOpen();
                        continue;
                    }

                    if (/^#{1,3}\s+/.test(line)) {
                        closeListIfOpen();
                        htmlParts.push(`<h3 class="font-bold text-base pt-1">${applyInlineFormatting(line.replace(/^#{1,3}\s+/, ''))}</h3>`);
                    } else if (/^[-•*]\s+/.test(line)) {
                        if (listType !== 'ul') {
                            closeListIfOpen();
                            htmlParts.push('<ul class="list-disc pl-5 space-y-1.5">');
                            listType = 'ul';
                        }
                        htmlParts.push(`<li>${applyInlineFormatting(line.replace(/^[-•*]\s+/, ''))}</li>`);
                    } else if (/^\d+\.\s+/.test(line)) {
                        if (listType !== 'ol') {
                            closeListIfOpen();
                            htmlParts.push('<ol class="list-decimal pl-5 space-y-1.5">');
                            listType = 'ol';
                        }
                        htmlParts.push(`<li>${applyInlineFormatting(line.replace(/^\d+\.\s+/, ''))}</li>`);
                    } else {
                        closeListIfOpen();
                        htmlParts.push(`<p>${applyInlineFormatting(line)}</p>`);
                    }
                }

                closeListIfOpen();
                return htmlParts.join('');
            }

            function setActiveModeButton(mode) {
                modeButtons.forEach((btn) => {
                    btn.classList.toggle('is-active', btn.dataset.aiMode === mode);
                });
            }

            function showResult(content) {
                if (resultEl) {
                    resultEl.innerHTML = formatAiMarkdown(content);
                    resultEl.classList.remove('hidden');
                }
                actionsEl?.classList.remove('hidden');
                actionsEl?.classList.add('flex');
            }

            function resetSelectionIfEmpty() {
                if (resultEl?.classList.contains('hidden')) {
                    activeMode = null;
                    setActiveModeButton(null);
                    actionsEl?.classList.add('hidden');
                    actionsEl?.classList.remove('flex');
                }
            }

            async function runDeepRead(mode, forceRefresh = false) {
                if (!articleId || !mode) return;
                activeMode = mode;
                setActiveModeButton(mode);

                // Đọc từ cache localStorage trước để chuyển tab tức thì và tiết kiệm quota Gemini
                if (!forceRefresh) {
                    const cached = readStorage(getCacheKey(mode), '');
                    if (cached) {
                        loadingEl?.classList.add('hidden');
                        loadingEl?.classList.remove('flex');
                        showResult(cached);
                        return;
                    }
                }

                modeButtons.forEach((b) => (b.disabled = true));
                if (regenBtn) regenBtn.disabled = true;
                resultEl?.classList.add('hidden');
                loadingEl?.classList.remove('hidden');
                loadingEl?.classList.add('flex');

                try {
                    const res = await fetch(`${CTX}/api/articles/${encodeURIComponent(articleId)}/ai-assist`, {
                        method: 'POST',
                        headers: {
                            'Content-Type': 'application/json',
                            'Accept': 'application/json'
                        },
                        body: JSON.stringify({ mode })
                    });

                    if (!res.ok) {
                        showToast(await extractErrorMessage(res, 'Không thể gọi Trợ lý đọc sâu AI lúc này.'), 'error');
                        resetSelectionIfEmpty();
                        return;
                    }

                    const data = await res.json();
                    const content = data.content || '';
                    writeStorage(getCacheKey(mode), content);
                    showResult(content);
                } catch (_) {
                    showToast('Lỗi kết nối khi gọi Trợ lý đọc sâu AI.', 'error');
                    resetSelectionIfEmpty();
                } finally {
                    loadingEl?.classList.add('hidden');
                    loadingEl?.classList.remove('flex');
                    modeButtons.forEach((b) => (b.disabled = false));
                    if (regenBtn) regenBtn.disabled = false;
                }
            }

            modeButtons.forEach((btn) => {
                btn.addEventListener('click', () => runDeepRead(btn.dataset.aiMode, false));
            });

            regenBtn?.addEventListener('click', () => {
                if (activeMode) runDeepRead(activeMode, true);
            });

            closeBtn?.addEventListener('click', () => {
                activeMode = null;
                setActiveModeButton(null);
                resultEl?.classList.add('hidden');
                actionsEl?.classList.add('hidden');
                actionsEl?.classList.remove('flex');
            });
        }
    }

    // ==================== DIGEST MANAGEMENT & PUBLIC SHARE (NGÀY 20) ====================

    // 1. Copy link chia sẻ /p/{slug} (hoạt động ở cả trang quản lý và trang tạp chí công khai)
    async function copyTextToClipboard(text) {
        if (navigator.clipboard && window.isSecureContext) {
            await navigator.clipboard.writeText(text);
            return;
        }
        // Fallback cho môi trường HTTP không phải localhost
        const textarea = document.createElement('textarea');
        textarea.value = text;
        textarea.style.position = 'fixed';
        textarea.style.opacity = '0';
        document.body.appendChild(textarea);
        textarea.focus();
        textarea.select();
        const ok = document.execCommand('copy');
        textarea.remove();
        if (!ok) {
            throw new Error('Copy command failed');
        }
    }

    document.addEventListener('click', async (e) => {
        const copyBtn = e.target.closest('.copy-digest-link-btn');
        if (!copyBtn) return;

        const slug = copyBtn.dataset.copySlug;
        if (!slug) return;

        const shareUrl = `${window.location.origin}${CTX}/p/${encodeURIComponent(slug)}`;
        try {
            await copyTextToClipboard(shareUrl);
            const labelEl = copyBtn.querySelector('.copy-btn-label');
            const originalText = labelEl ? labelEl.textContent : '';
            if (labelEl) {
                labelEl.textContent = 'Đã copy link!';
                setTimeout(() => {
                    labelEl.textContent = originalText || 'Copy link chia sẻ';
                }, 1800);
            }
            showToast(`Đã sao chép link chia sẻ: ${shareUrl}`, 'success');
        } catch (_) {
            showToast('Không thể sao chép tự động. Hãy mở tạp chí và copy từ thanh địa chỉ.', 'error');
        }
    });

    // 2. Trang Quản lý Bản tin (/digests): Tạo tùy chọn, Tạo nhanh 5 bài chưa đọc, Xóa bản tin
    const digestManagePage = document.getElementById('digestManagePage');
    if (digestManagePage) {
        const DIGEST_TOAST_KEY = 'curatedigest_last_digest_toast';

        try {
            const pendingMsg = sessionStorage.getItem(DIGEST_TOAST_KEY);
            if (pendingMsg) {
                sessionStorage.removeItem(DIGEST_TOAST_KEY);
                showToast(pendingMsg, 'success');
            }
        } catch (_) {}

        const createForm = document.getElementById('createDigestForm');
        const titleInput = document.getElementById('digestTitleInput');
        const selectedCountEl = document.getElementById('selectedDigestArticleCount');
        const createSubmitBtn = document.getElementById('createDigestSubmitBtn');
        const createSpinner = document.getElementById('createDigestSpinner');
        const createBtnText = document.getElementById('createDigestBtnText');

        const quick5Btn = document.getElementById('quickDigest5Btn');
        const quickSpinner = document.getElementById('quickDigestSpinner');
        const quickBtnText = document.getElementById('quickDigestBtnText');

        const selectTop5Btn = document.getElementById('selectTop5UnreadBtn');
        const clearSelectionBtn = document.getElementById('clearDigestSelectionBtn');
        const digestListContainer = document.getElementById('digestListContainer');

        function getDigestCheckboxes() {
            return Array.from(digestManagePage.querySelectorAll('.digest-article-checkbox'));
        }

        function getSelectedDigestArticleIds() {
            return getDigestCheckboxes()
                .filter((cb) => cb.checked)
                .map((cb) => Number(cb.value))
                .filter((id) => !Number.isNaN(id));
        }

        function syncDigestSelectionUI() {
            const selectedIds = getSelectedDigestArticleIds();
            if (selectedCountEl) selectedCountEl.textContent = String(selectedIds.length);
            if (createSubmitBtn) createSubmitBtn.disabled = selectedIds.length === 0;
        }

        digestManagePage.addEventListener('change', (e) => {
            if (e.target.closest('.digest-article-checkbox')) {
                syncDigestSelectionUI();
            }
        });

        selectTop5Btn?.addEventListener('click', () => {
            const boxes = getDigestCheckboxes();
            boxes.forEach((cb, idx) => {
                cb.checked = idx < 5;
            });
            syncDigestSelectionUI();
        });

        clearSelectionBtn?.addEventListener('click', () => {
            getDigestCheckboxes().forEach((cb) => {
                cb.checked = false;
            });
            syncDigestSelectionUI();
        });

        syncDigestSelectionUI();

        async function submitCreateDigest(title, articleIds, isQuickMode) {
            if (!Array.isArray(articleIds) || articleIds.length === 0) {
                showToast('Vui lòng chọn ít nhất 1 bài viết chưa đọc để tạo bản tin.', 'warning');
                return;
            }

            if (createSubmitBtn) createSubmitBtn.disabled = true;
            if (quick5Btn) quick5Btn.disabled = true;

            if (isQuickMode) {
                quickSpinner?.classList.remove('hidden');
                if (quickBtnText) quickBtnText.textContent = 'Đang tạo bản tin...';
            } else {
                createSpinner?.classList.remove('hidden');
                if (createBtnText) createBtnText.textContent = 'Đang xuất bản...';
            }

            try {
                const res = await fetch(`${CTX}/api/digests/create`, {
                    method: 'POST',
                    headers: {
                        'Content-Type': 'application/json',
                        'Accept': 'application/json'
                    },
                    body: JSON.stringify({
                        title: (title || '').trim(),
                        articleIds
                    })
                });

                if (!res.ok) {
                    showToast(await extractErrorMessage(res, 'Không thể tạo bản tin lúc này.'), 'error');
                    return;
                }

                const created = await res.json();
                const msg = created && created.title
                    ? `Đã xuất bản bản tin "${created.title}" thành công!`
                    : 'Đã xuất bản bản tin tuần thành công!';

                try {
                    sessionStorage.setItem(DIGEST_TOAST_KEY, msg);
                } catch (_) {}

                window.location.href = `${CTX}/digests`;
            } catch (_) {
                showToast('Lỗi kết nối tới máy chủ khi tạo bản tin.', 'error');
            } finally {
                quickSpinner?.classList.add('hidden');
                createSpinner?.classList.add('hidden');
                if (quickBtnText) quickBtnText.textContent = 'Tạo nhanh 5 bài chưa đọc';
                if (createBtnText) createBtnText.textContent = 'Xuất bản bản tin';
                if (quick5Btn) quick5Btn.disabled = getDigestCheckboxes().length === 0;
                syncDigestSelectionUI();
            }
        }

        // Tạo bản tin từ danh sách bài đã tick chọn
        createForm?.addEventListener('submit', async (e) => {
            e.preventDefault();
            const title = titleInput ? titleInput.value.trim() : '';
            const articleIds = getSelectedDigestArticleIds();
            await submitCreateDigest(title, articleIds, false);
        });

        // Nút "Tạo nhanh 5 bài chưa đọc"
        quick5Btn?.addEventListener('click', async () => {
            const top5Ids = getDigestCheckboxes()
                .slice(0, 5)
                .map((cb) => Number(cb.value))
                .filter((id) => !Number.isNaN(id));

            if (top5Ids.length === 0) {
                showToast('Không có bài viết chưa đọc nào để tạo nhanh bản tin.', 'warning');
                return;
            }

            const title = titleInput ? titleInput.value.trim() : '';
            await submitCreateDigest(title, top5Ids, true);
        });

        // 3. Xóa bản tin (DELETE /api/digests/{id})
        digestListContainer?.addEventListener('click', async (e) => {
            const deleteBtn = e.target.closest('.delete-digest-btn');
            if (!deleteBtn) return;

            const id = deleteBtn.dataset.deleteDigestId;
            if (!id) return;

            if (!window.confirm('Bạn có chắc muốn xóa bản tin này? Link chia sẻ công khai sẽ không còn truy cập được.')) {
                return;
            }

            deleteBtn.disabled = true;
            try {
                const res = await fetch(`${CTX}/api/digests/${encodeURIComponent(id)}`, {
                    method: 'DELETE',
                    headers: { 'Accept': 'application/json' }
                });

                if (!res.ok) {
                    showToast(await extractErrorMessage(res, 'Không thể xóa bản tin.'), 'error');
                    deleteBtn.disabled = false;
                    return;
                }

                const card = deleteBtn.closest('.digest-card');
                if (card) {
                    card.classList.add('opacity-0', 'scale-95');
                    setTimeout(() => {
                        card.remove();
                        if (digestListContainer.querySelectorAll('.digest-card').length === 0) {
                            digestListContainer.innerHTML = `
                                <div id="digestEmptyState"
                                     class="bg-white rounded-2xl border border-dashed border-slate-300 p-10 text-center">
                                    <h3 class="text-base font-semibold text-slate-900">Chưa có bản tin nào được xuất bản</h3>
                                    <p class="mt-1 text-sm text-slate-500 max-w-md mx-auto">
                                        Bấm <strong>Tạo nhanh 5 bài chưa đọc</strong> hoặc chọn bài ở cột bên trái để tạo số tạp chí mới.
                                    </p>
                                </div>
                            `;
                        }
                    }, 200);
                }

                adjustCounter('digestTotalCount', -1);
                showToast('Đã xóa bản tin.', 'success');
            } catch (_) {
                showToast('Lỗi kết nối khi xóa bản tin.', 'error');
                deleteBtn.disabled = false;
            }
        });
    }
    // ==================== FLOATING CHATBOT WIDGET (NGÀY 24) ====================

    const chatWidget = document.getElementById('chatbotWidget');
    const chatToggleBtn = document.getElementById('chatbotToggleBtn');
    const chatCloseBtn = document.getElementById('chatbotCloseBtn');
    const chatPanel = document.getElementById('chatbotPanel');
    const chatMessagesEl = document.getElementById('chatMessages');
    const chatLoadMoreBtn = document.getElementById('chatLoadMoreBtn');
    const chatEmptyHint = document.getElementById('chatEmptyHint');
    const chatTyping = document.getElementById('chatTypingIndicator');
    const chatForm = document.getElementById('chatForm');
    const chatInput = document.getElementById('chatInput');
    const chatSendBtn = document.getElementById('chatSendBtn');

    if (chatPanel && chatMessagesEl) {
        const rawArticleId = chatWidget?.dataset.articleId?.trim() || '';
        const chatArticleId = rawArticleId ? Number(rawArticleId) : null;
        let chatPage = 0;
        let chatHasLoadedInitial = false;
        let chatLoadingHistory = false;

        function formatChatTextWithLinks(text) {
            const escaped = escapeHtml(text || '');
            // Chuyển /read/{id} thành link bấm mở bài viết trực tiếp
            const withLinks = escaped.replace(/(\/read\/\d+)/g, (match) => {
                return `<a href="${CTX}${match}" class="underline font-semibold text-blue-600 hover:text-blue-800">${match}</a>`;
            });
            return withLinks.replace(/\n/g, '<br>');
        }

        function createChatBubble(role, content) {
            const isUser = String(role).toUpperCase() === 'USER';
            const wrapper = document.createElement('div');
            wrapper.className = `flex ${isUser ? 'justify-end' : 'justify-start'}`;

            const bubble = document.createElement('div');
            bubble.className = isUser
                ? 'max-w-[85%] px-3.5 py-2 rounded-2xl rounded-br-sm bg-blue-600 text-white text-sm leading-relaxed break-words'
                : 'max-w-[88%] px-3.5 py-2 rounded-2xl rounded-bl-sm bg-white border border-slate-200 text-slate-800 text-sm leading-relaxed shadow-sm break-words';

            if (isUser) {
                bubble.innerHTML = escapeHtml(content).replace(/\n/g, '<br>');
            } else {
                bubble.innerHTML = formatChatTextWithLinks(content);
            }

            wrapper.appendChild(bubble);
            return wrapper;
        }

        async function loadChatHistory(pageToLoad, prepend) {
            if (chatLoadingHistory) return;
            chatLoadingHistory = true;
            if (chatLoadMoreBtn) chatLoadMoreBtn.disabled = true;

            try {
                const params = new URLSearchParams({ page: String(pageToLoad) });
                if (chatArticleId !== null && !Number.isNaN(chatArticleId)) {
                    params.set('articleId', String(chatArticleId));
                }

                const res = await fetch(`${CTX}/api/chat/history?${params.toString()}`, {
                    headers: { 'Accept': 'application/json' }
                });
                if (!res.ok) return;

                const data = await res.json();
                const messages = Array.isArray(data.messages) ? data.messages : [];
                const hasNext = Boolean(data.hasNext);

                if (messages.length > 0 && chatEmptyHint) {
                    chatEmptyHint.classList.add('hidden');
                }

                const prevScrollHeight = chatMessagesEl.scrollHeight;
                if (prepend && chatLoadMoreBtn) {
                    const frag = document.createDocumentFragment();
                    messages.forEach(m => frag.appendChild(createChatBubble(m.role, m.content)));
                    chatLoadMoreBtn.insertAdjacentElement('afterend', document.createElement('div'));
                    const anchor = chatLoadMoreBtn.nextElementSibling;
                    anchor.replaceWith(frag);
                    chatMessagesEl.scrollTop = chatMessagesEl.scrollHeight - prevScrollHeight;
                } else {
                    messages.forEach(m => chatMessagesEl.appendChild(createChatBubble(m.role, m.content)));
                    chatMessagesEl.scrollTop = chatMessagesEl.scrollHeight;
                }

                chatPage = pageToLoad;
                if (chatLoadMoreBtn) {
                    chatLoadMoreBtn.classList.toggle('hidden', !hasNext);
                }
                chatHasLoadedInitial = true;
            } catch (_) {
                // Bỏ qua lỗi mạng khi tải lịch sử
            } finally {
                chatLoadingHistory = false;
                if (chatLoadMoreBtn) chatLoadMoreBtn.disabled = false;
            }
        }

        function toggleChat(forceOpen) {
            const shouldOpen = typeof forceOpen === 'boolean'
                ? forceOpen
                : chatPanel.classList.contains('hidden');
            chatPanel.classList.toggle('hidden', !shouldOpen);
            chatPanel.classList.toggle('flex', shouldOpen);
            if (shouldOpen) {
                if (!chatHasLoadedInitial) {
                    loadChatHistory(0, false);
                }
                chatInput?.focus();
            }
        }

        chatToggleBtn?.addEventListener('click', () => toggleChat());
        chatCloseBtn?.addEventListener('click', () => toggleChat(false));
        chatLoadMoreBtn?.addEventListener('click', () => loadChatHistory(chatPage + 1, true));

        chatForm?.addEventListener('submit', async (e) => {
            e.preventDefault();
            const question = chatInput ? chatInput.value.trim() : '';
            if (!question) return;

            if (chatEmptyHint) chatEmptyHint.classList.add('hidden');
            chatMessagesEl.appendChild(createChatBubble('USER', question));
            chatMessagesEl.scrollTop = chatMessagesEl.scrollHeight;
            if (chatInput) chatInput.value = '';
            if (chatSendBtn) chatSendBtn.disabled = true;
            chatTyping?.classList.remove('hidden');

            try {
                const payload = { question };
                if (chatArticleId !== null && !Number.isNaN(chatArticleId)) {
                    payload.articleId = chatArticleId;
                }

                const res = await fetch(`${CTX}/api/chat/ask`, {
                    method: 'POST',
                    headers: {
                        'Content-Type': 'application/json',
                        'Accept': 'application/json'
                    },
                    body: JSON.stringify(payload)
                });

                if (!res.ok) {
                    const errMsg = await extractErrorMessage(res, 'Không thể gửi câu hỏi lúc này.');
                    chatMessagesEl.appendChild(createChatBubble('ASSISTANT', errMsg));
                    return;
                }

                const data = await res.json();
                chatMessagesEl.appendChild(createChatBubble('ASSISTANT', data.answer || 'Không có phản hồi.'));
            } catch (_) {
                chatMessagesEl.appendChild(createChatBubble('ASSISTANT', 'Lỗi kết nối tới máy chủ. Vui lòng thử lại.'));
            } finally {
                chatTyping?.classList.add('hidden');
                if (chatSendBtn) chatSendBtn.disabled = false;
                chatMessagesEl.scrollTop = chatMessagesEl.scrollHeight;
                chatInput?.focus();
            }
        });
    }
})();