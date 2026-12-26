package com.mt.curatedigist.dto;

import com.fasterxml.jackson.annotation.JsonIgnoreProperties;
import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.util.List;

@Data
@NoArgsConstructor
@AllArgsConstructor
@JsonIgnoreProperties(ignoreUnknown = true)
public class GeminiResponse {

    private List<Candidate> candidates;

    //Trích xuất đoạn văn bản phản hồi đầu tiên từ JSON của Gemini.
    public String extractFirstText() {
        if (candidates == null || candidates.isEmpty()) {
            return null;
        }
        Candidate firstCandidate = candidates.get(0);
        if (firstCandidate == null || firstCandidate.getContent() == null) {
            return null;
        }
        List<Part> parts = firstCandidate.getContent().getParts();
        if (parts == null || parts.isEmpty()) {
            return null;
        }
        for (Part part : parts) {
            if (part != null && part.getText() != null && !part.getText().isBlank()) {
                return part.getText();
            }
        }
        return null;
    }

    @Data
    @NoArgsConstructor
    @AllArgsConstructor
    @JsonIgnoreProperties(ignoreUnknown = true)
    public static class Candidate {
        private Content content;
    }

    @Data
    @NoArgsConstructor
    @AllArgsConstructor
    @JsonIgnoreProperties(ignoreUnknown = true)
    public static class Content {
        private List<Part> parts;
    }

    @Data
    @NoArgsConstructor
    @AllArgsConstructor
    @JsonIgnoreProperties(ignoreUnknown = true)
    public static class Part {
        private String text;
    }
}