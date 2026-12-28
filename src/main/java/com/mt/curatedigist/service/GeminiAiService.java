package com.mt.curatedigist.service;

import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.mt.curatedigist.dto.AiEnrichmentResult;
import com.mt.curatedigist.dto.GeminiRequest;
import com.mt.curatedigist.dto.GeminiResponse;
import com.mt.curatedigist.exception.AiServiceException;
import com.mt.curatedigist.util.PromptTemplates;
import org.springframework.stereotype.Service;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientResponseException;

import java.util.List;

@Service
public class GeminiAiService {
    private final RestClient geminiRestClient;
    private final ObjectMapper objectMapper;

    public GeminiAiService(RestClient geminiRestClient, ObjectMapper objectMapper) {
        this.geminiRestClient = geminiRestClient;
        this.objectMapper = objectMapper;
    }
    public AiEnrichmentResult enrichArticle(String title, String cleanContent) {
        String safeTitle = title != null ? title.trim() : "";
        String safeContent = cleanContent != null ? cleanContent.trim() : "";

        if(safeContent.isEmpty() && safeTitle.isEmpty()) throw new AiServiceException("Không có nội dung nào gửi cho AI");
        //thực hiện prompt AI
        String prompt = PromptTemplates.buildEnrichmentPrompt(title,cleanContent);
        String rawResponse = callGemini(prompt);
        String cleanResponse = stripMarkdownCodeFence(rawResponse);

        //chuyển đổi dữ liệu AI trả về thành json
        try {
            AiEnrichmentResult result = objectMapper.readValue(cleanResponse, AiEnrichmentResult.class);
            if (result == null) throw new AiServiceException("Phản hồi JSON từ Gemini AI bị rỗng.");
            List<String> summary = result.getSummary() != null ? result.getSummary() : List.of();
            List<String> tags = result.getTag() != null ? result.getTag() : List.of();
            String category = (result.getCategory() != null && !result.getCategory().isBlank()) ? result.getCategory().trim() : "Chưa phân loại";

            return  new AiEnrichmentResult(summary,tags,category);

        } catch (JsonProcessingException e) {
            throw new AiServiceException("Không thể phân tích dữ liệu JSON trả về từ Gemini AI.");
        }
    }
    //sinh lời mở đầu cho bản tin cuối tuần
    public String generateDigestIntro(List<String> articleTitles) {
        if(articleTitles == null) return "";
        String prompt = PromptTemplates.buildDigestIntroPrompt(articleTitles);
        return callGemini(prompt);
    }
    private String callGemini(String prompt) {
        try {
            GeminiRequest request = GeminiRequest.fromText(prompt);
            GeminiResponse response = geminiRestClient.post().body(request).retrieve().body(GeminiResponse.class);

            if (response == null) {
                throw new AiServiceException("Gemini API không trả về dữ liệu.");
            }

            String text = response.extractFirstText();

            if (text == null || text.isBlank()) throw new AiServiceException("Gemini trả về nội dung rỗng");
            return text;
        }
        catch(AiServiceException e) {throw e;}
        catch (RestClientResponseException e) {
            throw new AiServiceException(
                    "Gemini AI trả về lỗi (" + e.getStatusCode().value() + "). Vui lòng kiểm tra API key hoặc hạn mức."
            );
        }
        catch (Exception e) {
            throw new AiServiceException("Không thể kết nối đến Gemini AI");
        }
    }

    //loại bỏ chuỗi bọc json nếu AI cố tình thêm
    private  String stripMarkdownCodeFence(String text) {
        if(text == null) return "";
        String cleaned = text.trim();

        //có dạng chuỗi bọc json
        if(cleaned.startsWith("```")) {
            cleaned.replaceFirst("^```[A-Za-z]*\\s*","");
            cleaned.replaceFirst("\\s*```$","");
            cleaned = cleaned.trim();
        }
        return cleaned;
    }
}
