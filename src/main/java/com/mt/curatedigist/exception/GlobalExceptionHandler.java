package com.mt.curatedigist.exception;

import jakarta.servlet.http.HttpServletRequest;
import lombok.extern.slf4j.Slf4j;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.ControllerAdvice;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.ResponseBody;
import org.springframework.web.servlet.ModelAndView;

import java.util.Map;

@Slf4j
@ControllerAdvice
public class GlobalExceptionHandler {

    // trả về ResponseEntity 404 kèm JSON {"error": ex.getMessage()},
    // ngược lại chuyển hướng về / kèm thông báo lỗi.
    @ExceptionHandler(ResourceNotFoundException.class)
    public Object handleNotFound(ResourceNotFoundException ex,
                                         HttpServletRequest request) {
        String message = ex != null ? ex.getMessage() : "Không tìm thấy tài nguyên yêu cầu.";

        if (request.getRequestURI().startsWith("/api/")) {
            return ResponseEntity.status(HttpStatus.NOT_FOUND)
                    .body(Map.of("error", message));
        }

        ModelAndView mv = new ModelAndView("redirect:/");
        mv.addObject("error", message);
        return mv;
    }

    //Trả về HTTP 400 kèm JSON thông báo lỗi bóc tách URL.
    @ExceptionHandler(ScrapingFailedException.class)
    @ResponseBody
    public ResponseEntity<Map<String,String>> handleScrapingError(ScrapingFailedException ex) {
        log.warn("Lỗi bóc tách URL: {}", ex.getMessage());
        String message = ex != null ? ex.getMessage() : "URL không hợp lệ.";

        return ResponseEntity.status(HttpStatus.BAD_REQUEST)
                .body(Map.of("error", message));
    }

    @ExceptionHandler(IllegalArgumentException.class)
    @ResponseBody
    public ResponseEntity<Map<String,String>> handleIllegalArgument(IllegalArgumentException e) {
        log.warn("Lỗi truyền tham số");
        String message = e != null ? e.getMessage() : "Tham số truyền vào không hợp lệ";

        return ResponseEntity.status(HttpStatus.BAD_REQUEST)
                .body(Map.of("error",message));
    }

    //Trả về HTTP 502 kèm JSON thông báo lỗi khi gọi Gemini API.
    @ExceptionHandler(AiServiceException.class)
    @ResponseBody
    public ResponseEntity<Map<String,String>> handleAiError(AiServiceException ex) {
        log.warn("Lỗi khi gọi Gemini API: {}", ex.getMessage());
        String message = ex != null ? ex.getMessage() : "Không tìm thấy tài nguyên yêu cầu.";

        return ResponseEntity.status(HttpStatus.BAD_GATEWAY)
                .body(Map.of("error", message));
    }

    //Bắt các lỗi không mong muốn khác và trả về HTTP 500
    @ExceptionHandler(Exception.class)
    @ResponseBody
    public ResponseEntity<Map<String, String>> handleGeneralError(Exception ex) {
        log.warn("Lỗi không mong muốn chưa xác định: {}", ex.getMessage());
        String message = ex != null ? ex.getMessage() : "Không tìm thấy tài nguyên yêu cầu.";

        return ResponseEntity.status(HttpStatus.INTERNAL_SERVER_ERROR)
                .body(Map.of("error", message));
    }
}
