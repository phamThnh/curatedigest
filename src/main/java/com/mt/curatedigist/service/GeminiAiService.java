package com.mt.curatedigist.service;

import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.mt.curatedigist.dto.AiEnrichmentResult;
import com.mt.curatedigist.dto.GeminiRequest;
import com.mt.curatedigist.dto.GeminiResponse;
import com.mt.curatedigist.exception.AiServiceException;
import com.mt.curatedigist.util.PromptTemplates;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Service;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientResponseException;

import java.util.List;

@Service
public class GeminiAiService {
    private static final Logger log = LoggerFactory.getLogger(GeminiAiService.class);

    private final RestClient geminiRestClient;
    private final ObjectMapper objectMapper;

    public GeminiAiService(RestClient geminiRestClient, ObjectMapper objectMapper) {
        this.geminiRestClient = geminiRestClient;
        this.objectMapper = objectMapper;
    }

    public AiEnrichmentResult enrichArticle(String title, String cleanContent) {
        String safeTitle = title != null ? title.trim() : "";
        String safeContent = cleanContent != null ? cleanContent.trim() : "";

        if (safeContent.isEmpty() && safeTitle.isEmpty()) {
            throw new AiServiceException("Không có nội dung nào gửi cho AI");
        }

        String prompt = PromptTemplates.buildEnrichmentPrompt(safeTitle, safeContent);
        String rawResponse = callGemini(prompt);
        String cleanResponse = stripMarkdownCodeFence(rawResponse);

        try {
            AiEnrichmentResult result = objectMapper.readValue(cleanResponse, AiEnrichmentResult.class);
            if (result == null) {
                throw new AiServiceException("Phản hồi JSON từ Gemini AI bị rỗng.");
            }
            List<String> summary = result.getSummary() != null ? result.getSummary() : List.of();
            List<String> tags = result.getTag() != null ? result.getTag() : List.of();
            String category = (result.getCategory() != null && !result.getCategory().isBlank())
                    ? result.getCategory().trim()
                    : "Chưa phân loại";

            return new AiEnrichmentResult(summary, tags, category);
        } catch (JsonProcessingException e) {
            log.error("Không thể parse JSON từ Gemini. Nội dung trả về:\n{}", cleanResponse, e);
            throw new AiServiceException("Không thể phân tích dữ liệu JSON trả về từ Gemini AI.");
        }
    }

    //Gọi callGemini() với PromptTemplates.buildDeepReadPrompt() để phân tích bài viết
    // theo chế độ người dùng chọn trên Reader Mode.
    public String assistDeepReading(String title, String cleanContent, String mode) {
        String safeTitle = title != null ? title.trim() : "";
        String safeContent = cleanContent != null ? cleanContent.trim() : "";
        String prompt = PromptTemplates.buildDeepReadPrompt(safeTitle,safeContent,mode);

        String rawResponse = callGemini(prompt);
        String cleanResponse = stripMarkdownCodeFence(rawResponse);

        return cleanResponse;
    }

    public String generateDigestIntro(List<String> articleTitles) {
        if (articleTitles == null || articleTitles.isEmpty()) return "";
        String prompt = PromptTemplates.buildDigestIntroPrompt(articleTitles);
        return callGemini(prompt);
    }

    public String askChatbot(String prompt) {
        if (prompt == null || prompt.isBlank()) {
            throw new AiServiceException("Nội dung câu hỏi không được để trống.");
        }
        return callGemini(prompt);
    }

    private String callGemini(String prompt) {
        try {
            GeminiRequest request = GeminiRequest.fromText(prompt);
            GeminiResponse response = geminiRestClient.post()
                    .body(request)
                    .retrieve()
                    .body(GeminiResponse.class);

            if (response == null) {
                throw new AiServiceException("Gemini API không trả về dữ liệu.");
            }

            String text = response.extractFirstText();
            if (text == null || text.isBlank()) {
                throw new AiServiceException("Gemini trả về nội dung rỗng");
            }
            return text;
        } catch (AiServiceException e) {
            throw e;
        } catch (RestClientResponseException e) {
            log.error("Gemini API trả lỗi HTTP {} - Body: {}", e.getStatusCode().value(), e.getResponseBodyAsString());
            throw new AiServiceException(
                    "Gemini AI trả về lỗi (" + e.getStatusCode().value() + "). Vui lòng kiểm tra API key hoặc hạn mức."
            );
        } catch (Exception e) {
            log.error("Lỗi kết nối khi gọi Gemini API", e);
            throw new AiServiceException("Không thể kết nối đến Gemini AI");
        }
    }

    private String stripMarkdownCodeFence(String text) {
        if (text == null) return "";
        String cleaned = text.trim();

        if (cleaned.startsWith("```")) {
            cleaned = cleaned.replaceFirst("^```[A-Za-z]*\\s*", "");
            cleaned = cleaned.replaceFirst("\\s*```$", "");
            cleaned = cleaned.trim();
        }
        return cleaned;
    }
}